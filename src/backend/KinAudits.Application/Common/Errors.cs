namespace KinAudits.Application.Common;

/// <summary>Base type for expected, user-facing failures. Mapped to RFC 7807 problem details by the API.</summary>
public abstract class AppException(string message, string code) : Exception(message)
{
    public string Code { get; } = code;
}

public sealed class NotFoundException(string entity, object key)
    : AppException($"{entity} '{key}' was not found.", "not_found");

public sealed class ForbiddenException(string message = "You are not allowed to access this resource.")
    : AppException(message, "forbidden");

/// <summary>A legacy business rule was violated. <paramref name="ruleId"/> references docs/business-rules.</summary>
public sealed class BusinessRuleException(string ruleId, string message)
    : AppException(message, "business_rule")
{
    public string RuleId { get; } = ruleId;
}

public sealed class ConflictException(string message) : AppException(message, "conflict");

public sealed class RequestValidationException(IDictionary<string, string[]> errors)
    : AppException("One or more validation errors occurred.", "validation")
{
    public IDictionary<string, string[]> Errors { get; } = errors;
}
