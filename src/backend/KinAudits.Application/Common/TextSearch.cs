namespace KinAudits.Application.Common;

/// <summary>
/// The legacy English-name columns (*NameEN) are <c>varchar</c> (Latin-1). EF sends a search term for them as varchar too,
/// so an Arabic term degrades to "??" and matches names that were stored as "?". The legacy SPs sent nvarchar, which never matched.
/// Search a varchar column only when the term survives the conversion.
/// </summary>
public static class TextSearch
{
    public static bool FitsVarchar(string text) => text.All(c => c <= 'ÿ');

    /// <summary>Property names ending in "En" map to the varchar *NameEN / *TextEN columns.</summary>
    public static bool IsVarcharColumn(string propertyPath) => propertyPath.EndsWith("En", StringComparison.Ordinal);
}
