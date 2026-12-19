using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class ChoiceList
{
    public long ChoiceListId { get; set; }

    public string ChoiceListName { get; set; } = null!;

    public string? ChoiceListNameEn { get; set; }

    public bool IsAppRecord { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Choice> Choices { get; set; } = new List<Choice>();

    public virtual ICollection<Question> Questions { get; set; } = new List<Question>();
}
