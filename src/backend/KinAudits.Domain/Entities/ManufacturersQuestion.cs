using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class ManufacturersQuestion
{
    public long SurveyQuestionId { get; set; }

    public long ManufacturerId { get; set; }

    public long QuestionId { get; set; }

    public bool IsActive { get; set; }

    public virtual ICollection<CampaignsManufacturersQuestion> CampaignsManufacturersQuestions { get; set; } = new List<CampaignsManufacturersQuestion>();

    public virtual Manufacturer Manufacturer { get; set; } = null!;

    public virtual ICollection<ManufacturersSurvey> ManufacturersSurveys { get; set; } = new List<ManufacturersSurvey>();

    public virtual Question Question { get; set; } = null!;
}
