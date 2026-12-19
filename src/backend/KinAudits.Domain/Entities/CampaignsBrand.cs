using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class CampaignsBrand
{
    public long CampaignBrandId { get; set; }

    public long CampaignId { get; set; }

    public long BrandId { get; set; }

    public virtual Brand Brand { get; set; } = null!;

    public virtual Campaign Campaign { get; set; } = null!;

    public virtual ICollection<CampaignsBrandsQuestion> CampaignsBrandsQuestions { get; set; } = new List<CampaignsBrandsQuestion>();
}
