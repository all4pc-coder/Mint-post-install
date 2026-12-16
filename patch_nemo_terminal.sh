#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Error: Run with sudo (sudo patch_nemo_terminal.sh)" 1>&2
    exit 1
fi

TARGET_PY=$(find /usr/share -name "nemo_terminal.py" 2>/dev/null | head -n 1 || true)

if [[ -z "$TARGET_PY" || ! -f "$TARGET_PY" ]]; then
    echo "Warning: nemo_terminal.py not found. Is nemo-terminal installed?" 1>&2
    exit 0
fi

if grep -q "#141416" "$TARGET_PY"; then
    echo "nemo-terminal theme is already applied."
    exit 0
fi

cp "$TARGET_PY" "${TARGET_PY}.bak"

python3 -c '
import sys, re

path = sys.argv[1]
with open(path, "r", encoding="utf-8") as f:
    content = f.read()

pattern = r"^([ \t]*)(self\.term\s*=\s*Vte\.Terminal\(\).*)$"
match = re.search(pattern, content, flags=re.MULTILINE)
if not match:
    sys.exit("Could not locate Vte.Terminal() initialization in nemo_terminal.py")

indent = match.group(1)
theme_block = (
    f"{indent}# --- start custom theming ---\n"
    f"{indent}self.term.set_font(Pango.FontDescription.from_string(\"DejaVu Sans Mono, 13\"))\n"
    f"{indent}self.term.set_scroll_on_output(True)\n"
    f"{indent}self.term.set_scroll_on_keystroke(True)\n"
    f"{indent}fg = Gdk.RGBA()\n"
    f"{indent}fg.parse(\"#E6E6E6\")\n"
    f"{indent}bg = Gdk.RGBA()\n"
    f"{indent}bg.parse(\"#141416\")\n"
    f"{indent}self.term.set_colors(fg, bg, [])\n"
    f"{indent}# --- end custom theming ---"
)

updated = re.sub(pattern, r"\1\2\n" + theme_block, content, count=1, flags=re.MULTILINE)
with open(path, "w", encoding="utf-8") as f:
    f.write(updated)
' "$TARGET_PY"

echo "Successfully applied custom colors to $TARGET_PY"
