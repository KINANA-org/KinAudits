using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class OutletsGrouping
{
    public long GroupingId { get; set; }

    public long OutletId { get; set; }

    public string? TempName { get; set; }

    public string? TempNameEn { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual Grouping Grouping { get; set; } = null!;

    public virtual Outlet Outlet { get; set; } = null!;
}
