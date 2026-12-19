using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class IntervalType
{
    public long IntervalTypeId { get; set; }

    public string IntervalTypeName { get; set; } = null!;

    public string IntervalTypeNameEn { get; set; } = null!;

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Execution> Executions { get; set; } = new List<Execution>();
}
