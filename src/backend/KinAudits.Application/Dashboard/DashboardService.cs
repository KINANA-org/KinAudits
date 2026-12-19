using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;
using KinAudits.Application.FieldSurvey;
using KinAudits.Domain.Entities;

namespace KinAudits.Application.Dashboard;

public record ScheduleOption(long ScheduleId, long Year, long MonthNo);
public record CountByName(string Name, string? NameEn, int Total, int Completed);
public record DashboardResponse(
    IReadOnlyList<ScheduleOption> Schedules, long? ScheduleId,
    int Visits, int Completed, int Pending, int ActiveOutlets, int ActiveProducts, int ActiveCampaigns, int ActiveSurveyors,
    IReadOnlyList<CountByName> ByCity, IReadOnlyList<CountByName> BySurveyor);

public interface IDashboardService
{
    Task<DashboardResponse> GetAsync(long? scheduleId, CancellationToken ct);
}

/// <summary>Back-office home: field progress of one monthly schedule (the legacy app had no admin dashboard).</summary>
public sealed class DashboardService(IAppDbContext db) : IDashboardService
{
    public async Task<DashboardResponse> GetAsync(long? scheduleId, CancellationToken ct)
    {
        var schedules = await db.Set<Schedule>().Where(s => s.Visits.Any())
            .OrderByDescending(s => s.Year).ThenByDescending(s => s.MonthNo).Take(24)
            .Select(s => new ScheduleOption(s.ScheduleId, s.Year, s.MonthNo)).ToListAsync(ct);
        var selected = scheduleId ?? schedules.FirstOrDefault()?.ScheduleId;

        var visits = db.Set<Visit>().Where(v => v.IsActive && v.ScheduleId == selected);
        var total = await visits.CountAsync(ct);
        var completed = await visits.CountAsync(v => v.VisitDetail != null && v.VisitDetail.StatusId == SurveyIds.VisitCompleted, ct);

        var flat = visits.Select(v => new
        {
            v.Outlet.District.Region.City.CityName,
            v.Outlet.District.Region.City.CityNameEn,
            v.Employee.EmployeeName,
            Done = v.VisitDetail != null && v.VisitDetail.StatusId == SurveyIds.VisitCompleted ? 1 : 0,
        });
        var byCity = (await flat.GroupBy(x => new { x.CityName, x.CityNameEn })
                .Select(g => new { g.Key.CityName, g.Key.CityNameEn, Total = g.Count(), Completed = g.Sum(x => x.Done) })
                .ToListAsync(ct))
            .Select(x => new CountByName(x.CityName, x.CityNameEn, x.Total, x.Completed)).OrderByDescending(x => x.Total).ToList();
        var bySurveyor = (await flat.GroupBy(x => x.EmployeeName)
                .Select(g => new { Name = g.Key, Total = g.Count(), Completed = g.Sum(x => x.Done) })
                .OrderByDescending(x => x.Total).Take(15).ToListAsync(ct))
            .Select(x => new CountByName(x.Name, null, x.Total, x.Completed)).ToList();

        return new DashboardResponse(schedules, selected, total, completed, total - completed,
            await db.Set<Outlet>().CountAsync(o => o.IsActive, ct),
            await db.Set<Product>().CountAsync(p => p.IsActive, ct),
            await db.Set<Campaign>().CountAsync(c => c.IsActive, ct),
            await visits.Select(v => v.EmployeeId).Distinct().CountAsync(ct),
            byCity, bySurveyor);
    }
}
