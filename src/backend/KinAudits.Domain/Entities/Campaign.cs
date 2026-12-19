using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Campaign
{
    public long CampaignId { get; set; }

    public string CampaignName { get; set; } = null!;

    public string CampaignNameEn { get; set; } = null!;

    public long DealId { get; set; }

    public long ReportScopeId { get; set; }

    public bool IsPublished { get; set; }

    public string? PublishNotes { get; set; }

    public bool IsConfigured { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<CampaignsBrand> CampaignsBrands { get; set; } = new List<CampaignsBrand>();

    public virtual ICollection<CampaignsDistrict> CampaignsDistricts { get; set; } = new List<CampaignsDistrict>();

    public virtual ICollection<CampaignsExportFormat> CampaignsExportFormats { get; set; } = new List<CampaignsExportFormat>();

    public virtual ICollection<CampaignsManufacturer> CampaignsManufacturers { get; set; } = new List<CampaignsManufacturer>();

    public virtual ICollection<CampaignsProduct> CampaignsProducts { get; set; } = new List<CampaignsProduct>();

    public virtual ICollection<CampaignsVisit> CampaignsVisits { get; set; } = new List<CampaignsVisit>();

    public virtual Deal Deal { get; set; } = null!;

    public virtual ICollection<Execution> Executions { get; set; } = new List<Execution>();

    public virtual ICollection<Period> Periods { get; set; } = new List<Period>();

    public virtual ReportScope ReportScope { get; set; } = null!;

    public virtual ICollection<ReportSet> ReportSets { get; set; } = new List<ReportSet>();
}
