using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class FailureReason
{
    public long ReasonCode { get; set; }

    public string ReasonText { get; set; } = null!;

    public string ReasonTextEn { get; set; } = null!;

    public bool IsActive { get; set; }

    public virtual ICollection<VisitDetail> VisitDetails { get; set; } = new List<VisitDetail>();
}
