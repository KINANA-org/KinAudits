using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class PackSizeUnit
{
    public long SizeUnitId { get; set; }

    public string SizeUnitName { get; set; } = null!;

    public string SizeUnitNameEn { get; set; } = null!;

    public string SizeUnitLetters { get; set; } = null!;

    public string SizeUnitLettersEn { get; set; } = null!;

    public long UnitValue { get; set; }

    public bool IsActive { get; set; }

    public virtual ICollection<Pack> Packs { get; set; } = new List<Pack>();
}
