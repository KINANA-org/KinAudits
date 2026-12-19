using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class ProductsQuestion
{
    public long SurveyQuestionId { get; set; }

    public long ProductId { get; set; }

    public long QuestionId { get; set; }

    public bool IsActive { get; set; }

    public virtual ICollection<CampaignsProductsQuestion> CampaignsProductsQuestions { get; set; } = new List<CampaignsProductsQuestion>();

    public virtual Product Product { get; set; } = null!;

    public virtual ICollection<ProductsSurvey> ProductsSurveys { get; set; } = new List<ProductsSurvey>();

    public virtual Question Question { get; set; } = null!;
}
