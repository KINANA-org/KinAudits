using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class ReportSet
{
    public long ReportSetId { get; set; }

    public long SurveyReportId { get; set; }

    public long CampaignId { get; set; }

    public string ReportSetName { get; set; } = null!;

    public string ReportSetNameEn { get; set; } = null!;

    public long? OutletId { get; set; }

    public long? OutletTypeId { get; set; }

    public long? ChainId { get; set; }

    public long? IndustryId { get; set; }

    public long? SegmentId { get; set; }

    public long? ClassificationId { get; set; }

    public long? CategoryId { get; set; }

    public string? Answer { get; set; }

    public long? CalculationMethodId { get; set; }

    public long? PresentationFormId { get; set; }

    public long? PackUseId { get; set; }

    public long? GroupedBy { get; set; }

    public long? HeaderGroupedBy { get; set; }

    public long SurveyId { get; set; }

    public bool IsPublished { get; set; }

    public string? PublishNotes { get; set; }

    public string? HeaderNotes { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual CalculationMethod? CalculationMethod { get; set; }

    public virtual Campaign Campaign { get; set; } = null!;

    public virtual ICollection<CampaignsBrandsQuestion> CampaignsBrandsQuestions { get; set; } = new List<CampaignsBrandsQuestion>();

    public virtual ICollection<CampaignsManufacturersQuestion> CampaignsManufacturersQuestions { get; set; } = new List<CampaignsManufacturersQuestion>();

    public virtual ICollection<CampaignsProductsQuestion> CampaignsProductsQuestions { get; set; } = new List<CampaignsProductsQuestion>();

    public virtual Category? Category { get; set; }

    public virtual Chain? Chain { get; set; }

    public virtual Classification? Classification { get; set; }

    public virtual ICollection<ExecutionReportsInstance> ExecutionReportsInstances { get; set; } = new List<ExecutionReportsInstance>();

    public virtual Industry? Industry { get; set; }

    public virtual Outlet? Outlet { get; set; }

    public virtual OutletType? OutletType { get; set; }

    public virtual PackUse? PackUse { get; set; }

    public virtual PresentationForm? PresentationForm { get; set; }

    public virtual Segment? Segment { get; set; }

    public virtual Survey Survey { get; set; } = null!;

    public virtual SurveysReport SurveyReport { get; set; } = null!;

    public virtual ICollection<Execution> Executions { get; set; } = new List<Execution>();
}
