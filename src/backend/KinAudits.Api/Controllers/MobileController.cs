using KinAudits.Application.Common;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Options;
using KinAudits.Api.Infrastructure;
using KinAudits.Application.FieldSurvey;
using KinAudits.Infrastructure.Auth;

namespace KinAudits.Api.Controllers;

/// <summary>
/// Surveyor app endpoints (replaces MobileService.asmx). Every call requires a mobile JWT and the
/// current app version in the <c>X-App-Version</c> header (legacy MOBILE_APP-VERSION, MOB-024).
/// </summary>
[ApiController]
[Route("api/mobile")]
[Authorize(Policy = Policies.Surveyor)]
public sealed class MobileController(IFieldSurveyService survey, IOptions<MobileOptions> mobile) : ControllerBase
{
    public const string AppVersionHeader = "X-App-Version";

    [HttpGet("visits")]
    public Task<VisitPlanResponse> Visits(CancellationToken ct)
    {
        CheckVersion();
        return survey.GetVisitPlanAsync(ct);
    }

    [HttpPost("visits/{visitId:long}/start")]
    public async Task<IActionResult> Start(long visitId, StartVisitRequest request, CancellationToken ct)
    {
        CheckVersion();
        await survey.StartVisitAsync(visitId, request, ct);
        return NoContent();
    }

    [HttpGet("visits/{visitId:long}/survey")]
    public Task<SurveyStructureResponse> Structure(long visitId, CancellationToken ct)
    {
        CheckVersion();
        return survey.GetSurveyStructureAsync(visitId, ct);
    }

    [HttpPost("visits/{visitId:long}/submit")]
    public Task<SubmitVisitResponse> Submit(long visitId, SubmitVisitRequest request, CancellationToken ct)
    {
        CheckVersion();
        return survey.SubmitVisitAsync(visitId, request, ct);
    }

    private void CheckVersion() => AuthService.EnsureMobileVersion(Request.Headers[AppVersionHeader].ToString(), mobile.Value);
}
