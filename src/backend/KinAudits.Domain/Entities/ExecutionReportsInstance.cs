using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class ExecutionReportsInstance
{
    public long ReportInstanceId { get; set; }

    public long ExecutionId { get; set; }

    public long ReportSetId { get; set; }

    public long ExportFormatId { get; set; }

    public string? ReportInstanceName { get; set; }

    public string? ReportInstanceNameEn { get; set; }

    public string? ReportInstancePath { get; set; }

    public long? ReportOrder { get; set; }

    public long? CityId { get; set; }

    public long? RegionId { get; set; }

    public long? DistrictId { get; set; }

    public bool IsPublished { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual City? City { get; set; }

    public virtual District? District { get; set; }

    public virtual Execution Execution { get; set; } = null!;

    public virtual ICollection<ExecutionReportsParameter> ExecutionReportsParameters { get; set; } = new List<ExecutionReportsParameter>();

    public virtual ExportFormat ExportFormat { get; set; } = null!;

    public virtual Region? Region { get; set; }

    public virtual ReportSet ReportSet { get; set; } = null!;
}
