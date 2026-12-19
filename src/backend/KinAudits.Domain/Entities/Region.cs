using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Region
{
    public long RegionId { get; set; }

    public string RegionName { get; set; } = null!;

    public string RegionNameEn { get; set; } = null!;

    public long CityId { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual City City { get; set; } = null!;

    public virtual ICollection<District> Districts { get; set; } = new List<District>();

    public virtual ICollection<ExecutionReportsInstance> ExecutionReportsInstances { get; set; } = new List<ExecutionReportsInstance>();

    public virtual ICollection<TempOutlet> TempOutlets { get; set; } = new List<TempOutlet>();
}
