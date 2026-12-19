using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class BrandsSurvey
{
    public long SurveyAnswerId { get; set; }

    public long SurveyQuestionId { get; set; }

    public long VisitId { get; set; }

    public string Answer { get; set; } = null!;

    public string AnswerEn { get; set; } = null!;

    public string? Remarks { get; set; }

    public virtual BrandsQuestion SurveyQuestion { get; set; } = null!;

    public virtual Visit Visit { get; set; } = null!;
}
