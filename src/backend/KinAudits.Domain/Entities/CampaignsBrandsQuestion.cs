using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class CampaignsBrandsQuestion
{
    public long CampaignBrandId { get; set; }

    public long SurveyQuestionId { get; set; }

    public long ReportSetId { get; set; }

    public virtual CampaignsBrand CampaignBrand { get; set; } = null!;

    public virtual ReportSet ReportSet { get; set; } = null!;

    public virtual BrandsQuestion SurveyQuestion { get; set; } = null!;
}
