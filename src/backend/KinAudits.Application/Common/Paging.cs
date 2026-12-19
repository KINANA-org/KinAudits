using Microsoft.EntityFrameworkCore;

namespace KinAudits.Application.Common;

public record PageRequest(int Page = 1, int PageSize = 25, string? Search = null, string? Sort = null, bool Desc = false, bool IncludeInactive = false)
{
    public int SafePage => Page < 1 ? 1 : Page;
    public int SafePageSize => PageSize is < 1 or > 500 ? 25 : PageSize;
}

public record PagedResult<T>(IReadOnlyList<T> Items, int Total, int Page, int PageSize);

/// <summary>Simple id/name pair used for dropdowns (replaces the legacy CascadingDropDown web methods).</summary>
public record LookupItem(long Id, string Name, string? NameEn = null);

public static class QueryableExtensions
{
    public static async Task<PagedResult<T>> ToPagedAsync<T>(this IQueryable<T> query, PageRequest page, CancellationToken ct)
    {
        var total = await query.CountAsync(ct);
        var items = await query.Skip((page.SafePage - 1) * page.SafePageSize).Take(page.SafePageSize).ToListAsync(ct);
        return new PagedResult<T>(items, total, page.SafePage, page.SafePageSize);
    }
}
