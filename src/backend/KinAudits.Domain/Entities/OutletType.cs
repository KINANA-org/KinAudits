using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class OutletType
{
    public long OutletTypeId { get; set; }

    public string OutletTypeName { get; set; } = null!;

    public string OutletTypeNameEn { get; set; } = null!;

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Outlet> Outlets { get; set; } = new List<Outlet>();

    public virtual ICollection<ReportSet> ReportSets { get; set; } = new List<ReportSet>();

    public virtual ICollection<TempOutlet> TempOutlets { get; set; } = new List<TempOutlet>();

    public virtual ICollection<Segment> Segments { get; set; } = new List<Segment>();
}
