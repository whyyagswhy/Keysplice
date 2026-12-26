"""Stop packaging if a local build path turns up, even in a Mach-O symbol or string table."""
from pathlib import Path
import sys

markers = ("/Users/", "/home/", "/private/var/folders/", "Intermediates.noindex", "/.work/")
needles = [text.encode(enc) for text in markers for enc in ("utf8", "utf-16le", "utf-16be")]


def inspect(file):
    data = file.read_bytes()
    if any(needle in data for needle in needles):
        raise SystemExit(f"Found a local path in {file.name}. Check that Xcode stripped the Release build before signing.")


if __name__ == "__main__":
    for arg in sys.argv[1:]:
        root = Path(arg).resolve(strict=True)
        if root.is_dir():
            for item in root.rglob("*"):
                if not item.is_symlink() and item.is_file():
                    inspect(item)
        else:
            inspect(root)
        print(f"Local path check passed for {root.name}")
