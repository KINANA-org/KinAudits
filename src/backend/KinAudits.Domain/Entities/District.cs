using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class District
{
    public long DistrictId { get; set; }

    public string DistrictName { get; set; } = null!;

    public string DistrictNameEn { get; set; } = null!;

    public long RegionId { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<CampaignsDistrict> CampaignsDistricts { get; set; } = new List<CampaignsDistrict>();

    public virtual ICollection<ExecutionReportsInstance> ExecutionReportsInstances { get; set; } = new List<ExecutionReportsInstance>();

    public virtual ICollection<Outlet> Outlets { get; set; } = new List<Outlet>();

    public virtual Region Region { get; set; } = null!;

    public virtual ICollection<TempOutlet> TempOutlets { get; set; } = new List<TempOutlet>();
}
