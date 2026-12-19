using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class StatusType
{
    public long StatusTypeId { get; set; }

    public string StatusTypeName { get; set; } = null!;

    public string StatusTypeNameEn { get; set; } = null!;

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Status> Statuses { get; set; } = new List<Status>();
}
