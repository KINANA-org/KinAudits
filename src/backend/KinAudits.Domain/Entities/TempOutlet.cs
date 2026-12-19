using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class TempOutlet
{
    public long TempOutletId { get; set; }

    public long? ChainId { get; set; }

    public string OutletName { get; set; } = null!;

    public string? OutletNameEn { get; set; }

    public string OutletAddress { get; set; } = null!;

    public long OutletTypeId { get; set; }

    public string CreatorUserId { get; set; } = null!;

    public string? OutletTelNo { get; set; }

    public string? OutletFax { get; set; }

    public string? ContactPerson { get; set; }

    public string? ContactTelNo { get; set; }

    public string? ContactEmail { get; set; }

    public long RegionId { get; set; }

    public long? DistrictId { get; set; }

    public string? OtherDistrictName { get; set; }

    public double? CoordX { get; set; }

    public double? CoordY { get; set; }

    public string? Grade { get; set; }

    public string? OutletImagePath { get; set; }

    public string? Remarks { get; set; }

    public virtual Chain? Chain { get; set; }

    public virtual District? District { get; set; }

    public virtual OutletType OutletType { get; set; } = null!;

    public virtual Region Region { get; set; } = null!;

    public virtual ICollection<Segment> Segments { get; set; } = new List<Segment>();
}
