using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class PresentationForm
{
    public long PresentationFormId { get; set; }

    public string? PresentationFormName { get; set; }

    public string? PresentationFormNameEn { get; set; }

    public bool IsReportForm { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<ReportSet> ReportSets { get; set; } = new List<ReportSet>();

    public virtual ICollection<ReportTemplatesPresentation> ReportTemplatesPresentations { get; set; } = new List<ReportTemplatesPresentation>();
}
