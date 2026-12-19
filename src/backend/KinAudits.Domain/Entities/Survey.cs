using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Survey
{
    public long SurveyId { get; set; }

    public string SurveyName { get; set; } = null!;

    public string SurveyNameEn { get; set; } = null!;

    public string? SurveyKey { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<ReportSet> ReportSets { get; set; } = new List<ReportSet>();

    public virtual ICollection<ReportTemplate> ReportTemplates { get; set; } = new List<ReportTemplate>();

    public virtual ICollection<SurveysQuestion> SurveysQuestions { get; set; } = new List<SurveysQuestion>();

    public virtual ICollection<SurveysReport> SurveysReports { get; set; } = new List<SurveysReport>();
}
