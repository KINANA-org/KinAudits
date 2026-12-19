using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class PackType
{
    public long PackTypeId { get; set; }

    public string PackTypeName { get; set; } = null!;

    public string PackTypeNameEn { get; set; } = null!;

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }

    public virtual ICollection<Pack> Packs { get; set; } = new List<Pack>();
}
