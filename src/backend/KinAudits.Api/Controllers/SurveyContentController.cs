using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using KinAudits.Api.Infrastructure;
using KinAudits.Application.Surveys;

namespace KinAudits.Api.Controllers;

/// <summary>Choice lists (legacy Admin/ChoiceList/*).</summary>
[ApiController]
[Route("api/surveys/choice-lists")]
[Authorize(Policy = Policies.BackOffice)]
public sealed class ChoiceListsController(ISurveyContentService service) : ControllerBase
{
    [HttpGet]
    public Task<IReadOnlyList<ChoiceListItem>> List([FromQuery] string? search, [FromQuery] string status = "all", CancellationToken ct = default)
        => service.ListChoiceListsAsync(search, status, ct);

    [HttpGet("{id:long}")]
    public Task<ChoiceListDetail> Get(long id, CancellationToken ct) => service.GetChoiceListAsync(id, ct);

    [HttpPost]
    public async Task<object> Create(ChoiceListRequest request, CancellationToken ct) => new { choiceListId = await service.CreateChoiceListAsync(request, ct) };

    [HttpPut("{id:long}")]
    public async Task<IActionResult> Update(long id, ChoiceListRequest request, CancellationToken ct) { await service.UpdateChoiceListAsync(id, request, ct); return NoContent(); }

    [HttpPatch("{id:long}/active")]
    public async Task<IActionResult> SetActive(long id, [FromQuery] bool active, CancellationToken ct) { await service.SetChoiceListActiveAsync(id, active, ct); return NoContent(); }

    [HttpDelete("{id:long}")]
    public async Task<IActionResult> Delete(long id, CancellationToken ct) { await service.DeleteChoiceListAsync(id, ct); return NoContent(); }
}

/// <summary>Questions and their survey links (legacy Admin/Questions/*).</summary>
[ApiController]
[Route("api/surveys/questions")]
[Authorize(Policy = Policies.BackOffice)]
public sealed class QuestionsController(ISurveyContentService service) : ControllerBase
{
    [HttpGet("options")]
    public Task<QuestionOptions> Options(CancellationToken ct) => service.QuestionOptionsAsync(ct);

    [HttpGet]
    public Task<IReadOnlyList<QuestionListItem>> List([FromQuery] string? search, [FromQuery] long? questionTypeId, [FromQuery] string status = "all", CancellationToken ct = default)
        => service.ListQuestionsAsync(search, questionTypeId, status, ct);

    [HttpGet("{id:long}")]
    public Task<QuestionDetail> Get(long id, CancellationToken ct) => service.GetQuestionAsync(id, ct);

    [HttpPost]
    public async Task<object> Create(QuestionRequest request, CancellationToken ct) => new { questionId = await service.CreateQuestionAsync(request, ct) };

    [HttpPut("{id:long}")]
    public async Task<IActionResult> Update(long id, QuestionRequest request, CancellationToken ct) { await service.UpdateQuestionAsync(id, request, ct); return NoContent(); }

    [HttpPatch("{id:long}/active")]
    public async Task<IActionResult> SetActive(long id, [FromQuery] bool active, CancellationToken ct) { await service.SetQuestionActiveAsync(id, active, ct); return NoContent(); }

    [HttpDelete("{id:long}")]
    public async Task<IActionResult> Delete(long id, CancellationToken ct) { await service.DeleteQuestionAsync(id, ct); return NoContent(); }
}
