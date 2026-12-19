using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class ReportsQuestion
{
    public long ReportId { get; set; }

    public long QuestionId { get; set; }

    public bool IsRequiredQuestion { get; set; }

    public bool QuestionOrder { get; set; }

    public virtual Question Question { get; set; } = null!;

    public virtual Report Report { get; set; } = null!;
}
