using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class CampaignsExportFormat
{
    public long CampaignId { get; set; }

    public long ExportFormatId { get; set; }

    public bool IsPublished { get; set; }

    public virtual Campaign Campaign { get; set; } = null!;

    public virtual ExportFormat ExportFormat { get; set; } = null!;
}
