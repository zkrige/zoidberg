import sys
from pathlib import Path

from fontTools.ttLib import TTFont
from fontTools.ttLib.ttCollection import TTCollection

DEBIAN = Path("/usr/share/fonts/truetype")
EXTRA = Path(sys.argv[1])
FONTS = Path("/System/Library/Fonts")
SUPPLEMENTAL = FONTS / "Supplemental"

SANS = DEBIAN / "liberation2/LiberationSans-Regular.ttf"
SANS_BOLD = DEBIAN / "liberation2/LiberationSans-Bold.ttf"
MONO = DEBIAN / "dejavu/DejaVuSansMono.ttf"
MONO_BOLD = DEBIAN / "dejavu/DejaVuSansMono-Bold.ttf"
HAND = EXTRA / "PatrickHand-Regular.ttf"
SERIF_BOLD = EXTRA / "Gelasio-Bold.ttf"

AVENIR_BOLD_FACES = {0, 1, 2, 3, 8, 9}

LINKS = {
    SUPPLEMENTAL / "Arial.ttf": SANS,
    SUPPLEMENTAL / "Arial Bold.ttf": SANS_BOLD,
    SUPPLEMENTAL / "Georgia Bold.ttf": SERIF_BOLD,
}

COLLECTIONS = {
    "Menlo.ttc": [MONO, MONO_BOLD],
    "Noteworthy.ttc": [HAND, HAND],
    "HelveticaNeue.ttc": [SANS, SANS_BOLD],
    "Avenir Next.ttc": [SANS_BOLD if i in AVENIR_BOLD_FACES else SANS for i in range(12)],
}


def save_collection(name, faces):
    collection = TTCollection()
    collection.fonts = [TTFont(face) for face in faces]
    collection.save(FONTS / name)


def main():
    SUPPLEMENTAL.mkdir(parents=True, exist_ok=True)
    for link, target in LINKS.items():
        link.symlink_to(target)
    for name, faces in COLLECTIONS.items():
        save_collection(name, faces)


main()
