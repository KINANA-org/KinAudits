using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class CampaignsVisit
{
    public long CampaignId { get; set; }

    public long VisitId { get; set; }

    public long CampaignDistrictId { get; set; }

    public long CampaignVisitFreqNo { get; set; }

    public virtual Campaign Campaign { get; set; } = null!;

    public virtual CampaignsDistrict CampaignDistrict { get; set; } = null!;

    public virtual Visit Visit { get; set; } = null!;
}
