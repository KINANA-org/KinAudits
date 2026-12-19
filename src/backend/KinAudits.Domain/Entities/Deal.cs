using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Deal
{
    public long DealId { get; set; }

    public string DealName { get; set; } = null!;

    public string DealNameEn { get; set; } = null!;

    public long CustomerId { get; set; }

    public bool AccessVisitLog { get; set; }

    public bool MonitorProgress { get; set; }

    public bool AutoReporting { get; set; }

    public bool IsPublished { get; set; }

    public string? PublishNotes { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Campaign> Campaigns { get; set; } = new List<Campaign>();

    public virtual Customer Customer { get; set; } = null!;

    public virtual ICollection<DealsUser> DealsUsers { get; set; } = new List<DealsUser>();
}
