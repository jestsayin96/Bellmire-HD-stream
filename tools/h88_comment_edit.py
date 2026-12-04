import sys

# Update the security comment block above renderMap
appjs_path = sys.argv[1]
with open(appjs_path, 'r', encoding='utf-8') as f:
    content = f.read()

old_comment = """// ============================================================ TOWN MAP (H88)
// A bird's-eye plan view of Bellmire at its current tier. The art lane shipped
// 3 tier PNGs (web/icons/map/map_t{1,2,3}_{256,512}.png); this tab picks the one
// that matches the town's economy level and shows all three for comparison.
// SECURITY: the map file path is built from MAP_TIERS, a page-owned constant array
// of exactly three entries. The town level is a number clamped to 1-3; the index
// is compared against MAP_TIERS.length before use. No snapshot value reaches
// a URL, src, href, style, class, or id. All text through el() (textContent)."""

new_comment = """// ============================================================ TOWN MAP (H88)
// A bird's-eye plan view of Bellmire at its current tier. The art lane shipped
// 3 tier PNGs (web/icons/map/map_t{1,2,3}_{256,512}.png); this tab picks the one
// that matches the town's economy level and shows all three for comparison.
// C-329 integration: stage names, descriptions, level notes, alt text, hints
// and plan note come from LORE_FROZEN.hub_map_text (page-owned, not snapshot).
// SECURITY: the map file path is built from MAP_TIERS, a page-owned constant array
// of exactly three entries. The town level is a number clamped to 1-3; the index
// is compared against MAP_TIERS.length before use. No snapshot value reaches
// a URL, src, href, style, class, or id. All text through el() (textContent).
// LORE_FROZEN text is page-owned and treated the same as hardcoded strings."""

if old_comment in content:
    content = content.replace(old_comment, new_comment)
    print("Updated security comment")
else:
    print("WARNING: Could not find old comment block")

with open(appjs_path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Done")
