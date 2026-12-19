using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Status
{
    public long StatusId { get; set; }

    public string StatusName { get; set; } = null!;

    public string StatusNameEn { get; set; } = null!;

    public long StatusTypeId { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Execution> Executions { get; set; } = new List<Execution>();

    public virtual StatusType StatusType { get; set; } = null!;

    public virtual ICollection<VisitDetail> VisitDetails { get; set; } = new List<VisitDetail>();
}
