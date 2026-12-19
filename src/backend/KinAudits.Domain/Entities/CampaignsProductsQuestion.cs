using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class CampaignsProductsQuestion
{
    public long CampaignProductId { get; set; }

    public long SurveyQuestionId { get; set; }

    public long ReportSetId { get; set; }

    public virtual CampaignsProduct CampaignProduct { get; set; } = null!;

    public virtual ReportSet ReportSet { get; set; } = null!;

    public virtual ProductsQuestion SurveyQuestion { get; set; } = null!;
}
