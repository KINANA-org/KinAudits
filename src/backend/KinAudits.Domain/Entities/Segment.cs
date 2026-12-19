using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Segment
{
    public long SegmentId { get; set; }

    public string SegmentName { get; set; } = null!;

    public string SegmentNameEn { get; set; } = null!;

    public long IndustryId { get; set; }

    public bool StoredInCoolers { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Brand> Brands { get; set; } = new List<Brand>();

    public virtual ICollection<Classification> Classifications { get; set; } = new List<Classification>();

    public virtual Industry Industry { get; set; } = null!;

    public virtual ICollection<PacksSegment> PacksSegments { get; set; } = new List<PacksSegment>();

    public virtual ICollection<ReportSet> ReportSets { get; set; } = new List<ReportSet>();

    public virtual ICollection<OutletType> OutletTypes { get; set; } = new List<OutletType>();

    public virtual ICollection<Outlet> Outlets { get; set; } = new List<Outlet>();

    public virtual ICollection<TempOutlet> TempOutlets { get; set; } = new List<TempOutlet>();
}
