using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class ReportTemplatesPresentation
{
    public long ReportTemplateId { get; set; }

    public long PresentationFormId { get; set; }

    public string? Remarks { get; set; }

    public virtual PresentationForm PresentationForm { get; set; } = null!;

    public virtual ReportTemplate ReportTemplate { get; set; } = null!;
}
