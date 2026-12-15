from pathlib import Path
import json
import plistlib
import re
import xml.etree.ElementTree as ET

repo = Path(__file__).resolve().parent.parent

# 1. Validate all plist / entitlements files
plist_files = [
    repo / "HermesEnabler2" / "Info.plist",
    repo / "HermesEnabler2" / "HermesEnabler2.entitlements",
    repo / "HermesMac" / "Info.plist",
    repo / "HermesMac" / "HermesMac.entitlements",
]
for path in plist_files:
    assert path.exists(), f"Missing {path}"
    with path.open("rb") as f:
        data = plistlib.load(f)
    assert isinstance(data, dict), f"Invalid plist root in {path}"

watch_info = plistlib.loads((repo / "HermesEnabler2" / "Info.plist").read_bytes())
assert "_hermesenabler._tcp" in watch_info.get("NSBonjourServices", [])
assert watch_info.get("NSLocalNetworkUsageDescription")

mac_info = plistlib.loads((repo / "HermesMac" / "Info.plist").read_bytes())
assert "_hermesenabler._tcp" in mac_info.get("NSBonjourServices", [])
assert mac_info.get("NSLocalNetworkUsageDescription")
assert mac_info.get("NSAppTransportSecurity", {}).get("NSAllowsLocalNetworking") is True

watch_ent = plistlib.loads((repo / "HermesEnabler2" / "HermesEnabler2.entitlements").read_bytes())
assert watch_ent.get("com.apple.security.application-groups") == ["group.$(WATCH_BUNDLE_IDENTIFIER)"]

mac_ent = plistlib.loads((repo / "HermesMac" / "HermesMac.entitlements").read_bytes())
assert mac_ent.get("com.apple.security.network.client") is True
assert mac_ent.get("com.apple.security.files.user-selected.read-write") is True

# 2. Validate macOS AppIcon JSON
icon_json = json.loads((repo / "HermesMac" / "Assets.xcassets" / "AppIcon.appiconset" / "Contents.json").read_text())
assert icon_json["images"][0]["idiom"] == "mac"

# 3. Validate schemes XML
for scheme in ("HermesEnabler2.xcscheme", "HermesMac.xcscheme"):
    scheme_path = repo / "HermesEnabler2.xcodeproj" / "xcshareddata" / "xcschemes" / scheme
    assert scheme_path.exists(), f"Missing scheme {scheme}"
    ET.parse(scheme_path)

# 4. Validate project.pbxproj structure & watch-only / macOS settings
pbx_text = (repo / "HermesEnabler2.xcodeproj" / "project.pbxproj").read_text()
assert "WKCompanionAppBundleIdentifier" not in pbx_text, "Watch target must not depend on an iPhone companion app"
assert "HermesCompanion" not in pbx_text, "Legacy iPhone companion target should be removed"
assert pbx_text.count("INFOPLIST_KEY_WKApplication = YES;") == 2
assert pbx_text.count("INFOPLIST_KEY_WKRunsIndependentlyOfCompanionApp = YES;") == 2
assert pbx_text.count("SKIP_INSTALL = NO;") == 2
assert pbx_text.count("SDKROOT = macosx;") == 2
assert pbx_text.count("SDKROOT = watchos;") == 2
assert pbx_text.count("{") == pbx_text.count("}"), "Unbalanced braces in project.pbxproj"
assert pbx_text.count("(") == pbx_text.count(")"), "Unbalanced parens in project.pbxproj"

# Ensure every declared object ID in sections matches references cleanly
defined_ids = set(re.findall(r"^\t\t([0-9A-F]{24})\b", pbx_text, flags=re.MULTILINE))
assert "4F4A2C4A30A2155900A2BFDC" in defined_ids  # HermesEnabler2 target
assert "B10000000000000000000006" in defined_ids  # HermesMac target
assert "741380D47735EC9F73A4976F" in defined_ids  # Project object

# 5. Validate no WatchConnectivity remnants in HermesEnabler2
for swift_file in (repo / "HermesEnabler2").rglob("*.swift"):
    text = swift_file.read_text()
    assert "WatchConnectivity" not in text, f"Found WatchConnectivity in {swift_file}"

# 6. Validate BQCore.h declarations are implemented in BQCore.m
bq_h = (repo / "HermesEnabler2" / "BQCore.h").read_text()
bq_m = (repo / "HermesEnabler2" / "BQCore.m").read_text()
required_bq_funcs = [
    "BQCheckAccess",
    "BQReadGestaltBackupData",
    "BQDeleteGestaltBackup",
    "BQReadGestaltRawData",
    "BQAccessibleRoots",
    "BQListDirectory",
    "BQReadFileAtPath",
    "BQWriteFileAtPath",
    "BQDeleteFileAtPath",
    "BQCreateDirectoryAtPath",
]
for fn in required_bq_funcs:
    assert f"{fn}(" in bq_h, f"{fn} missing from BQCore.h"
    assert f"{fn}(" in bq_m, f"{fn} missing from BQCore.m"

# 7. Validate REST/Webhook protocol contract between WatchAPIHandler and HermesMac
server_api = (repo / "HermesEnabler2" / "Server" / "WatchAPIHandler.swift").read_text()
mac_client = (repo / "HermesMac" / "Services" / "WatchAPIClient.swift").read_text()
mac_models = (repo / "HermesMac" / "Models" / "WatchModels.swift").read_text()

required_routes = [
    "/api/ping",
    "/api/info",
    "/api/tweaks",
    "/api/respring",
    "/api/backups",
    "/api/backups/import",
    "/api/gestalt",
    "/api/fs/roots",
    "/api/fs/list",
    "/api/fs/file",
    "/api/fs/mkdir",
    "/api/logs",
]
for route in required_routes:
    assert f'"{route}"' in server_api, f"Route {route} missing from WatchAPIHandler.swift"
    assert f'"{route}"' in mac_client, f"Route {route} missing from WatchAPIClient.swift"
assert '"/api/webhook"' in server_api, "Webhook route missing from WatchAPIHandler.swift"

# Every preset ID in HermesCatalog.presets must be supported in WatchAPIHandler.presetMap
preset_ids = re.findall(r'TweakPreset\(\s*id:\s*"([^"]+)"', mac_models)
assert len(preset_ids) >= 5
for pid in preset_ids:
    assert f'case "{pid}":' in server_api, f"Preset {pid} missing from WatchAPIHandler.presetMap"

# Every WatchTweaksValues property must be populated by WatchAPIHandler.readCurrentTweaksPayload
tweak_block = re.search(r"struct WatchTweaksValues:.*?\{(.*?)\n\}", mac_models, re.DOTALL)
assert tweak_block
tweak_props = re.findall(r"var\s+(\w+):", tweak_block.group(1))
assert len(tweak_props) == 30, f"Expected 30 tweak fields, got {len(tweak_props)}"
for prop in tweak_props:
    assert f'"{prop}":' in server_api, f"Tweak key {prop} missing from WatchAPIHandler.swift"

# 8. Basic balanced brace check on all Swift files in HermesEnabler2 and HermesMac
def check_balanced_delimiters(path: Path) -> None:
    text = path.read_text()
    # Strip string literals and comments (simple state machine)
    i = 0
    n = len(text)
    braces = 0
    parens = 0
    brackets = 0
    while i < n:
        c = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        if c == "/" and nxt == "/":
            i = text.find("\n", i)
            if i == -1:
                break
            continue
        if c == "/" and nxt == "*":
            end = text.find("*/", i + 2)
            assert end != -1, f"Unterminated block comment in {path}"
            i = end + 2
            continue
        if text[i:i+3] == '"""':
            end = text.find('"""', i + 3)
            assert end != -1, f"Unterminated multiline string in {path}"
            i = end + 3
            continue
        if c == '"':
            i += 1
            while i < n and text[i] != '"':
                if text[i] == "\\":
                    i += 2
                else:
                    i += 1
            i += 1
            continue
        if c == "{":
            braces += 1
        elif c == "}":
            braces -= 1
            assert braces >= 0, f"Extra closing brace in {path}"
        elif c == "(":
            parens += 1
        elif c == ")":
            parens -= 1
            assert parens >= 0, f"Extra closing paren in {path}"
        elif c == "[":
            brackets += 1
        elif c == "]":
            brackets -= 1
            assert brackets >= 0, f"Extra closing bracket in {path}"
        i += 1
    assert braces == 0, f"Unbalanced braces ({braces}) in {path}"
    assert parens == 0, f"Unbalanced parens ({parens}) in {path}"
    assert brackets == 0, f"Unbalanced brackets ({brackets}) in {path}"

for folder in ("HermesEnabler2", "HermesMac"):
    for swift_file in (repo / folder).rglob("*.swift"):
        check_balanced_delimiters(swift_file)

print("All watch-only + HermesMac architecture, plist, pbxproj, and API contract checks passed!")
