"""Verify that a built OpenSnooze iOS app contains only AirMini imports."""
import argparse
from pathlib import Path
import plistlib


def check(app):
    info = plistlib.loads((app / "Info.plist").read_bytes())
    if info["CFBundleIdentifier"] != "com.swiftyspiffy.OpenSnooze":
        raise SystemExit("Expected the OpenSnooze iOS app")
    for bundle in [app, *app.rglob("*.app"), *app.rglob("*.appex")]:
        info = plistlib.loads((bundle / "Info.plist").read_bytes())
        if "UISupportedExternalAccessoryProtocols" in info:
            raise SystemExit(f"Accessory protocol declared in {bundle.name}")
        if "AirMini" in info.get("NSBluetoothAlwaysUsageDescription", ""):
            raise SystemExit(f"AirMini permission prompt in {bundle.name}")
        for path in bundle.glob("*.lproj/InfoPlist.strings"):
            strings = plistlib.loads(path.read_bytes())
            if "AirMini" in strings.get("NSBluetoothAlwaysUsageDescription", ""):
                raise SystemExit(f"AirMini permission prompt in {path}")
        for path in bundle.glob("*.lproj/Localizable.strings"):
            strings = plistlib.loads(path.read_bytes())
            if any(key in strings for key in ("Find my AirMini", "AirMini · Bluetooth", "Read over Bluetooth")):
                raise SystemExit(f"AirMini pairing text in {path}")
        for path in [bundle / info["CFBundleExecutable"], *bundle.glob("*.debug.dylib")]:
            binary = path.read_bytes()
            for marker in (b"com.resmed.rpc", b"ExternalAccessory.framework", b"AirMiniKit",
                           b"AirMiniReader", b"AirMiniBluetooth", b"AirMiniGATT", b"AirMiniDiscovery"):
                if marker in binary:
                    raise SystemExit(f"{marker.decode()} present in {path.name}")
    if any(app.rglob("AirMiniNotices.txt")) or any(app.rglob("AirMini.strings")):
        raise SystemExit("Development-only AirMini resources present")
    print("AirMini distribution check passed")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("app", type=Path)
    check(parser.parse_args().app)
