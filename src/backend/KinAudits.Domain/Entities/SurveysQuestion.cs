using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class SurveysQuestion
{
    public long SurveyId { get; set; }

    public long QuestionId { get; set; }

    public long QuestionOrder { get; set; }

    public bool IsCoolerQuestion { get; set; }

    public virtual Question Question { get; set; } = null!;

    public virtual Survey Survey { get; set; } = null!;
}
