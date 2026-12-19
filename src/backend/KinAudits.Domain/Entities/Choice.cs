using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Choice
{
    public long ChoiceId { get; set; }

    public string ChoiceText { get; set; } = null!;

    public string ChoiceTextEn { get; set; } = null!;

    public long? ChoiceOrder { get; set; }

    public string? ChoiceValue { get; set; }

    public long ChoiceListId { get; set; }

    public virtual ChoiceList ChoiceList { get; set; } = null!;
}
