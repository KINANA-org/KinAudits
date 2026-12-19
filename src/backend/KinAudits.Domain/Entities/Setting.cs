using System;
using System.Collections.Generic;

namespace KinAudits.Domain.Entities;

public partial class Setting
{
    public long SettingId { get; set; }

    public string? SettingName { get; set; }

    public string? SettingNameEn { get; set; }

    public string SettingKey { get; set; } = null!;

    public string SettingValue { get; set; } = null!;

    public bool IsActive { get; set; }

    public string? Remarks { get; set; }
}
