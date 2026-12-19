using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Schedule
{
    public long ScheduleId { get; set; }

    public long MonthNo { get; set; }

    public long Year { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Execution> ExecutionFromSchedules { get; set; } = new List<Execution>();

    public virtual ICollection<Execution> ExecutionToSchedules { get; set; } = new List<Execution>();

    public virtual Monthe MonthNoNavigation { get; set; } = null!;

    public virtual ICollection<Visit> Visits { get; set; } = new List<Visit>();
}
