using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class QuestionAnswerFormat
{
    public long AnswerFormatId { get; set; }

    public string AnswerFormatName { get; set; } = null!;

    public string AnswerFormatNameEn { get; set; } = null!;

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Question> Questions { get; set; } = new List<Question>();
}
