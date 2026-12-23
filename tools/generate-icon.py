# Install the approved PlotBox app icon. No external dependencies.
import pathlib
import shutil
import struct

root = pathlib.Path(__file__).resolve().parents[1]
source = root / "tools" / "plotbox-icon.png"
target = root / "ios" / "PlotBoxApp" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon.png"

# iOS App Store icons must be 1024x1024, RGB, and opaque.
header = source.read_bytes()[:33]
if len(header) != 33 or header[:16] != b"\x89PNG\r\n\x1a\n\x00\x00\x00\x0dIHDR":
    raise ValueError("Invalid PNG icon")
width, height, depth, color_type, _, _, _ = struct.unpack(">IIBBBBB", header[16:29])
if (width, height, depth, color_type) != (1024, 1024, 8, 2):
    raise ValueError("App icon must be an opaque 1024x1024 RGB PNG")
shutil.copyfile(source, target)
print("Installed approved PlotBox closed cube icon.")
