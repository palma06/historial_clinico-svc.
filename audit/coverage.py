"""Lee la cobertura de líneas total, con precisión de dos decimales."""
import sys
from xml.etree import ElementTree

root = ElementTree.parse(sys.argv[1]).getroot()
lines = root.find("counter[@type='LINE']")
covered = int(lines.attrib["covered"])
missed = int(lines.attrib["missed"])
print(f"{100 * covered / (covered + missed):.2f}")
