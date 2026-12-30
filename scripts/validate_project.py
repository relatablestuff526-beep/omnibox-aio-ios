#!/usr/bin/env python3
"""Static validation checks for OmniBox before pushing to macOS CI."""
import plistlib
import re
import sys
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ERRORS = []

def check_balanced(path: Path, text: str):
    stack = []
    pairs = {"(": ")", "[": "]", "{": "}"}
    i = 0
    n = len(text)
    in_line_comment = False
    block_comment = 0
    in_str = False
    in_multiline = False
    in_raw_hashes = 0

    while i < n:
        c = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        if in_line_comment:
            if c == "\n":
                in_line_comment = False
            i += 1
            continue
        if block_comment > 0:
            if c == "/" and nxt == "*":
                block_comment += 1
                i += 2
                continue
            if c == "*" and nxt == "/":
                block_comment -= 1
                i += 2
                continue
            i += 1
            continue
        if in_multiline:
            if text.startswith('"""', i) and (i == 0 or text[i - 1] != "\\"):
                in_multiline = False
                i += 3
                continue
            i += 1
            continue
        if in_str:
            if c == "\\" and in_raw_hashes == 0:
                if nxt == "(":
                    stack.append(("INTERP", i))
                    in_str = False
                    i += 2
                    continue
                i += 2
                continue
            if c == '"':
                if in_raw_hashes > 0:
                    if text[i + 1 : i + 1 + in_raw_hashes] == "#" * in_raw_hashes:
                        in_str = False
                        i += 1 + in_raw_hashes
                        in_raw_hashes = 0
                        continue
                else:
                    in_str = False
                    i += 1
                    continue
            i += 1
            continue

        if c == "/" and nxt == "/":
            in_line_comment = True
            i += 2
            continue
        if c == "/" and nxt == "*":
            block_comment += 1
            i += 2
            continue
        if text.startswith('"""', i):
            in_multiline = True
            i += 3
            continue
        if c == "#" and nxt == '"':
            j = i
            while j < n and text[j] == "#":
                j += 1
            if j < n and text[j] == '"':
                in_raw_hashes = j - i
                in_str = True
                i = j + 1
                continue
        if c == '"':
            in_str = True
            i += 1
            continue
        if c in pairs:
            stack.append((c, i))
        elif c in pairs.values():
            if not stack:
                line = text.count("\n", 0, i) + 1
                ERRORS.append(f"{path}:{line}: unexpected '{c}'")
                return
            top, pos = stack.pop()
            if top == "INTERP":
                if c != ")":
                    line = text.count("\n", 0, i) + 1
                    ERRORS.append(f"{path}:{line}: unclosed string interpolation got '{c}'")
                    return
                in_str = True
            elif pairs[top] != c:
                line = text.count("\n", 0, i) + 1
                ERRORS.append(f"{path}:{line}: mismatched '{top}' with '{c}'")
                return
        i += 1

    if in_str or in_multiline:
        ERRORS.append(f"{path}: unclosed string literal")
    if block_comment > 0:
        ERRORS.append(f"{path}: unclosed block comment")
    for tok, pos in stack:
        line = text.count("\n", 0, pos) + 1
        ERRORS.append(f"{path}:{line}: unclosed '{tok}'")

def main():
    swift_files = sorted(ROOT.rglob("*.swift"))
    if not swift_files:
        ERRORS.append("No Swift files found!")
    print(f"Checking {len(swift_files)} Swift files...")
    for sf in swift_files:
        try:
            text = sf.read_text(encoding="utf-8")
        except Exception as e:
            ERRORS.append(f"{sf}: unreadable UTF-8: {e}")
            continue
        check_balanced(sf.relative_to(ROOT), text)
        if "\t" in text and False:
            pass
        # Catch common placeholder stubs
        if re.search(r"\bfatalError\(\s*\"TODO", text):
            ERRORS.append(f"{sf}: contains TODO fatalError")

    # Check Info.plist
    plist_path = ROOT / "OmniBox" / "Info.plist"
    try:
        with plist_path.open("rb") as f:
            pl = plistlib.load(f)
        for req in [
            "CFBundleIdentifier", "CFBundleShortVersionString", "NSCameraUsageDescription",
            "NSMicrophoneUsageDescription", "NSLocationWhenInUseUsageDescription",
            "NSFaceIDUsageDescription", "NSMotionUsageDescription",
            "NSPhotoLibraryUsageDescription", "NSSpeechRecognitionUsageDescription",
            "UILaunchScreen",
        ]:
            if req not in pl:
                ERRORS.append(f"Info.plist missing key: {req}")
    except Exception as e:
        ERRORS.append(f"Info.plist invalid XML: {e}")

    # Check AppIcon
    icon = ROOT / "OmniBox" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon-1024.png"
    if not icon.exists():
        ERRORS.append("AppIcon-1024.png missing")
    else:
        im = Image.open(icon)
        if im.size != (1024, 1024):
            ERRORS.append(f"AppIcon wrong size: {im.size}")
        if im.mode != "RGB":
            ERRORS.append(f"AppIcon must be RGB without alpha, got {im.mode}")

    # Check project.yml exists
    if not (ROOT / "project.yml").exists():
        ERRORS.append("project.yml missing")

    if ERRORS:
        print("VALIDATION FAILED:")
        for e in ERRORS:
            print("  ERROR:", e)
        sys.exit(1)
    print(f"All static checks passed! ({len(swift_files)} Swift files, Info.plist, AppIcon, project.yml)")

if __name__ == "__main__":
    main()
