using FluentValidation;
using Microsoft.AspNetCore.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using KinAudits.Application.Common;

namespace KinAudits.Api.Infrastructure;

public static class Policies
{
    public const string BackOffice = "BackOffice";
    public const string AdminOnly = "AdminOnly";
    public const string ClientPortal = "ClientPortal";
    public const string Surveyor = "Surveyor";
}

/// <summary>Maps application exceptions to RFC 7807 responses. Unexpected errors never leak details.</summary>
public sealed class AppExceptionHandler(IProblemDetailsService problems, ILogger<AppExceptionHandler> log) : IExceptionHandler
{
    public async ValueTask<bool> TryHandleAsync(HttpContext http, Exception exception, CancellationToken ct)
    {
        var (status, title, extensions) = exception switch
        {
            RequestValidationException v => (400, v.Message, new Dictionary<string, object?> { ["errors"] = v.Errors }),
            ValidationException fv => (400, "One or more validation errors occurred.", new Dictionary<string, object?>
            {
                ["errors"] = fv.Errors.GroupBy(e => ToCamel(e.PropertyName))
                    .ToDictionary(g => g.Key, g => g.Select(e => e.ErrorMessage).ToArray())
            }),
            NotFoundException nf => (404, nf.Message, null),
            ForbiddenException fb => (http.User.Identity?.IsAuthenticated == true ? 403 : 401, fb.Message, null),
            BusinessRuleException br => (422, br.Message, new Dictionary<string, object?> { ["ruleId"] = br.RuleId }),
            ConflictException c => (409, c.Message, null),
            _ => (500, "An unexpected error occurred.", null),
        };

        if (status == 500) log.LogError(exception, "Unhandled exception for {Method} {Path}", http.Request.Method, http.Request.Path);
        else log.LogInformation("Request failed with {Status}: {Message}", status, exception.Message);

        http.Response.StatusCode = status;
        var details = new ProblemDetails { Status = status, Title = title, Instance = http.Request.Path };
        if (extensions is not null) foreach (var (k, v) in extensions) details.Extensions[k] = v;
        return await problems.TryWriteAsync(new ProblemDetailsContext { HttpContext = http, ProblemDetails = details, Exception = exception });
    }

    private static string ToCamel(string s) => string.IsNullOrEmpty(s) ? s : char.ToLowerInvariant(s[0]) + s[1..];
}
