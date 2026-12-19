using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Report
{
    public long ReportId { get; set; }

    public string ReportName { get; set; } = null!;

    public string ReportNameEn { get; set; } = null!;

    public long ReportTypeId { get; set; }

    public bool IsAppRecord { get; set; }

    public bool IsDefault { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ReportType ReportType { get; set; } = null!;

    public virtual ICollection<ReportsQuestion> ReportsQuestions { get; set; } = new List<ReportsQuestion>();

    public virtual ICollection<SurveysReport> SurveysReports { get; set; } = new List<SurveysReport>();
}
