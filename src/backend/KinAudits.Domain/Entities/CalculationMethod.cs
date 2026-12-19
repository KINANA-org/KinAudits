using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class CalculationMethod
{
    public long CalculationMethodId { get; set; }

    public string CalculationMethodName { get; set; } = null!;

    public string? CalculationMethodNameEn { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<ReportSet> ReportSets { get; set; } = new List<ReportSet>();
}
