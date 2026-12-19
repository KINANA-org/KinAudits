using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class City
{
    public long CityId { get; set; }

    public string CityName { get; set; } = null!;

    public string CityNameEn { get; set; } = null!;

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<ExecutionReportsInstance> ExecutionReportsInstances { get; set; } = new List<ExecutionReportsInstance>();

    public virtual ICollection<Region> Regions { get; set; } = new List<Region>();
}
