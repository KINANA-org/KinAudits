using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Product
{
    public long ProductId { get; set; }

    public long PackId { get; set; }

    public long CategoryId { get; set; }

    public long BrandId { get; set; }

    public string? ProductName { get; set; }

    public string? ProductNameEn { get; set; }

    public string? ProductAlias { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual Brand Brand { get; set; } = null!;

    public virtual ICollection<CampaignsProduct> CampaignsProducts { get; set; } = new List<CampaignsProduct>();

    public virtual Category Category { get; set; } = null!;

    public virtual Pack Pack { get; set; } = null!;

    public virtual ICollection<ProductsGrouping> ProductsGroupings { get; set; } = new List<ProductsGrouping>();

    public virtual ICollection<ProductsQuestion> ProductsQuestions { get; set; } = new List<ProductsQuestion>();
}
