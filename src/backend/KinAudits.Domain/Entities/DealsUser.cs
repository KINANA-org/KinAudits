using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class DealsUser
{
    public long DealId { get; set; }

    public string UserSecId { get; set; } = null!;

    public virtual Deal Deal { get; set; } = null!;
}
