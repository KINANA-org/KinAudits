using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Chain
{
    public long ChainId { get; set; }

    public string ChainName { get; set; } = null!;

    public string ChainNameEn { get; set; } = null!;

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Outlet> Outlets { get; set; } = new List<Outlet>();

    public virtual ICollection<ReportSet> ReportSets { get; set; } = new List<ReportSet>();

    public virtual ICollection<TempOutlet> TempOutlets { get; set; } = new List<TempOutlet>();
}
