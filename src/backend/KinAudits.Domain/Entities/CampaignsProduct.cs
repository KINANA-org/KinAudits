using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class CampaignsProduct
{
    public long CampaignProductId { get; set; }

    public long CampaignId { get; set; }

    public long ProductId { get; set; }

    public virtual Campaign Campaign { get; set; } = null!;

    public virtual ICollection<CampaignsProductsQuestion> CampaignsProductsQuestions { get; set; } = new List<CampaignsProductsQuestion>();

    public virtual Product Product { get; set; } = null!;
}
