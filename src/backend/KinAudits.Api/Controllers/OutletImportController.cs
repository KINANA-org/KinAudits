using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using KinAudits.Api.Infrastructure;
using KinAudits.Application.Common;
using KinAudits.Application.Planning;

namespace KinAudits.Api.Controllers;

/// <summary>Excel outlet import (legacy Excel/outletimport.aspx, MD-174/175).</summary>
[ApiController]
[Route("api/planning/outlet-import")]
[Authorize(Policy = Policies.BackOffice)]
public sealed class OutletImportController(IOutletImportService service) : ControllerBase
{
    private const long MaxBytes = 10 * 1024 * 1024;
    private const string XlsxType = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";

    [HttpGet("template")]
    public IActionResult Template() => File(service.Template(), XlsxType, "outlets-import-template.xlsx");

    /// <summary>Checks the file; with <c>commit=true</c> also saves every valid row. The upload is processed in memory only.</summary>
    [HttpPost]
    [RequestSizeLimit(MaxBytes)]
    public async Task<OutletImportResult> Import(IFormFile file, [FromQuery] bool commit = false, CancellationToken ct = default)
    {
        if (file is null || file.Length == 0)
            throw new RequestValidationException(new Dictionary<string, string[]> { ["file"] = ["Choose an .xlsx file."] });
        if (!file.FileName.EndsWith(".xlsx", StringComparison.OrdinalIgnoreCase) || file.Length > MaxBytes)
            throw new RequestValidationException(new Dictionary<string, string[]> { ["file"] = ["Only .xlsx files up to 10 MB are accepted."] });

        await using var stream = new MemoryStream();
        await file.CopyToAsync(stream, ct);
        stream.Position = 0;
        return await service.ImportAsync(stream, commit, ct);
    }
}
