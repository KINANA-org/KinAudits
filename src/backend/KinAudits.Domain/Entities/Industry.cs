using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Industry
{
    public long IndustryId { get; set; }

    public string IndustryName { get; set; } = null!;

    public string IndustryNameEn { get; set; } = null!;

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<ReportSet> ReportSets { get; set; } = new List<ReportSet>();

    public virtual ICollection<Segment> Segments { get; set; } = new List<Segment>();
}
