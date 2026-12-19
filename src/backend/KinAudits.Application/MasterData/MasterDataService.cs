using System.Text.Json;
using KinAudits.Application.Common;
using KinAudits.Domain.Identity;

namespace KinAudits.Application.MasterData;

public interface IMasterDataService
{
    IReadOnlyList<EntityMeta> Metadata();
    Task<PagedResult<Dictionary<string, object?>>> ListAsync(string entity, MasterQuery query, CancellationToken ct);
    Task<Dictionary<string, object?>> GetAsync(string entity, long id, CancellationToken ct);
    Task<long> CreateAsync(string entity, IReadOnlyDictionary<string, JsonElement> body, CancellationToken ct);
    Task UpdateAsync(string entity, long id, IReadOnlyDictionary<string, JsonElement> body, CancellationToken ct);
    Task SetActiveAsync(string entity, long id, bool active, CancellationToken ct);
    Task DeleteAsync(string entity, long id, CancellationToken ct);
    Task<IReadOnlyList<LookupItem>> LookupAsync(string entity, long? parentId, bool includeInactive, CancellationToken ct);
}

public sealed class MasterDataService(IAppDbContext db, ICurrentUser me, IClock clock) : IMasterDataService
{
    private static readonly Dictionary<string, MasterEntity> Entities = MasterDefinitions.All.ToDictionary(e => e.Meta.Key);

    public IReadOnlyList<EntityMeta> Metadata() => MasterDefinitions.All.Select(e => e.Meta).ToList();

    public Task<PagedResult<Dictionary<string, object?>>> ListAsync(string entity, MasterQuery query, CancellationToken ct) => Def(entity).ListAsync(db, query, ct);
    public Task<Dictionary<string, object?>> GetAsync(string entity, long id, CancellationToken ct) => Def(entity).GetAsync(db, id, ct);
    public Task<long> CreateAsync(string entity, IReadOnlyDictionary<string, JsonElement> body, CancellationToken ct) => Write(entity).SaveAsync(db, me, clock, null, body, ct);
    public Task UpdateAsync(string entity, long id, IReadOnlyDictionary<string, JsonElement> body, CancellationToken ct) => Write(entity).SaveAsync(db, me, clock, id, body, ct);
    public Task SetActiveAsync(string entity, long id, bool active, CancellationToken ct) => Write(entity).SetActiveAsync(db, id, active, ct);
    public Task DeleteAsync(string entity, long id, CancellationToken ct) => Write(entity).DeleteAsync(db, id, ct);

    /// <summary>Lookups are readable by any back-office user (dropdowns), including admin-only lists.</summary>
    public Task<IReadOnlyList<LookupItem>> LookupAsync(string entity, long? parentId, bool includeInactive, CancellationToken ct) =>
        Find(entity).LookupAsync(db, parentId, includeInactive, ct);

    private static MasterEntity Find(string key) => Entities.TryGetValue(key, out var e) ? e : throw new NotFoundException("Entity", key);

    private MasterEntity Def(string key)
    {
        var e = Find(key);
        if (e.AdminOnly && !me.IsInRole(Roles.Admins)) throw new ForbiddenException();
        return e;
    }

    private MasterEntity Write(string key) => Def(key);
}
