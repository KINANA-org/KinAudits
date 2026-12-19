using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class SurveysReport
{
    public long SurveyReportId { get; set; }

    public long ReportId { get; set; }

    public long SurveyId { get; set; }

    public bool? IsCoolerReport { get; set; }

    public virtual Report Report { get; set; } = null!;

    public virtual ICollection<ReportSet> ReportSets { get; set; } = new List<ReportSet>();

    public virtual Survey Survey { get; set; } = null!;

    public virtual ICollection<ReportTemplate> ReportTemplates { get; set; } = new List<ReportTemplate>();
}
