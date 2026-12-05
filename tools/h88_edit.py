import json, sys, os

appjs_path = sys.argv[1]
with open(appjs_path, 'r', encoding='utf-8') as f:
    content = f.read()

lines = content.split('\n')
orig_count = len(lines)

# ============================================================
# 1. Replace renderMap (lines 2032-2086, 1-indexed → 2031-2085 0-indexed)
# ============================================================
# Verify the start
assert lines[2031].strip() == 'function renderMap(t) {', f"Line 2032 mismatch: {lines[2031][:60]}"
# Find end: the closing } of renderMap is the first line that is just '}' at 0-indent after line 2032
end_idx = None
for i in range(2032, min(2100, len(lines))):
    if lines[i] == '}':
        end_idx = i
        break
assert end_idx is not None, "Could not find renderMap closing brace"
print(f"renderMap: lines {2032}-{end_idx+1} (0-indexed {2031}-{end_idx})")

new_renderMap = r'''function renderMap(t) {
  const box = $("mapBody");
  if (!box) return;
  box.replaceChildren();
  const mt = LORE_FROZEN && LORE_FROZEN.hub_map_text;
  const lvl = t && t.level != null ? +t.level : NaN;
  const ti = mapTierIndex(lvl);

  if (ti < 0 || ti >= MAP_TIERS.length) {
    box.append(el("p", "empty", mt && mt.missing
      ? mt.missing
      : "The town has not yet reported its level. Once it does, a plan view of Bellmire appears here."));
    return;
  }

  const cur = MAP_TIERS[ti];
  const stage = String(ti + 1);                    // "1", "2", or "3"
  const stageName = (mt && mt.stage_names && mt.stage_names[stage]) || cur.name;
  const stageLine = (mt && mt.stage_lines && mt.stage_lines[stage]) || "";
  const altText   = (mt && mt.alt && mt.alt[stage]) || ("Plan view of Bellmire at the " + cur.name + " stage");
  const floorLvl  = Math.floor(lvl);
  const lvlNote   = (mt && mt.level_notes && mt.level_notes[floorLvl - 1]) || "";
  const tierLabel = (mt && mt.tier_label)
    ? mt.tier_label.replace("{level}", String(floorLvl)).replace("{tier}", stageName)
    : ("Town level " + floorLvl);

  // ---- subtitle
  if (mt && mt.subtitle) box.append(el("p", "map-subtitle", mt.subtitle));

  // ---- main map image
  const fig = document.createElement("figure");
  fig.className = "map-fig";
  const img = document.createElement("img");
  img.className = "map-main";
  img.src = cur.file;    // page-owned constant, never snapshot text
  img.alt = altText;     // from LORE_FROZEN (page-owned), not snapshot
  img.width = 512; img.height = 512; img.loading = "lazy"; img.decoding = "async"; img.draggable = false;
  fig.append(img);
  const cap = document.createElement("figcaption");
  cap.className = "map-cap";
  cap.append(
    el("span", "map-stage", stageName),
    el("span", "map-lvl", tierLabel + " (levels " + cur.range + ")")
  );
  fig.append(cap);
  box.append(fig);

  // ---- stage description + level note
  if (stageLine) box.append(el("p", "map-stage-line", stageLine));
  if (lvlNote) box.append(el("p", "map-lvl-note", lvlNote));

  // ---- hint (next_hint for levels below 9, top_hint for 9+)
  if (mt) {
    const hint = floorLvl >= 9 ? mt.top_hint : mt.next_hint;
    if (hint) box.append(el("p", "map-hint", hint));
  }

  // ---- tier comparison strip
  const legendTitle = (mt && mt.legend_title) || "All three town tiers";
  const strip = el("div", "map-strip");
  strip.setAttribute("role", "group");
  strip.setAttribute("aria-label", legendTitle);
  for (let i = 0; i < MAP_TIERS.length; i++) {
    const m = MAP_TIERS[i];
    const si = String(i + 1);
    const sn = (mt && mt.stage_names && mt.stage_names[si]) || m.name;
    const sAlt = (mt && mt.alt && mt.alt[si]) || (m.name + " tier plan view");
    const sLevels = mt && mt.stage_for_levels && mt.stage_for_levels[si];
    const rangeStr = sLevels
      ? ("Levels " + sLevels[0] + "–" + sLevels[sLevels.length - 1])
      : ("Levels " + m.range);
    const card = el("div", "map-thumb" + (i === ti ? " map-active" : ""));
    const th = document.createElement("img");
    th.className = "map-th-img";
    th.src = m.thumb;      // page-owned constant, never snapshot text
    th.alt = sAlt;         // from LORE_FROZEN (page-owned), not snapshot
    th.width = 256; th.height = 256; th.loading = "lazy"; th.decoding = "async"; th.draggable = false;
    card.append(th);
    card.append(el("span", "map-th-label", sn));
    card.append(el("span", "map-th-range", rangeStr));
    if (i === ti) card.append(el("span", "map-th-cur", "Current"));
    strip.append(card);
  }
  box.append(strip);

  // ---- plan note
  const noteText = (mt && mt.plan_note) || "This is the representative art plan for each stage of growth, not a live layout.";
  box.append(el("p", "note", noteText));
}'''

new_lines = new_renderMap.split('\n')
lines[2031:end_idx+1] = new_lines
print(f"renderMap replaced: {end_idx - 2031 + 1} old lines -> {len(new_lines)} new lines")

# ============================================================
# 2. Update LORE_SRC_SHA and LORE_SRC_DATE
# ============================================================
# Find them (may have shifted after renderMap edit)
for i, line in enumerate(lines):
    if line.startswith('const LORE_SRC_SHA'):
        lines[i] = 'const LORE_SRC_SHA  = "h88_town_map_integration";'
        print(f"Updated LORE_SRC_SHA at line {i+1}")
    elif line.startswith('const LORE_SRC_DATE'):
        lines[i] = 'const LORE_SRC_DATE = "2026-12-02";'
        print(f"Updated LORE_SRC_DATE at line {i+1}")

# ============================================================
# 3. Add hub_map_text to LORE_FROZEN
# ============================================================
hub_map_text = {"title":"The Town Map","subtitle":"What Bellmire looks like at its present size.","tier_label":"Level {level}: {tier}","loading":"The map is being drawn.","missing":"No map for this size yet.","plan_note":"A plan of the town at this size. It shows the buildings, not where any one house stands.","plan_note_short":"A plan, not a survey.","size_label":"Map size","size_small":"Small","size_large":"Large","open_large":"Open the large map","close_large":"Close the map","legend_title":"On the map","stage_names":{"1":"Huts and Turf","2":"Tile and Timber","3":"Stone and Wall"},"stage_lines":{"1":"Thatch roofs on turf. Patched, and held together by hand.","2":"Terracotta tile over timber. The lanes have a shape now.","3":"Stone, wall and gate. The town is built to last."},"stage_for_levels":{"1":[1,2,3,4],"2":[5,6,7,8],"3":[9,10,11,12]},"level_notes":["Four huts on a river bank. The cookfire is the middle of town.","A well in the middle, and a few more roofs round it.","The guild post stands by the track. It has a lamp.","Homes along the cart-track. A pen shared by all of them.","Stalls on the square. The first traders have come.","The chapel and its tower, and a small yard behind.","Workshops by the water. The mill wheel is turning.","Barracks and a training yard. The wall has a watch.","A paved square, more lanes, and a busy ford.","A low wall round the middle of town, and a gate on the road.","A full wall with corner towers. Each quarter flies its banner.","Dense streets, a ring of homes past the wall, and every gate in use."],"alt":{"1":"Plan view of Bellmire as huts with thatch roofs on turf.","2":"Plan view of Bellmire with tiled roofs and lanes.","3":"Plan view of Bellmire with stone buildings, walls and a gate."},"tooltip_level":"Level {level} of 12","next_hint":"The map changes at levels 5 and 9.","top_hint":"This is the largest the town gets. The map will not change again.","stale_hint":"The town may have grown since this map was drawn. Look again in a moment."}

hub_json = json.dumps(hub_map_text, separators=(',', ':'), ensure_ascii=False)

for i, line in enumerate(lines):
    if line.startswith('const LORE_FROZEN'):
        stripped = line.rstrip()
        assert stripped.endswith('};'), f"LORE_FROZEN line does not end with }};: ...{stripped[-20:]}"
        # Insert before the last };
        # stripped[:-2] removes the closing }; of the declaration
        # We add ,"hub_map_text":{...}};
        lines[i] = stripped[:-2] + ',"hub_map_text":' + hub_json + '};'
        print(f"Added hub_map_text to LORE_FROZEN at line {i+1}")
        # Verify the JSON is valid by parsing
        # Extract just the LORE_FROZEN value
        idx_eq = lines[i].index('= ')
        val_str = lines[i][idx_eq+2:-1]  # remove trailing ;
        try:
            parsed = json.loads(val_str)
            assert 'hub_map_text' in parsed, "hub_map_text not found in parsed LORE_FROZEN"
            assert len(parsed['hub_map_text']) == 22, f"Expected 22 keys, got {len(parsed['hub_map_text'])}"
            print(f"LORE_FROZEN JSON valid, hub_map_text has {len(parsed['hub_map_text'])} keys")
        except json.JSONDecodeError as e:
            print(f"WARNING: LORE_FROZEN JSON parse error: {e}")
            sys.exit(1)
        break

# Write back
content_new = '\n'.join(lines)
with open(appjs_path, 'w', encoding='utf-8') as f:
    f.write(content_new)

print(f"Done. Original lines: {orig_count}, New lines: {len(lines)}")
