using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class ManufacturersSurvey
{
    public long SurveyAnswerId { get; set; }

    public long SurveyQuestionId { get; set; }

    public long VisitId { get; set; }

    public long? CoolerEntityNo { get; set; }

    public string Answer { get; set; } = null!;

    public string AnswerEn { get; set; } = null!;

    public bool IsCoolerAnswer { get; set; }

    public string? Remarks { get; set; }

    public virtual ManufacturersQuestion SurveyQuestion { get; set; } = null!;

    public virtual Visit Visit { get; set; } = null!;
}
