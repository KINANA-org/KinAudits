using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class CampaignsManufacturersQuestion
{
    public long CampaignManufacturerId { get; set; }

    public long SurveyQuestionId { get; set; }

    public long ReportSetId { get; set; }

    public virtual CampaignsManufacturer CampaignManufacturer { get; set; } = null!;

    public virtual ReportSet ReportSet { get; set; } = null!;

    public virtual ManufacturersQuestion SurveyQuestion { get; set; } = null!;
}
