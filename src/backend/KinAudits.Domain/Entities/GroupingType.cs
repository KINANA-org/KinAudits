using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class GroupingType
{
    public long GroupingTypeId { get; set; }

    public string GroupingTypeName { get; set; } = null!;

    public string GroupingTypeNameEn { get; set; } = null!;

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Grouping> Groupings { get; set; } = new List<Grouping>();
}
