using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Visit
{
    public long VisitId { get; set; }

    public long EmployeeId { get; set; }

    public long ScheduleId { get; set; }

    public long OutletId { get; set; }

    public long VisitFreqNo { get; set; }

    public DateTime AssignedDate { get; set; }

    public DateTime? DeadlineDate { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<BrandsSurvey> BrandsSurveys { get; set; } = new List<BrandsSurvey>();

    public virtual ICollection<CampaignsVisit> CampaignsVisits { get; set; } = new List<CampaignsVisit>();

    public virtual Employee Employee { get; set; } = null!;

    public virtual ICollection<ManufacturersSurvey> ManufacturersSurveys { get; set; } = new List<ManufacturersSurvey>();

    public virtual Outlet Outlet { get; set; } = null!;

    public virtual ICollection<ProductsSurvey> ProductsSurveys { get; set; } = new List<ProductsSurvey>();

    public virtual Schedule Schedule { get; set; } = null!;

    public virtual VisitDetail? VisitDetail { get; set; }
}
