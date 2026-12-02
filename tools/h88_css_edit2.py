import sys

css_path = sys.argv[1]
with open(css_path, 'r', encoding='utf-8') as f:
    content = f.read()

changes = 0

# 1. Add watch mode styles for new classes (after the existing html.watch .map-th-img line)
watch_marker = "html.watch .map-th-img { border-color: rgba(198,146,47,.15); }"
if watch_marker in content:
    watch_additions = """
html.watch .map-subtitle { color: var(--ink-mid); }
html.watch .map-stage-line { color: rgba(221,205,163,.6); }
html.watch .map-lvl-note { color: var(--ink-mid); }
html.watch .map-hint { color: var(--teal); opacity: .7; }"""
    content = content.replace(watch_marker, watch_marker + watch_additions)
    changes += 1
    print("Added watch mode styles")

# 2. Add mobile styles for new classes (inside the existing mobile media query)
mobile_marker = "  .map-thumb { padding: 6px; }"
if mobile_marker in content:
    mobile_additions = """
  .map-stage-line, .map-lvl-note { max-width: 100%; font-size: .8rem; }
  .map-hint { font-size: .72rem; }"""
    content = content.replace(mobile_marker, mobile_marker + mobile_additions)
    changes += 1
    print("Added mobile styles")

# 3. Add print styles for new classes (inside the existing print media query, after .map-th-img)
print_marker = "  .map-th-img { width: 100px; height: 100px; }\n}"
if print_marker in content:
    print_additions = """  .map-subtitle, .map-stage-line, .map-lvl-note { color: #333; }
  .map-hint { color: #555; }
}"""
    content = content.replace(print_marker, print_additions)
    changes += 1
    print("Added print styles")

with open(css_path, 'w', encoding='utf-8') as f:
    f.write(content)

print(f"CSS updated with {changes} additional sections")
