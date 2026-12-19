using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Classification
{
    public long ClassificationId { get; set; }

    public string ClassificationName { get; set; } = null!;

    public string ClassificationNameEn { get; set; } = null!;

    public long? ParentClassificationId { get; set; }

    public long SegmentId { get; set; }

    public bool? IsParentClassification { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Category> Categories { get; set; } = new List<Category>();

    public virtual ICollection<Classification> InverseParentClassification { get; set; } = new List<Classification>();

    public virtual Classification? ParentClassification { get; set; }

    public virtual ICollection<ReportSet> ReportSets { get; set; } = new List<ReportSet>();

    public virtual Segment Segment { get; set; } = null!;
}
