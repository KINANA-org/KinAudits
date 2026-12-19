using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Grouping
{
    public long GroupingId { get; set; }

    public string GroupingName { get; set; } = null!;

    public string GroupingNameEn { get; set; } = null!;

    public long GroupingTypeId { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<CategoriesGrouping> CategoriesGroupings { get; set; } = new List<CategoriesGrouping>();

    public virtual GroupingType GroupingType { get; set; } = null!;

    public virtual ICollection<OutletsGrouping> OutletsGroupings { get; set; } = new List<OutletsGrouping>();

    public virtual ICollection<ProductsGrouping> ProductsGroupings { get; set; } = new List<ProductsGrouping>();
}
