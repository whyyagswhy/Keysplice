"""Set up the installer window and check it on the mounted disk image."""
from pathlib import Path
import argparse
import os
import sys

from ds_store import DSStore
from mac_alias import Alias

POSITIONS = {"Keysplice.app": (155, 189), "Applications": (485, 189)}
BOUNDS = "{{165, 120}, {640, 404}}"
ART = ".background/Install.tiff"


def configure(volume):
    # Point Finder to the volume name it will see on the reader's Mac.
    target = Alias.for_file(str(volume / ART))
    target.volume.posix_path = b"/Volumes/Keysplice"
    with DSStore.open(str(volume / ".DS_Store"), "w+") as store:
        window = store["."]
        window["vSrn"] = ("long", 1)
        window["vstl"] = ("type", b"icnv")
        window["bwsp"] = {
            "ShowStatusBar": False, "ShowPathbar": False, "ShowTabView": False,
            "ShowToolbar": False, "ShowSidebar": False, "ContainerShowSidebar": False,
            "SidebarWidth": 0, "WindowBounds": BOUNDS,
        }
        window["icvp"] = {
            "viewOptionsVersion": 1, "arrangeBy": "none", "iconSize": 110.0,
            "gridOffsetX": 0.0, "gridOffsetY": 0.0, "gridSpacing": 100.0,
            "textSize": 14.0, "labelOnBottom": True, "showIconPreview": True,
            "showItemInfo": False, "backgroundType": 2,
            "backgroundColorRed": 0.94, "backgroundColorGreen": 0.93,
            "backgroundColorBlue": 0.90, "backgroundImageAlias": target.to_bytes(),
            "scrollPositionX": 0.0, "scrollPositionY": 0.0,
        }
        for name, position in POSITIONS.items():
            store[name]["Iloc"] = position


def verify(volume):
    metadata = volume / ".DS_Store"
    raw = metadata.read_bytes()
    for marker in (b"/Users/", b"/private/var/", b"/home/"):
        if marker in raw or marker.decode().encode("utf-16-be") in raw:
            raise ValueError("Finder still points to a folder on the build Mac.")
    with DSStore.open(str(metadata), "r") as store:
        if store["."]["bwsp"]["WindowBounds"] != BOUNDS:
            raise ValueError("The Finder window position or size differs from the installer layout.")
        target = Alias.from_bytes(store["."]["icvp"]["backgroundImageAlias"])
        if target.target.posix_path != "/" + ART or target.volume.posix_path != "/Volumes/Keysplice":
            raise ValueError("The alias doesn't point to the installer background on the Keysplice volume.")
        for name, position in POSITIONS.items():
            if tuple(store[name]["Iloc"]) != position:
                raise ValueError(f"The {name} icon moved from its expected position.")
    if os.readlink(volume / "Applications") != "/Applications":
        raise ValueError("The Applications link must point to /Applications.")
    if not (volume / ART).is_file() or not (volume / "Keysplice.app/Contents/MacOS/Keysplice").is_file():
        raise ValueError("The disk image is missing the installer background or the Keysplice executable.")
    print("Checked the Finder window, both icon positions, the background and the Applications link.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mount", type=Path)
    parser.add_argument("--check", action="store_true")
    options = parser.parse_args()
    root = options.mount.resolve(strict=True)
    if not root.is_mount() or root.name != "Keysplice" or ".work" not in root.parts:
        sys.exit("Mount the Keysplice volume inside the project’s .work folder first.")
    if not options.check:
        configure(root)
    verify(root)
