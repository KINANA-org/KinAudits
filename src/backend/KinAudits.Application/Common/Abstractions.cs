using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;

namespace KinAudits.Application.Common;

/// <summary>Application-facing view of the EF Core context (implemented in Infrastructure).</summary>
public interface IAppDbContext
{
    DbSet<TEntity> Set<TEntity>() where TEntity : class;
    DatabaseFacade Database { get; }
    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}

/// <summary>The authenticated caller, resolved once per request.</summary>
public interface ICurrentUser
{
    bool IsAuthenticated { get; }
    string UserId { get; }
    string UserName { get; }
    bool IsInRole(string role);

    /// <summary>employees.employeeId linked to the user (surveyors / back office), if any.</summary>
    Task<long?> GetEmployeeIdAsync(CancellationToken ct = default);

    /// <summary>customerUsers.customerId linked to the user (client portal), if any.</summary>
    Task<long?> GetCustomerIdAsync(CancellationToken ct = default);
}

public interface IClock
{
    DateTime UtcNow { get; }
    /// <summary>Business-local time (legacy stored local server time in datetime columns).</summary>
    DateTime Now { get; }
}
