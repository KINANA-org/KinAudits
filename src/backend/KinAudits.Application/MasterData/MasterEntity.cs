using System.Globalization;
using System.Linq.Expressions;
using System.Reflection;
using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;

namespace KinAudits.Application.MasterData;

public enum FieldType { Text, Multiline, Number, Integer, Bool, Date, Lookup, Email, Phone }

/// <summary>
/// One field of a master entity. <see cref="Path"/> is the property path on the entity (dotted paths are
/// read-only, e.g. "Region.CityId" for a district's city, used for list columns and cascade parents).
/// </summary>
public sealed record FieldDef(string Name, FieldType Type, string Label, string LabelEn)
{
    public bool Required { get; init; }
    public int? MaxLength { get; init; }
    /// <summary>Master/lookup entity key providing the dropdown values.</summary>
    public string? Lookup { get; init; }
    /// <summary>Cascade: the dropdown is filtered by the value of this other field.</summary>
    public string? DependsOn { get; init; }
    /// <summary>Entity property path; defaults to the PascalCase of <see cref="Name"/>.</summary>
    public string? Path { get; init; }
    /// <summary>For lookups shown in the list: property path of the display text (e.g. "City.CityName").</summary>
    public string? Display { get; init; }
    public bool InList { get; init; }
    public bool InForm { get; init; } = true;
    public bool Filter { get; init; }
    public bool ReadOnly { get; init; }
    /// <summary>Not stored (dotted path or helper field for a cascade).</summary>
    public bool Virtual { get; init; }
    public string? Pattern { get; init; }
    public object? Default { get; init; }
    public string? Hint { get; init; }

    internal string EffectivePath => Path ?? char.ToUpperInvariant(Name[0]) + Name[1..];
    internal bool Persisted => !Virtual && !ReadOnly && !EffectivePath.Contains('.');
}

public sealed record EntityMeta(
    string Key, string Title, string TitleEn, string IdField, string? ParentField,
    IReadOnlyList<FieldDef> Fields, bool HasActive, bool CanCreate, bool CanEdit, bool CanDelete, string? Group);

/// <summary>Uniqueness rule (legacy THROW 50000 / 60000 duplicate checks), optionally scoped to other properties.</summary>
public sealed record UniqueRule(string Field, string[] Properties, string Message, string MessageEn);

public sealed record HookContext<T>(IAppDbContext Db, T Entity, ICurrentUser User, IClock Clock, bool IsNew, CancellationToken Ct);

/// <summary>Non-generic view used by the service.</summary>
public abstract class MasterEntity
{
    public abstract EntityMeta Meta { get; }
    public abstract bool AdminOnly { get; }
    internal abstract Task<PagedResult<Dictionary<string, object?>>> ListAsync(IAppDbContext db, MasterQuery q, CancellationToken ct);
    internal abstract Task<Dictionary<string, object?>> GetAsync(IAppDbContext db, long id, CancellationToken ct);
    internal abstract Task<long> SaveAsync(IAppDbContext db, ICurrentUser user, IClock clock, long? id, IReadOnlyDictionary<string, JsonElement> body, CancellationToken ct);
    internal abstract Task SetActiveAsync(IAppDbContext db, long id, bool active, CancellationToken ct);
    internal abstract Task DeleteAsync(IAppDbContext db, long id, CancellationToken ct);
    internal abstract Task<IReadOnlyList<LookupItem>> LookupAsync(IAppDbContext db, long? parentId, bool includeInactive, CancellationToken ct);
}

public sealed record MasterQuery(PageRequest Page, string Status, IReadOnlyDictionary<string, string> Filters);

/// <summary>
/// Metadata-driven CRUD for one legacy master table. Encodes the cross-cutting rules MD-003..MD-020:
/// text search on Ar/En names, status filter (all/active/inactive), activate/deactivate without cascade,
/// hard delete blocked by references, add always active, trimmed names, duplicate-name checks.
/// </summary>
public sealed class MasterEntity<T> : MasterEntity where T : class, new()
{
    private readonly EntityMeta _meta;
    private readonly Dictionary<string, PropertyInfo[]> _paths = new();

    public MasterEntity(string key, string title, string titleEn, string idProperty, params FieldDef[] fields)
    {
        IdProperty = idProperty;
        _meta = new EntityMeta(key, title, titleEn, Camel(idProperty), null, fields, true, true, true, true, null);
        // Fail fast at startup if a definition names a property that does not exist.
        foreach (var field in fields)
        {
            _ = Resolve(field.EffectivePath);
            if (field.Display != null) _ = Resolve(field.Display);
        }
    }

    public string IdProperty { get; }
    public string NameProperty { get; init; } = "";
    public string? NameEnProperty { get; init; }
    public string[] SearchProperties { get; init; } = [];
    public string? ParentProperty { get; init; }
    public string? ParentField { get; init; }
    public bool HasActive { get; init; } = true;
    public bool CanCreate { get; init; } = true;
    public bool CanEdit { get; init; } = true;
    public bool CanDelete { get; init; } = true;
    public bool LookupActiveOnly { get; init; } = true;
    public override bool AdminOnly => AdminOnlyFlag;
    public bool AdminOnlyFlag { get; init; }
    public string? Group { get; init; }
    public UniqueRule[] Unique { get; init; } = [];
    public Expression<Func<T, bool>>? BaseFilter { get; init; }
    public Expression<Func<T, LookupItem>>? LookupSelector { get; init; }
    public Func<HookContext<T>, Task>? BeforeSave { get; init; }
    public Func<HookContext<T>, Task>? AfterSave { get; init; }
    public Func<IAppDbContext, long, CancellationToken, Task>? BeforeDelete { get; init; }

    public override EntityMeta Meta => _meta with
    {
        HasActive = HasActive, CanCreate = CanCreate, CanEdit = CanEdit, CanDelete = CanDelete,
        ParentField = ParentField, Group = Group,
    };

    // ------------------------------------------------------------------ queries

    private IQueryable<T> Base(IAppDbContext db)
    {
        IQueryable<T> q = db.Set<T>();
        foreach (var inc in Includes()) q = q.Include(inc);
        if (BaseFilter != null) q = q.Where(BaseFilter);
        return q;
    }

    private IEnumerable<string> Includes() =>
        _meta.Fields.SelectMany(f => new[] { f.EffectivePath, f.Display })
            .Where(p => p != null && p.Contains('.'))
            .Select(p => p![..p!.LastIndexOf('.')])
            .Distinct();

    internal override async Task<PagedResult<Dictionary<string, object?>>> ListAsync(IAppDbContext db, MasterQuery q, CancellationToken ct)
    {
        var query = Base(db).AsNoTracking();

        // MD-003/004: −1/all = no filter.
        if (HasActive && q.Status is "active" or "inactive")
            query = query.Where(Equal("IsActive", q.Status == "active"));

        // MD-005: LIKE '%text%' on the Ar OR En name (+ entity extras).
        var text = q.Page.Search?.Trim();
        if (!string.IsNullOrEmpty(text))
        {
            var p = Expression.Parameter(typeof(T), "e");
            Expression? any = null;
            foreach (var prop in SearchProperties.Where(x => !TextSearch.IsVarcharColumn(x) || TextSearch.FitsVarchar(text)))
            {
                var member = Member(p, prop);
                var notNull = Expression.NotEqual(member, Expression.Constant(null, typeof(string)));
                var contains = Expression.Call(member, typeof(string).GetMethod(nameof(string.Contains), [typeof(string)])!, Expression.Constant(text));
                var term = Expression.AndAlso(notNull, contains);
                any = any == null ? term : Expression.OrElse(any, term);
            }
            if (any != null) query = query.Where(Expression.Lambda<Func<T, bool>>(any, p));
        }

        foreach (var f in _meta.Fields.Where(f => f.Filter))
        {
            if (!q.Filters.TryGetValue(f.Name, out var raw) || string.IsNullOrWhiteSpace(raw) || raw == "-1") continue;
            var path = f.EffectivePath;
            var type = Resolve(path).Last().PropertyType;
            var value = ConvertFromString(raw, type);
            query = query.Where(Equal(path, value));
        }

        var sortField = _meta.Fields.FirstOrDefault(f => f.Name == q.Page.Sort);
        var sortPath = sortField?.Display ?? sortField?.EffectivePath ?? (q.Page.Sort == null ? IdProperty : null) ?? IdProperty;
        var desc = sortField == null ? true : q.Page.Desc; // default newest first
        query = OrderBy(query, sortPath, desc);

        var total = await query.CountAsync(ct);
        var rows = await query.Skip((q.Page.SafePage - 1) * q.Page.SafePageSize).Take(q.Page.SafePageSize).ToListAsync(ct);
        var items = rows.Select(r =>
        {
            var d = new Dictionary<string, object?> { [_meta.IdField] = Read(r, IdProperty) };
            if (HasActive) d["isActive"] = Read(r, "IsActive");
            foreach (var f in _meta.Fields.Where(f => f.InList))
            {
                d[f.Name] = Read(r, f.EffectivePath);
                if (f.Display != null)
                {
                    d[f.Name + "Name"] = Read(r, f.Display);
                    if (DisplayEn(f.Display) is { } en) d[f.Name + "NameEn"] = Read(r, en);
                }
            }
            return d;
        }).ToList();
        return new PagedResult<Dictionary<string, object?>>(items, total, q.Page.SafePage, q.Page.SafePageSize);
    }

    internal override async Task<Dictionary<string, object?>> GetAsync(IAppDbContext db, long id, CancellationToken ct)
    {
        var e = await Base(db).AsNoTracking().FirstOrDefaultAsync(Equal(IdProperty, id), ct) ?? throw new NotFoundException(_meta.TitleEn, id);
        var d = new Dictionary<string, object?> { [_meta.IdField] = id };
        if (HasActive) d["isActive"] = Read(e, "IsActive");
        foreach (var f in _meta.Fields)
        {
            d[f.Name] = Read(e, f.EffectivePath);
            if (f.Display != null) d[f.Name + "Name"] = Read(e, f.Display);
        }
        return d;
    }

    internal override async Task<IReadOnlyList<LookupItem>> LookupAsync(IAppDbContext db, long? parentId, bool includeInactive, CancellationToken ct)
    {
        IQueryable<T> q = db.Set<T>().AsNoTracking();
        if (BaseFilter != null) q = q.Where(BaseFilter);
        if (HasActive && LookupActiveOnly && !includeInactive) q = q.Where(Equal("IsActive", true));
        if (ParentProperty != null && parentId is { } pid)
        {
            var type = Resolve(ParentProperty).Last().PropertyType;
            q = q.Where(Equal(ParentProperty, ConvertFromString(pid.ToString(CultureInfo.InvariantCulture), type)));
        }
        var selector = LookupSelector ?? throw new InvalidOperationException($"{_meta.Key} has no lookup selector.");
        var items = await q.Select(selector).ToListAsync(ct);
        return items.OrderBy(x => x.Name, StringComparer.CurrentCulture).ToList();
    }

    // ------------------------------------------------------------------ commands

    internal override async Task<long> SaveAsync(IAppDbContext db, ICurrentUser user, IClock clock, long? id, IReadOnlyDictionary<string, JsonElement> body, CancellationToken ct)
    {
        if (id is null ? !CanCreate : !CanEdit) throw new ForbiddenException("This list cannot be changed here.");

        T entity;
        if (id is null)
        {
            entity = new T();
            foreach (var f in _meta.Fields.Where(f => f.Persisted && f.Default != null))
                Write(entity, f.EffectivePath, f.Default);
            if (HasActive) Write(entity, "IsActive", true); // MD-013: add always creates the row active
        }
        else
        {
            entity = await db.Set<T>().FirstOrDefaultAsync(Equal(IdProperty, id.Value), ct) ?? throw new NotFoundException(_meta.TitleEn, id);
            if (HasActive && body.TryGetValue("isActive", out var act) && act.ValueKind is JsonValueKind.True or JsonValueKind.False)
                Write(entity, "IsActive", act.GetBoolean()); // MD-014
        }

        var errors = new Dictionary<string, string[]>();
        foreach (var f in _meta.Fields.Where(f => f.Persisted && f.InForm))
        {
            body.TryGetValue(f.Name, out var json);
            var prop = Resolve(f.EffectivePath).Last();
            object? value;
            try { value = FromJson(json, prop.PropertyType, f); }
            catch (FormatException) { errors[f.Name] = [$"{f.LabelEn} is not valid."]; continue; }

            if (value is string s)
            {
                if (s.Length == 0) value = null;
                else if (f.MaxLength is { } max && s.Length > max) errors[f.Name] = [$"{f.LabelEn} must be at most {max} characters."];
                else if (f.Pattern != null && !System.Text.RegularExpressions.Regex.IsMatch(s, f.Pattern)) errors[f.Name] = [$"{f.LabelEn} is not in the expected format."];
                else if (f.Type == FieldType.Email && !System.Text.RegularExpressions.Regex.IsMatch(s, @"^[^@\s]+@[^@\s]+\.[^@\s]+$")) errors[f.Name] = [$"{f.LabelEn} is not a valid e-mail."];
            }
            if (value is null && f.Required) { errors[f.Name] = [$"{f.LabelEn} is required."]; continue; }
            if (value is null && !IsNullable(prop.PropertyType))
            {
                if (prop.PropertyType == typeof(string)) value = ""; else continue;
            }
            Write(entity, f.EffectivePath, value);
        }
        if (errors.Count > 0) throw new RequestValidationException(errors);

        var ctx = new HookContext<T>(db, entity, user, clock, id is null, ct);
        if (BeforeSave != null) await BeforeSave(ctx);

        // MD-017: duplicate checks, Ar first (50000) then En (60000).
        foreach (var rule in Unique)
        {
            var p = Expression.Parameter(typeof(T), "e");
            Expression body2 = Expression.Constant(true);
            foreach (var prop in rule.Properties)
            {
                var v = Read(entity, prop);
                body2 = Expression.AndAlso(body2, Expression.Equal(Member(p, prop), Expression.Constant(v, Resolve(prop).Last().PropertyType)));
            }
            if (id is { } cur)
                body2 = Expression.AndAlso(body2, Expression.NotEqual(Member(p, IdProperty), Expression.Constant(cur, Resolve(IdProperty).Last().PropertyType)));
            if (await db.Set<T>().AnyAsync(Expression.Lambda<Func<T, bool>>(body2, p), ct))
                throw new RequestValidationException(new Dictionary<string, string[]> { [rule.Field] = [rule.Message, rule.MessageEn] });
        }

        var strategy = db.Database.CreateExecutionStrategy();
        await strategy.ExecuteAsync(async () =>
        {
            await using var tx = await db.Database.BeginTransactionAsync(ct);
            if (id is null) db.Set<T>().Add(entity);
            await db.SaveChangesAsync(ct);
            if (AfterSave != null) { await AfterSave(ctx); await db.SaveChangesAsync(ct); }
            await tx.CommitAsync(ct);
        });
        return Convert.ToInt64(Read(entity, IdProperty), CultureInfo.InvariantCulture);
    }

    internal override async Task SetActiveAsync(IAppDbContext db, long id, bool active, CancellationToken ct)
    {
        if (!HasActive) throw new ForbiddenException();
        var entity = await db.Set<T>().FirstOrDefaultAsync(Equal(IdProperty, id), ct) ?? throw new NotFoundException(_meta.TitleEn, id);
        Write(entity, "IsActive", active); // MD-009: no cascade
        await db.SaveChangesAsync(ct);
    }

    internal override async Task DeleteAsync(IAppDbContext db, long id, CancellationToken ct)
    {
        if (!CanDelete) throw new ForbiddenException("This item cannot be deleted.");
        var entity = await db.Set<T>().FirstOrDefaultAsync(Equal(IdProperty, id), ct) ?? throw new NotFoundException(_meta.TitleEn, id);
        if (BeforeDelete != null) await BeforeDelete(db, id, ct);
        db.Set<T>().Remove(entity);
        try { await db.SaveChangesAsync(ct); }
        catch (DbUpdateException)
        {
            db.Set<T>().Entry(entity).State = EntityState.Unchanged;
            // MD-010
            throw new ConflictException("تعذر حذف هذا البيان نظرا لارتباطه بعمليات اخري / This item cannot be deleted because it is used elsewhere.");
        }
    }

    // ------------------------------------------------------------------ reflection / expression helpers

    private PropertyInfo[] Resolve(string path)
    {
        if (_paths.TryGetValue(path, out var cached)) return cached;
        var type = typeof(T);
        var chain = new List<PropertyInfo>();
        foreach (var part in path.Split('.'))
        {
            var p = type.GetProperty(part) ?? throw new InvalidOperationException($"{typeof(T).Name}: property path '{path}' is invalid.");
            chain.Add(p);
            type = p.PropertyType;
        }
        return _paths[path] = chain.ToArray();
    }

    /// <summary>"City.CityName" → "City.CityNameEn" when that property exists.</summary>
    private string? DisplayEn(string display)
    {
        var en = display + "En";
        try { _ = Resolve(en); return en; } catch (InvalidOperationException) { return null; }
    }

    private static Expression Member(Expression p, string path) => path.Split('.').Aggregate(p, Expression.Property);

    private Expression<Func<T, bool>> Equal(string path, object? value)
    {
        var p = Expression.Parameter(typeof(T), "e");
        var member = Member(p, path);
        var constant = Expression.Constant(value is null ? null : Convert.ChangeType(value, Nullable.GetUnderlyingType(member.Type) ?? member.Type, CultureInfo.InvariantCulture), member.Type);
        return Expression.Lambda<Func<T, bool>>(Expression.Equal(member, constant), p);
    }

    private static IQueryable<T> OrderBy(IQueryable<T> q, string path, bool desc)
    {
        var p = Expression.Parameter(typeof(T), "e");
        var member = Member(p, path);
        var lambda = Expression.Lambda(member, p);
        var method = typeof(Queryable).GetMethods().First(m => m.Name == (desc ? "OrderByDescending" : "OrderBy") && m.GetParameters().Length == 2)
            .MakeGenericMethod(typeof(T), member.Type);
        return (IQueryable<T>)method.Invoke(null, [q, lambda])!;
    }

    private object? Read(object entity, string path)
    {
        object? cur = entity;
        foreach (var p in Resolve(path))
        {
            if (cur is null) return null;
            cur = p.GetValue(cur);
        }
        return cur;
    }

    private void Write(object entity, string path, object? value)
    {
        var p = Resolve(path).Single();
        var target = Nullable.GetUnderlyingType(p.PropertyType) ?? p.PropertyType;
        p.SetValue(entity, value is null ? null : value.GetType() == target ? value : Convert.ChangeType(value, target, CultureInfo.InvariantCulture));
    }

    private static bool IsNullable(Type t) => !t.IsValueType || Nullable.GetUnderlyingType(t) != null;

    private static object? FromJson(JsonElement json, Type type, FieldDef f)
    {
        if (json.ValueKind is JsonValueKind.Undefined or JsonValueKind.Null) return null;
        var t = Nullable.GetUnderlyingType(type) ?? type;
        if (t == typeof(string))
            return (json.ValueKind == JsonValueKind.String ? json.GetString() : json.ToString())?.Trim(); // MD-016: always trimmed now
        if (json.ValueKind == JsonValueKind.String)
        {
            var s = json.GetString()?.Trim();
            if (string.IsNullOrEmpty(s)) return null;
            return ConvertFromString(s, t);
        }
        if (t == typeof(bool)) return json.GetBoolean();
        if (t == typeof(long)) return json.GetInt64();
        if (t == typeof(int)) return json.GetInt32();
        if (t == typeof(double)) return json.GetDouble();
        if (t == typeof(decimal)) return json.GetDecimal();
        throw new FormatException();
    }

    private static object ConvertFromString(string s, Type type)
    {
        var t = Nullable.GetUnderlyingType(type) ?? type;
        if (t == typeof(DateTime)) return DateTime.Parse(s, CultureInfo.InvariantCulture);
        if (t == typeof(DateOnly)) return DateOnly.Parse(s[..Math.Min(10, s.Length)], CultureInfo.InvariantCulture);
        if (t == typeof(bool)) return s is "1" or "true" or "True";
        return Convert.ChangeType(s, t, CultureInfo.InvariantCulture);
    }

    private static string Camel(string s) => char.ToLowerInvariant(s[0]) + s[1..];
}
