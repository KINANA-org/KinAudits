using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class VisitDetail
{
    public long VisitId { get; set; }

    public DateTime? StartTime { get; set; }

    public DateTime? EndTime { get; set; }

    public string? VisitPicPath { get; set; }

    public DateOnly? EligibleFrom { get; set; }

    public long? StatusId { get; set; }

    public double? StartLatitude { get; set; }

    public double? EndLatitude { get; set; }

    public double? StartLongitude { get; set; }

    public double? EndLongitude { get; set; }

    public long? FailureReasonCode { get; set; }

    public string? Remarks { get; set; }

    public string? SurveyorComments { get; set; }

    public virtual FailureReason? FailureReasonCodeNavigation { get; set; }

    public virtual Status? Status { get; set; }

    public virtual Visit Visit { get; set; } = null!;
}
