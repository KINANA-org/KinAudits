using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class ReportScope
{
    public long ReportScopeId { get; set; }

    public string ReportScopeName { get; set; } = null!;

    public string ReportScopeNameEn { get; set; } = null!;

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Campaign> Campaigns { get; set; } = new List<Campaign>();
}
