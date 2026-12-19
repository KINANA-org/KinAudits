using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class PacksSegment
{
    public long SegmentId { get; set; }

    public long PackId { get; set; }

    public bool IsActive { get; set; }

    public virtual Pack Pack { get; set; } = null!;

    public virtual Segment Segment { get; set; } = null!;
}
