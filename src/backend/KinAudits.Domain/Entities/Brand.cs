using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Brand
{
    public long BrandId { get; set; }

    public string BrandName { get; set; } = null!;

    public string BrandNameEn { get; set; } = null!;

    public long ManufacturerId { get; set; }

    public long? SegmentId { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<BrandsQuestion> BrandsQuestions { get; set; } = new List<BrandsQuestion>();

    public virtual ICollection<CampaignsBrand> CampaignsBrands { get; set; } = new List<CampaignsBrand>();

    public virtual Manufacturer Manufacturer { get; set; } = null!;

    public virtual ICollection<Product> Products { get; set; } = new List<Product>();

    public virtual Segment? Segment { get; set; }
}
