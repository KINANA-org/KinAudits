using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class PackUse
{
    public long PackUseId { get; set; }

    public string PackUseName { get; set; } = null!;

    public string PackUseNameEn { get; set; } = null!;

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Pack> Packs { get; set; } = new List<Pack>();

    public virtual ICollection<ReportSet> ReportSets { get; set; } = new List<ReportSet>();
}
