using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Monthe
{
    public long MonthNo { get; set; }

    public string MonthName { get; set; } = null!;

    public string MonthNameEn { get; set; } = null!;

    public virtual ICollection<Schedule> Schedules { get; set; } = new List<Schedule>();
}
