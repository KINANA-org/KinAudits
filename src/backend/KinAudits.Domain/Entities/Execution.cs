using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Execution
{
    public long ExecutionId { get; set; }

    public string ExecutionName { get; set; } = null!;

    public string ExecutionNameEn { get; set; } = null!;

    public long CampaignId { get; set; }

    public long? FromPeriodId { get; set; }

    public long? ToPeriodId { get; set; }

    public long? FromScheduleId { get; set; }

    public long? ToScheduleId { get; set; }

    public DateOnly? FromDate { get; set; }

    public DateOnly? ToDate { get; set; }

    public DateTime ExecutionStartTime { get; set; }

    public DateTime? ExecutionEndTime { get; set; }

    public long StatusId { get; set; }

    public long IntervalTypeId { get; set; }

    public bool? IsAutomatic { get; set; }

    public bool IsPublished { get; set; }

    public string? PublishNotes { get; set; }

    public string? HeaderNotes { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual Campaign Campaign { get; set; } = null!;

    public virtual ICollection<ExecutionReportsInstance> ExecutionReportsInstances { get; set; } = new List<ExecutionReportsInstance>();

    public virtual Period? FromPeriod { get; set; }

    public virtual Schedule? FromSchedule { get; set; }

    public virtual IntervalType IntervalType { get; set; } = null!;

    public virtual Status Status { get; set; } = null!;

    public virtual Period? ToPeriod { get; set; }

    public virtual Schedule? ToSchedule { get; set; }

    public virtual ICollection<ReportSet> ReportSets { get; set; } = new List<ReportSet>();
}
