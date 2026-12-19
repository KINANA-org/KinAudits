using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class CustomerUser
{
    public long CustomerUserId { get; set; }

    public string CustomerUserFullName { get; set; } = null!;

    public long CustomerId { get; set; }

    public string MobileNo1 { get; set; } = null!;

    public string? MobileNo2 { get; set; }

    public string Email { get; set; } = null!;

    public string? JobTitle { get; set; }

    public string UserSecId { get; set; } = null!;

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual Customer Customer { get; set; } = null!;
}
