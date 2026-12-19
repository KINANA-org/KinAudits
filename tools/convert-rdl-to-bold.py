"""Convert the legacy SSRS project (RetailReports, 66 RDL) into self-contained RDL files for Bold Reports.

What changes in each report, and nothing else:
  * The shared data source reference (``<DataSourceReference>RetailAuditDb</DataSourceReference>``) becomes an
    embedded SQL Server data source. Bold Reports runs the report inside the API, where there is no report
    server to resolve shared data sources; the API sets the real connection string at render time
    (``BoldReportRenderer``), so the placeholder written here is never used to connect.

Layout, datasets (stored procedures), parameters and expressions are kept byte for byte.

Usage:  python tools/convert-rdl-to-bold.py <legacy RetailReports folder> [output folder]
"""
import pathlib
import re
import sys

PLACEHOLDER = "Data Source=.;Initial Catalog=RetailAudit"  # replaced at runtime by the API

DATA_SOURCE_REF = re.compile(
    r"(?P<indent>[ \t]*)<DataSourceReference>\s*RetailAuditDb\s*</DataSourceReference>"
)


def embedded(indent: str, nl: str) -> str:
    inner = indent + "  "
    return nl.join([
        f"{indent}<ConnectionProperties>",
        f"{inner}<DataProvider>SQL</DataProvider>",
        f"{inner}<ConnectString>{PLACEHOLDER}</ConnectString>",
        f"{inner}<IntegratedSecurity>true</IntegratedSecurity>",
        f"{indent}</ConnectionProperties>",
    ])


def convert(text: str, name: str) -> str:
    nl = "\r\n" if "\r\n" in text else "\n"
    converted, count = DATA_SOURCE_REF.subn(lambda m: embedded(m.group("indent"), nl), text)
    if count == 0:
        raise SystemExit(f"{name}: no RetailAuditDb data source reference found")
    if "<DataSourceReference>" in converted:
        raise SystemExit(f"{name}: references a shared data source other than RetailAuditDb")
    if "<SharedDataSetReference>" in converted:
        raise SystemExit(f"{name}: uses a shared dataset, which the conversion does not handle")
    return converted


def main() -> None:
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    source = pathlib.Path(sys.argv[1])
    target = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else (
        pathlib.Path(__file__).resolve().parent.parent / "src/backend/KinAudits.Infrastructure/Reporting/Reports"
    )
    files = sorted(source.glob("*.rdl"))  # the project folder only; bin/ holds stale build copies
    if not files:
        raise SystemExit(f"No .rdl files in {source}")
    target.mkdir(parents=True, exist_ok=True)
    for f in files:
        raw = f.read_bytes()
        bom = raw.startswith(b"\xef\xbb\xbf")
        text = raw.decode("utf-8-sig")
        out = convert(text, f.name)
        (target / f.name).write_bytes((b"\xef\xbb\xbf" if bom else b"") + out.encode("utf-8"))
    print(f"Converted {len(files)} reports into {target}")


if __name__ == "__main__":
    main()
