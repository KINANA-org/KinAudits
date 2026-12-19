using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class CampaignsDistrict
{
    public long CampaignDistrictId { get; set; }

    public long CampaignId { get; set; }

    public long DistrictId { get; set; }

    public virtual Campaign Campaign { get; set; } = null!;

    public virtual ICollection<CampaignsVisit> CampaignsVisits { get; set; } = new List<CampaignsVisit>();

    public virtual District District { get; set; } = null!;
}
