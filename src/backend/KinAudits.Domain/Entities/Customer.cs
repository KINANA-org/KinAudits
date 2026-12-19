using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Customer
{
    public long CustomerId { get; set; }

    public string CustomerName { get; set; } = null!;

    public string CustomerNameEn { get; set; } = null!;

    public string? CustomerAddress { get; set; }

    public string? CustomerTelNo { get; set; }

    public string? CustomerEmail { get; set; }

    public string? CustomerFax { get; set; }

    public string? ContactPerson { get; set; }

    public string? ContactTelNo { get; set; }

    public string? ContactEmail { get; set; }

    public string? LogoImgPath { get; set; }

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<CustomerUser> CustomerUsers { get; set; } = new List<CustomerUser>();

    public virtual ICollection<Deal> Deals { get; set; } = new List<Deal>();
}
