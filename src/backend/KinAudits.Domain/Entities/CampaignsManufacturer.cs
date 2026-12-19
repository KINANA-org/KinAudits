using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class CampaignsManufacturer
{
    public long CampaignManufacturerId { get; set; }

    public long CampaignId { get; set; }

    public long ManufacturerId { get; set; }

    public virtual Campaign Campaign { get; set; } = null!;

    public virtual ICollection<CampaignsManufacturersQuestion> CampaignsManufacturersQuestions { get; set; } = new List<CampaignsManufacturersQuestion>();

    public virtual Manufacturer Manufacturer { get; set; } = null!;
}
