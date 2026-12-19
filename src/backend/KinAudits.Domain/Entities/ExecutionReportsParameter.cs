using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class ExecutionReportsParameter
{
    public long ReportInstanceId { get; set; }

    public long ParameterId { get; set; }

    public string ParameterValue { get; set; } = null!;

    public virtual Parameter Parameter { get; set; } = null!;

    public virtual ExecutionReportsInstance ReportInstance { get; set; } = null!;
}
