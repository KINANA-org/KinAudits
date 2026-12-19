using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class ReportTemplate
{
    public long ReportTemplateId { get; set; }

    public string ReportTemplateKey { get; set; } = null!;

    public long SurveyId { get; set; }

    public long ReportTypeId { get; set; }

    public bool IsDefault { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<ParametersTemplate> ParametersTemplates { get; set; } = new List<ParametersTemplate>();

    public virtual ICollection<ReportTemplatesPresentation> ReportTemplatesPresentations { get; set; } = new List<ReportTemplatesPresentation>();

    public virtual ReportType ReportType { get; set; } = null!;

    public virtual Survey Survey { get; set; } = null!;

    public virtual ICollection<SurveysReport> SurveyReports { get; set; } = new List<SurveysReport>();
}
