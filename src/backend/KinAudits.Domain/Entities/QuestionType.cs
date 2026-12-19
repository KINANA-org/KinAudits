using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class QuestionType
{
    public long QuestionTypeId { get; set; }

    public string QuestionTypeName { get; set; } = null!;

    public string QuestionTypeNameEn { get; set; } = null!;

    public long? AnswerExpectedLength { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Question> Questions { get; set; } = new List<Question>();
}
