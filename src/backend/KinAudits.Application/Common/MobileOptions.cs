namespace KinAudits.Application.Common;

public sealed class MobileOptions
{
    public const string Section = "Mobile";
    /// <summary>Legacy MOBILE_APP-VERSION: login and every mobile call are refused when the app version differs.</summary>
    public string RequiredAppVersion { get; set; } = "4";
    /// <summary>Legacy MOBILE_MAX_COOLERS / PRODUCTS / BRANDS appSettings.</summary>
    public int MaxCoolers { get; set; } = 8;
    public int MaxProducts { get; set; } = 7;
    public int MaxBrands { get; set; } = 3;
}
