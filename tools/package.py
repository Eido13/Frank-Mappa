"""Build the ReaPack index and a manual-install ZIP from the same files."""
import argparse
import hashlib
from pathlib import Path
from urllib.parse import quote
from xml.etree import ElementTree as xml
from zipfile import ZIP_DEFLATED, ZipFile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("source_url", help="Base URL of the immutable source revision")
parser.add_argument("--version", default="5.7.4")
parser.add_argument("--output", type=Path, default=Path("."))
parser.add_argument("--previous-index", type=Path, help="Existing index to preserve older releases")
parser.add_argument("--changelog", default="Initial public ReaPack release.")
args = parser.parse_args()
root = Path(__file__).resolve().parents[1]

files = [
    ("effect", path, path.name)
    for path in sorted((root / "Effects").glob("*.jsfx"))
]
files += [
    ("script", path, path.name)
    for path in sorted((root / "Scripts").iterdir()) if path.is_file()
]
files += [("data", root / "Data/Frank-Mappa/Owners-Manual.pdf", "Frank-Mappa/Owners-Manual.pdf")]
files += [
    ("data", path, path.relative_to(root / "Data").as_posix())
    for path in sorted((root / "Data/Frank-Mappa/StreamDeck").glob("*.streamDeckPlugin"))
]

if args.previous_index:
    index = xml.parse(args.previous_index).getroot()
    package = index.find("./category[@name='MIDI']/reapack[@name='Frank_Mappa_5.6.1.jsfx']")
    if package is None or index.get("name") != "Frank Mappa":
        parser.error("The previous index does not contain the Frank Mappa package")
    if package.find(f"./version[@name='{args.version}']") is not None:
        parser.error(f"Version {args.version} is already in the index")
else:
    index = xml.Element("index", version="1", name="Frank Mappa")
    category = xml.SubElement(index, "category", name="MIDI")
    package = xml.SubElement(category, "reapack", name="Frank_Mappa_5.6.1.jsfx",
                             type="effect", desc="Frank Mappa")
version = xml.SubElement(package, "version", name=args.version, author="Eido")
xml.SubElement(version, "changelog").text = args.changelog
args.output.mkdir(parents=True, exist_ok=True)
with ZipFile(args.output / f"Frank-Mappa-{args.version}.zip", "w", ZIP_DEFLATED) as archive:
    for kind, source, target in files:
        attributes = {"type": kind, "file": target}
        if source.name.endswith(("_setup.lua", "_recording_helper.lua")):
            attributes["main"] = "main"
        if source.suffix in (".applescript", ".streamDeckPlugin"):
            attributes["platform"] = "darwin"
        attributes["hash"] = "1220" + hashlib.sha256(source.read_bytes()).hexdigest()
        url = quote(source.relative_to(root).as_posix(), safe="/")
        xml.SubElement(version, "source", attributes).text = f"{args.source_url.rstrip('/')}/{url}"
        directory = {"effect": "Effects/Frank Mappa/MIDI", "script": "Scripts/Frank Mappa/MIDI",
                     "data": "Data"}[kind]
        archive.write(source, f"{directory}/{target}")
    archive.write(root / "README.md", "README.md")
    for changelog in sorted((root / "docs").glob("* Changelog.md")):
        archive.write(changelog, f"Docs/{changelog.name}")
xml.indent(index)
xml.ElementTree(index).write(args.output / "index.xml", encoding="utf-8", xml_declaration=True)
