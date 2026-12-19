using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Pack
{
    public long PackId { get; set; }

    public double PackSize { get; set; }

    public long SizeUnitId { get; set; }

    public long PackUseId { get; set; }

    public long PackTypeId { get; set; }

    public double RoundedSize { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual PackType PackType { get; set; } = null!;

    public virtual PackUse PackUse { get; set; } = null!;

    public virtual ICollection<PacksSegment> PacksSegments { get; set; } = new List<PacksSegment>();

    public virtual ICollection<Product> Products { get; set; } = new List<Product>();

    public virtual PackSizeUnit SizeUnit { get; set; } = null!;
}
