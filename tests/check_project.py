"""Static checks: project wiring, plists, payload contract, iOS 15 API hygiene."""
import pathlib
import plistlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
errors = []


def strip_swift(text):
    out, i, n = [], 0, len(text)
    while i < n:
        if text.startswith('"""', i):
            end = text.find('"""', i + 3)
            i = n if end < 0 else end + 3
            continue
        ch = text[i]
        if ch == '"':
            i += 1
            while i < n:
                if text[i] == "\\":
                    i += 2
                    continue
                if text[i] == '"':
                    i += 1
                    break
                i += 1
            continue
        if text.startswith("//", i):
            nl = text.find("\n", i)
            i = n if nl < 0 else nl
            continue
        if text.startswith("/*", i):
            end = text.find("*/", i + 2)
            i = n if end < 0 else end + 2
            continue
        out.append(ch)
        i += 1
    return "".join(out)


for path in sorted(ROOT.rglob("*.swift")):
    code = strip_swift(path.read_text(encoding="utf-8"))
    for op, cl, label in [("{", "}", "braces"), ("(", ")", "parens"), ("[", "]", "brackets")]:
        if code.count(op) != code.count(cl):
            errors.append("%s: unbalanced %s (%d/%d)" % (path.relative_to(ROOT), label, code.count(op), code.count(cl)))

for name in ["App/Info.plist", "App/ViaMake.entitlements"]:
    try:
        plistlib.loads((ROOT / name).read_bytes())
    except Exception as exc:  # noqa: BLE001
        errors.append("%s: invalid plist (%s)" % (name, exc))

js = (ROOT / "App/Engine/payload.js").read_text(encoding="utf-8")
swift = (ROOT / "App/Engine/WebPayload.swift").read_text(encoding="utf-8")
if "__FP_CONFIG" not in js:
    errors.append("payload.js: no longer reads __FP_CONFIG")
if "globalThis.__FP_CONFIG = " not in swift:
    errors.append("WebPayload.swift: does not prepend the config object")
if "delete globalThis.__FP_CONFIG" not in js:
    errors.append("payload.js: config is not destroyed after read")

js_keys = set(re.findall(r"\bP\.([A-Za-z_][A-Za-z0-9_]*)", js))
swift_keys = set(re.findall(r'd\["([A-Za-z_][A-Za-z0-9_]*)"\]', swift))
optional = {"vendorSub", "productSub", "uaArch", "uaBitness"}
missing = sorted(js_keys - swift_keys - optional)
if missing:
    errors.append("payload reads keys WebPayload never sends: " + ", ".join(missing))

model = (ROOT / "App/Models/MakeProfile.swift").read_text(encoding="utf-8")
fields = set(re.findall(r"var\s+([A-Za-z_][A-Za-z0-9_]*)\s*:", model))
used = set(re.findall(r"\bp\.([A-Za-z_][A-Za-z0-9_]*)", swift))
missing_fields = sorted(used - fields)
if missing_fields:
    errors.append("WebPayload uses missing profile fields: " + ", ".join(missing_fields))

# iOS 15 deployment: flag APIs introduced in 16+ that we have consciously banned here.
banned = [
    "LabeledContent(",
    "presentationDetents",
    "NavigationStack",
    "ContentUnavailableView",
    ".fontWeight(",
    ".monospaced()",
    ".scrollDisabled",
]
for path in ROOT.rglob("*.swift"):
    text = path.read_text(encoding="utf-8")
    for needle in banned:
        if needle in text:
            errors.append("%s: uses iOS 16+ API %s" % (path.relative_to(ROOT), needle))

try:
    import yaml
except ImportError:
    yaml = None
if yaml is not None:
    spec = yaml.safe_load((ROOT / "project.yml").read_text(encoding="utf-8"))
    target = spec["targets"]["ViaMake"]
    for source in target.get("sources", []):
        base = ROOT / source["path"]
        if not base.exists():
            errors.append("project.yml: missing source path " + source["path"])
        for excluded in source.get("excludes", []):
            if not (base / excluded).exists():
                errors.append("project.yml: missing excluded file " + excluded)
    if target["settings"]["base"]["INFOPLIST_FILE"] != "App/Info.plist":
        errors.append("project.yml: INFOPLIST_FILE mismatch")
else:
    print("note: pyyaml missing, project.yml not validated")

app = (ROOT / "App/ViaMakeApp.swift").read_text(encoding="utf-8")
if "@main" not in app:
    errors.append("ViaMakeApp.swift: no @main")

for required in [
    "App/Views/MachineCenter.swift",
    "App/Models/Coherence.swift",
    "App/Views/RootView.swift",
    "App/Views/ProfileEditor.swift",
    "App/Web/BrowserController.swift",
    "App/Engine/payload.js",
    "App/Engine/WebPayload.swift",
]:
    if not (ROOT / required).exists():
        errors.append("missing " + required)

if errors:
    print("\n".join("FAIL " + e for e in errors))
    sys.exit(1)
print("project checks OK")
