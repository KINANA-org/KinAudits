using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class BrandsQuestion
{
    public long SurveyQuestionId { get; set; }

    public long BrandId { get; set; }

    public long QuestionId { get; set; }

    public bool IsActive { get; set; }

    public virtual Brand Brand { get; set; } = null!;

    public virtual ICollection<BrandsSurvey> BrandsSurveys { get; set; } = new List<BrandsSurvey>();

    public virtual ICollection<CampaignsBrandsQuestion> CampaignsBrandsQuestions { get; set; } = new List<CampaignsBrandsQuestion>();

    public virtual Question Question { get; set; } = null!;
}
