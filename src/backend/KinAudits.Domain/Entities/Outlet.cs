using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Outlet
{
    public long OutletId { get; set; }

    public long? ChainId { get; set; }

    public string OutletName { get; set; } = null!;

    public string? OutletNameEn { get; set; }

    public string? OutletAddress { get; set; }

    public long? OutletTypeId { get; set; }

    public string CreatorUserId { get; set; } = null!;

    public string? OutletTelNo { get; set; }

    public string? OutletFax { get; set; }

    public string? ContactPerson { get; set; }

    public string? ContactTelNo { get; set; }

    public string? ContactEmail { get; set; }

    public long DistrictId { get; set; }

    public double? CoordLat { get; set; }

    public double? CoordLong { get; set; }

    public string? Grade { get; set; }

    public string? OutletImagePath { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public DateTime? CreationDate { get; set; }

    public virtual Chain? Chain { get; set; }

    public virtual District District { get; set; } = null!;

    public virtual OutletType? OutletType { get; set; }

    public virtual ICollection<OutletsGrouping> OutletsGroupings { get; set; } = new List<OutletsGrouping>();

    public virtual ICollection<ReportSet> ReportSets { get; set; } = new List<ReportSet>();

    public virtual ICollection<Visit> Visits { get; set; } = new List<Visit>();

    public virtual ICollection<Segment> Segments { get; set; } = new List<Segment>();
}
