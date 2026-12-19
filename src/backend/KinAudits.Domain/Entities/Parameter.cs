using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Parameter
{
    public long ParameterId { get; set; }

    public string ParameterKey { get; set; } = null!;

    public string ParameterName { get; set; } = null!;

    public string ParameterNameEn { get; set; } = null!;

    public bool IsLookupParameter { get; set; }

    public bool IsMultipartParameter { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<ExecutionReportsParameter> ExecutionReportsParameters { get; set; } = new List<ExecutionReportsParameter>();

    public virtual ICollection<ParametersTemplate> ParametersTemplates { get; set; } = new List<ParametersTemplate>();
}
