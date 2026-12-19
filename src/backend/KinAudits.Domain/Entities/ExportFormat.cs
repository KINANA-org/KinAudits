using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class ExportFormat
{
    public long ExportFormatId { get; set; }

    public string ExportFormatName { get; set; } = null!;

    public string ExportFormatNameEn { get; set; } = null!;

    public string ExportFormatKey { get; set; } = null!;

    public bool IsReportFormat { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<CampaignsExportFormat> CampaignsExportFormats { get; set; } = new List<CampaignsExportFormat>();

    public virtual ICollection<ExecutionReportsInstance> ExecutionReportsInstances { get; set; } = new List<ExecutionReportsInstance>();
}
