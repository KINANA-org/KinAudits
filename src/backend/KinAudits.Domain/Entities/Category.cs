using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Category
{
    public long CategoryId { get; set; }

    public string CategoryName { get; set; } = null!;

    public string CategoryNameEn { get; set; } = null!;

    public string CategoryShortName { get; set; } = null!;

    public long ClassificationId { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<CategoriesGrouping> CategoriesGroupings { get; set; } = new List<CategoriesGrouping>();

    public virtual Classification Classification { get; set; } = null!;

    public virtual ICollection<Product> Products { get; set; } = new List<Product>();

    public virtual ICollection<ReportSet> ReportSets { get; set; } = new List<ReportSet>();
}
