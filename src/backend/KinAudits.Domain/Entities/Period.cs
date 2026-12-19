using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Period
{
    public long PeriodId { get; set; }

    public string PeriodName { get; set; } = null!;

    public string PeriodNameEn { get; set; } = null!;

    public long CampaignId { get; set; }

    public DateTime FromDate { get; set; }

    public DateTime ToDate { get; set; }

    public bool IsPublished { get; set; }

    public string? PublishNotes { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual Campaign Campaign { get; set; } = null!;

    public virtual ICollection<Execution> ExecutionFromPeriods { get; set; } = new List<Execution>();

    public virtual ICollection<Execution> ExecutionToPeriods { get; set; } = new List<Execution>();
}
