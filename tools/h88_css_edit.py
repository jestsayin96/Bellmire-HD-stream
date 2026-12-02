import sys

css_path = sys.argv[1]
with open(css_path, 'r', encoding='utf-8') as f:
    content = f.read()

# Insert new map styles after .map-th-cur line, before the OBS overlay comment
new_css = """
/* Map: H88 — text from hub_map_text (C-329) */
.map-subtitle { font-size: .88rem; color: var(--ink-mid); margin: 0 0 14px; font-style: italic; text-align: center; }
.map-stage-line { font-size: .88rem; color: var(--parch-dim); margin: 8px auto 0; max-width: 420px; text-align: center; line-height: 1.5; }
.map-lvl-note { font-size: .82rem; color: var(--ink-mid); margin: 6px auto 0; max-width: 420px; text-align: center; line-height: 1.45; }
.map-hint { font-size: .76rem; color: var(--teal); margin: 10px auto 0; text-align: center; opacity: .8; }
"""

marker = "/* Map: OBS overlay dark mode */"
if marker not in content:
    print("ERROR: Could not find OBS overlay marker")
    sys.exit(1)

content = content.replace(marker, new_css + marker)

with open(css_path, 'w', encoding='utf-8') as f:
    f.write(content)

print("CSS updated successfully")
