using System.Globalization;
using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;
using KinAudits.Domain.Entities;

namespace KinAudits.Application.Planning;

/// <summary>
/// Port of the execution definition screens and their procedures: BE_Execution_Search / _SelectbyId / _SelectDetailsById /
/// _Insert / _Update / _Delete, BE_IntervalType_SelectAll, BE_Execution_SelectAllStatus, BE_Schedule_SelectAll, BE_periods_SelectAll.
/// Rule ids: docs/business-rules/03-planning-campaigns-executions.md §2.8. The execution run (§2.9–2.10, BE_Execution_UpdateStatus,
/// BE_ExecutionReportInstances_*, BE_CommaSeparated_*, report rendering) is not ported here.
/// </summary>
public sealed class ExecutionService(IAppDbContext db, IClock clock) : IExecutionService
{
    private const int MaxName = 255;

    // ================================================================== list (BE_Execution_Search, PLN-127/128)

    public async Task<IReadOnlyList<ExecutionListItem>> SearchAsync(ExecutionQuery query, CancellationToken ct)
    {
        var q = db.Set<Execution>().AsNoTracking();
        if (query.DealId is { } dealId) q = q.Where(e => e.Campaign.DealId == dealId);
        if (query.CampaignId is { } campaignId) q = q.Where(e => e.CampaignId == campaignId);
        if (query.StatusId is { } statusId) q = q.Where(e => e.StatusId == statusId);

        if (query.Year is not null || query.Month is not null)
        {
            if (query.Year is not (>= 1900 and <= 9999) || query.Month is not (>= 1 and <= 12))
                throw new RequestValidationException(new Dictionary<string, string[]> { ["month"] = ["Year and month (1–12) are required together."] });
            // Legacy: DATEPART(MONTH/YEAR, @date) = DATEPART(..., executionStartTime) OR the same on executionEndTime.
            // A half-open range on the raw column is the same predicate and stays sargable.
            var from = new DateTime(query.Year.Value, query.Month.Value, 1);
            var to = from.AddMonths(1);
            q = q.Where(e => (e.ExecutionStartTime >= from && e.ExecutionStartTime < to)
                          || (e.ExecutionEndTime >= from && e.ExecutionEndTime < to));
        }

        var rows = await q
            .OrderByDescending(e => e.ExecutionEndTime).ThenByDescending(e => e.ExecutionId) // tie-break added for a stable order
            .Select(e => new
            {
                e.ExecutionId, e.ExecutionName, e.ExecutionNameEn, e.CampaignId, e.Campaign.CampaignName, e.Campaign.CampaignNameEn, e.IntervalTypeId,
                e.FromPeriodId, e.ToPeriodId,
                FromPeriodName = e.FromPeriod != null ? e.FromPeriod.PeriodName : null,
                ToPeriodName = e.ToPeriod != null ? e.ToPeriod.PeriodName : null,
                FromPeriodNameEn = e.FromPeriod != null ? e.FromPeriod.PeriodNameEn : null,
                ToPeriodNameEn = e.ToPeriod != null ? e.ToPeriod.PeriodNameEn : null,
                e.FromScheduleId, e.ToScheduleId,
                FromMonth = e.FromSchedule != null ? e.FromSchedule.MonthNoNavigation.MonthName : null,
                FromYear = e.FromSchedule != null ? (long?)e.FromSchedule.Year : null,
                ToMonth = e.ToSchedule != null ? e.ToSchedule.MonthNoNavigation.MonthName : null,
                FromMonthEn = e.FromSchedule != null ? e.FromSchedule.MonthNoNavigation.MonthNameEn : null,
                ToMonthEn = e.ToSchedule != null ? e.ToSchedule.MonthNoNavigation.MonthNameEn : null,
                ToYear = e.ToSchedule != null ? (long?)e.ToSchedule.Year : null,
                e.FromDate, e.ToDate, e.ExecutionStartTime, e.ExecutionEndTime, e.StatusId, e.Status.StatusName,
            })
            .ToListAsync(ct);

        return rows.Select(r => new ExecutionListItem(
            r.ExecutionId, r.ExecutionName, r.ExecutionNameEn, r.CampaignId, r.CampaignName, r.IntervalTypeId,
            r.FromPeriodId, r.ToPeriodId, r.FromPeriodName, r.ToPeriodName,
            r.FromScheduleId, r.ToScheduleId, ScheduleLabel(r.FromMonth, r.FromYear), ScheduleLabel(r.ToMonth, r.ToYear),
            r.FromDate, r.ToDate, r.ExecutionStartTime, r.ExecutionEndTime, r.StatusId, r.StatusName,
            CanEdit: r.StatusId is not (ExecutionStatus.InProgress or ExecutionStatus.Done),
            CanRun: r.StatusId != ExecutionStatus.InProgress,
            CanDownload: r.StatusId == ExecutionStatus.Done,
            CampaignNameEn: r.CampaignNameEn, FromPeriodNameEn: r.FromPeriodNameEn, ToPeriodNameEn: r.ToPeriodNameEn,
            FromScheduleNameEn: ScheduleLabel(r.FromMonthEn, r.FromYear), ToScheduleNameEn: ScheduleLabel(r.ToMonthEn, r.ToYear))).ToList();
    }

    // ================================================================== detail (BE_Execution_SelectbyId / _SelectDetailsById)

    public async Task<ExecutionDetail> GetAsync(long executionId, CancellationToken ct)
    {
        var e = await db.Set<Execution>().AsNoTracking()
            .Where(x => x.ExecutionId == executionId)
            .Select(x => new
            {
                x.ExecutionId, x.ExecutionName, x.ExecutionNameEn, x.Campaign.DealId, x.CampaignId, x.Campaign.CampaignName, x.Campaign.CampaignNameEn,
                x.IntervalTypeId, x.FromPeriodId, x.ToPeriodId, x.FromScheduleId, x.ToScheduleId, x.FromDate, x.ToDate,
                x.ExecutionStartTime, x.ExecutionEndTime, x.StatusId, x.Status.StatusName,
                x.IsAutomatic, x.IsPublished, x.IsActive, x.HeaderNotes, x.Remarks,
                // inputs of v_ExecutionDetails
                PeriodStart = x.FromPeriod != null ? (DateTime?)x.FromPeriod.FromDate : null,
                PeriodEnd = x.ToPeriod != null ? (DateTime?)x.ToPeriod.ToDate : null,
                FromYear = x.FromSchedule != null ? (long?)x.FromSchedule.Year : null,
                FromMonth = x.FromSchedule != null ? (long?)x.FromSchedule.MonthNo : null,
                ToYear = x.ToSchedule != null ? (long?)x.ToSchedule.Year : null,
                ToMonth = x.ToSchedule != null ? (long?)x.ToSchedule.MonthNo : null,
            })
            .FirstOrDefaultAsync(ct) ?? throw new NotFoundException("Execution", executionId);

        var (start, end) = e.IntervalTypeId switch
        {
            // PLN-142, same arithmetic as v_ExecutionDetails (period_SD/ED, schedule_SD/ED, date_SD/ED)
            ExecutionInterval.Periods => (e.PeriodStart, e.PeriodEnd?.Date.AddDays(1).AddSeconds(-1)),
            ExecutionInterval.Schedules => (MonthStart(e.FromYear, e.FromMonth), MonthStart(e.ToYear, e.ToMonth)?.AddMonths(1).AddSeconds(-1)),
            ExecutionInterval.Dates => (e.FromDate?.ToDateTime(TimeOnly.MinValue), e.ToDate?.ToDateTime(new TimeOnly(23, 59, 59))),
            _ => ((DateTime?)null, (DateTime?)null),
        };

        return new ExecutionDetail(e.ExecutionId, e.ExecutionName, e.ExecutionNameEn, e.DealId, e.CampaignId, e.CampaignName, e.CampaignNameEn,
            e.IntervalTypeId, e.FromPeriodId, e.ToPeriodId, e.FromScheduleId, e.ToScheduleId, e.FromDate, e.ToDate,
            e.ExecutionStartTime, e.ExecutionEndTime, e.StatusId, e.StatusName, e.IsAutomatic, e.IsPublished, e.IsActive, e.HeaderNotes, e.Remarks,
            start, end);
    }

    // ================================================================== form options

    public async Task<ExecutionOptions> OptionsAsync(long? campaignId, CancellationToken ct)
    {
        // BE_IntervalType_SelectAll (no filter)
        var intervals = await db.Set<IntervalType>().AsNoTracking().OrderBy(i => i.IntervalTypeId)
            .Select(i => new LookupItem(i.IntervalTypeId, i.IntervalTypeName, i.IntervalTypeNameEn)).ToListAsync(ct);
        // BE_Execution_SelectAllStatus
        var statuses = await db.Set<Status>().AsNoTracking().Where(s => s.StatusTypeId == ExecutionStatus.StatusTypeId).OrderBy(s => s.StatusId)
            .Select(s => new LookupItem(s.StatusId, s.StatusName, s.StatusNameEn)).ToListAsync(ct);
        // BE_periods_SelectAll(@campaignId)
        var periods = campaignId is { } cid
            ? await db.Set<Period>().AsNoTracking().Where(p => p.CampaignId == cid).OrderBy(p => p.FromDate)
                .Select(p => new LookupItem(p.PeriodId, p.PeriodName, p.PeriodNameEn)).ToListAsync(ct)
            : [];
        // BE_Schedule_SelectAll: ORDER BY year, monthNo; names "monthNameEN-year" / "monthName-year"
        var schedules = (await db.Set<Schedule>().AsNoTracking().OrderBy(s => s.Year).ThenBy(s => s.MonthNo)
                .Select(s => new { s.ScheduleId, s.Year, s.MonthNo, s.MonthNoNavigation.MonthNameEn, s.MonthNoNavigation.MonthName }).ToListAsync(ct))
            .Select(s => new ScheduleOption(s.ScheduleId, (int)s.Year, (int)s.MonthNo, $"{s.MonthNameEn}-{s.Year}", $"{s.MonthName}-{s.Year}")).ToList();

        return new ExecutionOptions(intervals, statuses, periods, schedules);
    }

    // ================================================================== create / update (BE_Execution_Insert / _Update)

    public async Task<long> CreateAsync(ExecutionRequest request, CancellationToken ct)
    {
        var v = await ValidateAsync(request, ct);
        // PLN-125: start = now, pending, manual, published, active. statusId is always sent (the column default is 22).
        var e = new Execution
        {
            ExecutionStartTime = clock.Now, ExecutionEndTime = null, StatusId = ExecutionStatus.Pending,
            IsAutomatic = false, IsPublished = true, IsActive = true,
        };
        Apply(e, request, v);
        db.Set<Execution>().Add(e);
        await db.SaveChangesAsync(ct);
        return e.ExecutionId;
    }

    public async Task UpdateAsync(long executionId, ExecutionRequest request, CancellationToken ct)
    {
        var e = await db.Set<Execution>().FirstOrDefaultAsync(x => x.ExecutionId == executionId, ct)
            ?? throw new NotFoundException("Execution", executionId);
        // fix D-33 / PLN-128: the legacy grid hid Edit for in-progress and done executions; now the server refuses too.
        if (e.StatusId is ExecutionStatus.InProgress or ExecutionStatus.Done)
            throw new BusinessRuleException("PLN-128", "لا يمكن تعديل تنفيذ قيد التشغيل أو مكتمل / An execution that is running or done cannot be edited.");
        var v = await ValidateAsync(request, ct);
        // PLN-126: status kept, start time reset to now. Names are regenerated from the new definition (they are read-only on the form).
        e.ExecutionStartTime = clock.Now;
        Apply(e, request, v);
        await db.SaveChangesAsync(ct);
    }

    // ================================================================== delete (BE_Execution_Delete, PLN-129)

    /// <summary>
    /// Deletes the report instances, then the execution, in one transaction (the legacy SP had none).
    /// executionReportsParameters go with their instances through FK ON DELETE CASCADE, as in legacy.
    /// The output folder and zip on disk (PLN-129) belong to the execution-run port and are not touched here.
    /// </summary>
    public async Task DeleteAsync(long executionId, CancellationToken ct)
    {
        if (!await db.Set<Execution>().AnyAsync(e => e.ExecutionId == executionId, ct))
            throw new NotFoundException("Execution", executionId);
        // reportSetsExecutions has no cascade: the legacy SP failed on its second statement after already deleting the instances.
        if (await db.Set<Execution>().Where(e => e.ExecutionId == executionId).SelectMany(e => e.ReportSets).AnyAsync(ct))
            throw new ConflictException("تعذر حذف هذا البيان نظرا لارتباطه بعمليات اخري / The execution is linked to report sets and cannot be deleted.");

        var strategy = db.Database.CreateExecutionStrategy();
        await strategy.ExecuteAsync(async () =>
        {
            await using var tx = await db.Database.BeginTransactionAsync(ct);
            await db.Set<ExecutionReportsInstance>().Where(i => i.ExecutionId == executionId).ExecuteDeleteAsync(ct);
            await db.Set<Execution>().Where(e => e.ExecutionId == executionId).ExecuteDeleteAsync(ct);
            await tx.CommitAsync(ct);
        });
    }

    // ================================================================== validation + generated names (PLN-120..124)

    private sealed record Validated(string Name, string NameEn);

    private async Task<Validated> ValidateAsync(ExecutionRequest r, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        if (!await db.Set<Campaign>().AnyAsync(c => c.CampaignId == r.CampaignId, ct)) errors["campaignId"] = ["الحملة مطلوبة / Campaign is required"];

        string ar = "", en = "";
        switch (r.IntervalTypeId)
        {
            case ExecutionInterval.Periods: // PLN-121
            {
                if (r.FromPeriodId is not { } fromId || r.ToPeriodId is not { } toId) { errors["fromPeriodId"] = ["فترة البداية والنهاية مطلوبة / Start and end periods are required"]; break; }
                var periods = await db.Set<Period>().AsNoTracking()
                    .Where(p => p.CampaignId == r.CampaignId && (p.PeriodId == fromId || p.PeriodId == toId))
                    .Select(p => new { p.PeriodId, p.PeriodName, p.PeriodNameEn, p.FromDate, p.ToDate }).ToListAsync(ct);
                var start = periods.FirstOrDefault(p => p.PeriodId == fromId);
                var end = periods.FirstOrDefault(p => p.PeriodId == toId);
                if (start is null || end is null) { errors["fromPeriodId"] = ["الفترة لا تتبع الحملة / The periods must belong to the campaign"]; break; }
                if (fromId == toId)
                {
                    ar = $"فترة {start.PeriodName}";
                    en = $"{start.PeriodNameEn} Period "; // trailing space kept: legacy names (and output folders) have it
                }
                else
                {
                    if (end.FromDate < start.ToDate || end.FromDate < start.FromDate)
                        errors["toPeriodId"] = ["فترة النهاية يجب أن تكون بعد فترة البداية / The end period must come after the start period"];
                    ar = $"من فترة {start.PeriodName} الي فترة {end.PeriodName}";
                    en = $"From {start.PeriodNameEn} Period To {end.PeriodNameEn} Period";
                }
                break;
            }
            case ExecutionInterval.Schedules: // PLN-122
            {
                if (r.FromScheduleId is not { } fromId || r.ToScheduleId is not { } toId) { errors["fromScheduleId"] = ["شهر البداية والنهاية مطلوب / Start and end months are required"]; break; }
                var schedules = await db.Set<Schedule>().AsNoTracking()
                    .Where(s => s.ScheduleId == fromId || s.ScheduleId == toId)
                    .Select(s => new { s.ScheduleId, s.Year, s.MonthNo, s.MonthNoNavigation.MonthNameEn }).ToListAsync(ct);
                var start = schedules.FirstOrDefault(s => s.ScheduleId == fromId);
                var end = schedules.FirstOrDefault(s => s.ScheduleId == toId);
                if (start is null || end is null) { errors["fromScheduleId"] = ["الشهر غير موجود / Month not found"]; break; }
                if (start.Year * 12 + start.MonthNo > end.Year * 12 + end.MonthNo)
                    errors["toScheduleId"] = ["شهر النهاية يجب أن يكون بعد شهر البداية / The end month must not be before the start month"];
                string a = $"{start.MonthNameEn}-{start.Year}", b = $"{end.MonthNameEn}-{end.Year}";
                (ar, en) = fromId == toId ? ($"شهر {a}", $"Month {a}") : ($"من شهر {a} الي شهر {b}", $"From Month {a} To Month {b}");
                break;
            }
            case ExecutionInterval.Dates: // PLN-123 (was JavaScript only)
            {
                if (r.FromDate is not { } from || r.ToDate is not { } to) { errors["fromDate"] = ["تاريخ البداية والنهاية مطلوب / From and to dates are required"]; break; }
                if (from > to) errors["toDate"] = ["تاريخ النهاية يجب أن يكون بعد تاريخ البداية / The to date must not be before the from date"];
                string a = from.ToString("dd/MM/yyyy", CultureInfo.InvariantCulture), b = to.ToString("dd/MM/yyyy", CultureInfo.InvariantCulture);
                (ar, en) = ($"من تاريخ {a} الي تاريخ {b}", $"From Date {a} To Date {b}");
                break;
            }
            default:
                errors["intervalTypeId"] = ["نوع الفترة مطلوب / Interval type must be 1, 2 or 3"];
                break;
        }

        // PLN-124: every "/" in the generated names becomes "-".
        ar = ar.Replace('/', '-');
        en = en.Replace('/', '-');
        if (ar.Length > MaxName || en.Length > MaxName) errors["intervalTypeId"] = ["الاسم الناتج طويل جدا / The generated name is longer than 255 characters"];
        if (!TextSearch.FitsVarchar(en)) errors["intervalTypeId"] = ["English names of the periods must be English text"];
        if (r.HeaderNotes?.Trim().Length > MaxName) errors["headerNotes"] = ["255 characters at most"];
        if (r.Remarks?.Trim().Length > MaxName) errors["remarks"] = ["255 characters at most"];
        if (errors.Count > 0) throw new RequestValidationException(errors);
        return new Validated(ar, en);
    }

    /// <summary>Copies the definition; fields of the other interval types are cleared.</summary>
    private static void Apply(Execution e, ExecutionRequest r, Validated v)
    {
        e.CampaignId = r.CampaignId;
        e.IntervalTypeId = r.IntervalTypeId;
        e.ExecutionName = v.Name;
        e.ExecutionNameEn = v.NameEn;
        e.FromPeriodId = r.IntervalTypeId == ExecutionInterval.Periods ? r.FromPeriodId : null;
        e.ToPeriodId = r.IntervalTypeId == ExecutionInterval.Periods ? r.ToPeriodId : null;
        e.FromScheduleId = r.IntervalTypeId == ExecutionInterval.Schedules ? r.FromScheduleId : null;
        e.ToScheduleId = r.IntervalTypeId == ExecutionInterval.Schedules ? r.ToScheduleId : null;
        e.FromDate = r.IntervalTypeId == ExecutionInterval.Dates ? r.FromDate : null;
        e.ToDate = r.IntervalTypeId == ExecutionInterval.Dates ? r.ToDate : null;
        e.HeaderNotes = Blank(r.HeaderNotes);
        e.Remarks = Blank(r.Remarks);
    }

    // ================================================================== helpers

    private static string? Blank(string? s) => string.IsNullOrWhiteSpace(s) ? null : s.Trim();

    /// <summary>Legacy CONCAT(monthName, '-', year) gave "-" when there was no schedule; NULL is returned instead.</summary>
    private static string? ScheduleLabel(string? month, long? year) => month is null ? null : $"{month}-{year}";

    private static DateTime? MonthStart(long? year, long? month) =>
        year is { } y && month is { } m ? new DateTime((int)y, (int)m, 1) : null;
}
