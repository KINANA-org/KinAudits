using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class ParametersTemplate
{
    public long ReportTemplateId { get; set; }

    public long ParameterId { get; set; }

    public bool IsRequiredParameter { get; set; }

    public long? ReportParameterOrder { get; set; }

    public virtual Parameter Parameter { get; set; } = null!;

    public virtual ReportTemplate ReportTemplate { get; set; } = null!;
}
