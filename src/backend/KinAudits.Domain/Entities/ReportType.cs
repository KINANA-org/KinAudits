using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class ReportType
{
    public long ReportTypeId { get; set; }

    public string ReportTypeName { get; set; } = null!;

    public string ReportTypeNameEn { get; set; } = null!;

    public bool? HasAnswerChoices { get; set; }

    public long MinQuestions { get; set; }

    public long MaxQuestions { get; set; }

    public bool IsAppVisible { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<ReportTemplate> ReportTemplates { get; set; } = new List<ReportTemplate>();

    public virtual ICollection<Report> Reports { get; set; } = new List<Report>();
}
