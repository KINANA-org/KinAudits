using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class CategoriesGrouping
{
    public long GroupingId { get; set; }

    public long CategoryId { get; set; }

    public string TempName { get; set; } = null!;

    public string TempNameEn { get; set; } = null!;

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual Category Category { get; set; } = null!;

    public virtual Grouping Grouping { get; set; } = null!;
}
