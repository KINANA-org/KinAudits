using System.Text.Json;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using KinAudits.Api.Infrastructure;
using KinAudits.Application.Common;
using KinAudits.Application.MasterData;

namespace KinAudits.Api.Controllers;

/// <summary>Back-office master data (replaces /Admin/* list/add/update pages and the cascade web methods).</summary>
[ApiController]
[Route("api/master")]
[Authorize(Policy = Policies.BackOffice)]
public sealed class MasterDataController(IMasterDataService master) : ControllerBase
{
    [HttpGet("meta")]
    public IReadOnlyList<EntityMeta> Meta() => master.Metadata();

    /// <summary>List with paging. Query: page, pageSize, search, sort, desc, status=all|active|inactive, f.&lt;field&gt;=value.</summary>
    [HttpGet("{entity}")]
    public Task<PagedResult<Dictionary<string, object?>>> List(string entity, [FromQuery] PageRequest page, [FromQuery] string status = "all", CancellationToken ct = default)
    {
        var filters = Request.Query.Where(q => q.Key.StartsWith("f.", StringComparison.Ordinal))
            .ToDictionary(q => q.Key[2..], q => q.Value.ToString());
        return master.ListAsync(entity, new MasterQuery(page, status, filters), ct);
    }

    [HttpGet("{entity}/lookup")]
    public Task<IReadOnlyList<LookupItem>> Lookup(string entity, [FromQuery] long? parentId, [FromQuery] bool all = false, CancellationToken ct = default) =>
        master.LookupAsync(entity, parentId, all, ct);

    [HttpGet("{entity}/{id:long}")]
    public Task<Dictionary<string, object?>> Get(string entity, long id, CancellationToken ct) => master.GetAsync(entity, id, ct);

    [HttpPost("{entity}")]
    public async Task<IActionResult> Create(string entity, Dictionary<string, JsonElement> body, CancellationToken ct)
    {
        var id = await master.CreateAsync(entity, body, ct);
        return CreatedAtAction(nameof(Get), new { entity, id }, new { id });
    }

    [HttpPut("{entity}/{id:long}")]
    public async Task<IActionResult> Update(string entity, long id, Dictionary<string, JsonElement> body, CancellationToken ct)
    {
        await master.UpdateAsync(entity, id, body, ct);
        return NoContent();
    }

    public record ActiveRequest(bool IsActive);

    [HttpPatch("{entity}/{id:long}/active")]
    public async Task<IActionResult> SetActive(string entity, long id, ActiveRequest request, CancellationToken ct)
    {
        await master.SetActiveAsync(entity, id, request.IsActive, ct);
        return NoContent();
    }

    [HttpDelete("{entity}/{id:long}")]
    public async Task<IActionResult> Delete(string entity, long id, CancellationToken ct)
    {
        await master.DeleteAsync(entity, id, ct);
        return NoContent();
    }
}
