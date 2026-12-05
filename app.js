"use strict";
// ============================================================================
// Bellmire HD - the viewer hub (W1b). Read-only, no backend, no framework.
//
// SECURITY (docs/HUB_SECURITY.md): every string from the snapshot is viewer-
// controlled and hostile until proven otherwise. It reaches the DOM ONLY through
// createElement + textContent, via the el() helper below. The only innerHTML in
// this file is two page-owned sites (the status line, renderNothing); no snapshot
// string reaches either one - the status line also interpolates the age text and
// the fetch error, each through esc(). There is no insertAdjacentHTML,
// document.write, eval or new Function anywhere in this file, and no snapshot
// field is ever used as a URL, src or href. The strict CSP is the
// second wall. The <colour> canary in !dye must render its angle brackets.
//
// The look is argued for in web/NOTES.md (not served).
// ============================================================================

const URL_SNAPSHOT = "https://paaukwaffaamazgrndbv.supabase.co/rest/v1/snapshot?select=payload,updated_at";
const KEY = "sb_publishable_q2Kn3weLLeYYXGAiow_4vw_3serNQlc";
// The auth endpoints (settings, token, authorize) need the legacy anon JWT, not the publishable key.
// The REST endpoints (snapshot, suggestions, hub_actions) accept either. Both are public/non-secret.
const AUTH_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InBhYXVrd2FmZmFhbWF6Z3JuZGJ2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTQ0NTEyMjksImV4cCI6MjExMDAyNzIyOX0.LVJczQ48ucqawKmb0y-PjBvZyop9tO9R_9s2RcxZXpI";
const REFRESH_MS = 60000;      // the game publishes every 60 s
const STALE_MIN = 5;           // past this, the town has gone quiet (the game is likely off)
const TIMEOUT_MS = 12000;      // a fetch that hangs is a failed fetch
const HERO_PAGE = 60;          // heroes drawn at once (a busy night has 200+)

const params = new URLSearchParams(location.search);
const TEST = params.get("state");   // empty | fail | stale (local checks)
const MOCK = params.get("mock");    // chronicle | crowd | roll | bands | fallen (local checks)
const OVERLAY = params.has("overlay");  // ?overlay=1 : the thin on-stream (OBS) column
// overlay mode: a narrow, dark, glanceable column over the stream. Same data, same
// security - a body class the stylesheet reshapes; no separate code path for snapshot data.
if (OVERLAY) document.documentElement.classList.add("overlay");

const $ = (id) => document.getElementById(id);
let last = null;               // {payload, updated_at} of the last good read
let lastError = "";
let heroFilter = "";
let heroShown = HERO_PAGE;

// ---------------------------------------------------------------- safe helpers
// el(): text goes in as text, always. This is the only path snapshot data takes
// to the DOM in the whole file.
function el(tag, cls, text) {
  const n = document.createElement(tag);
  if (cls) n.className = cls;
  if (text != null) n.textContent = String(text);
  return n;
}
function frag(parent, ...kids) { for (const k of kids) if (k) parent.append(k); return parent; }

// icon(): an <svg><use> pointing at one of the page's own <symbol> glyphs. The id
// is ALWAYS a fixed, whitelisted string from this file - a snapshot value only
// ever chooses WHICH known icon, it is never written into the DOM. No <img>, no
// external request. (docs/HUB_SECURITY.md: nothing from the snapshot becomes markup.)
const SVGNS = "http://www.w3.org/2000/svg";
const XLINK = "http://www.w3.org/1999/xlink";
const ICON_SET = new Set([
  "blade", "ranged", "arcane", "blunt", "shield", "potion", "flask", "coin",
  "fight", "death", "raid", "town", "lore", "loot", "delve", "other",
  "flame",   // H10: a burning delver's status glyph. "death" already serves the fallen.
  "hut", "well", "stall", "chapel", "anvil", "tower", "ford", "wall",   // H18: the town's buildings
  "stables", "guild", "bathhouse",                                       // H55: special buildings
  "paw",                                                                   // H98: pet icon fallback
]);
function icon(id, cls) {
  const key = ICON_SET.has(id) ? id : "other";      // whitelist: unknown -> a safe default
  const svg = document.createElementNS(SVGNS, "svg");
  svg.setAttribute("class", "ic" + (cls ? " " + cls : ""));
  svg.setAttribute("viewBox", "0 0 24 24");
  svg.setAttribute("aria-hidden", "true");
  svg.setAttribute("focusable", "false");
  const use = document.createElementNS(SVGNS, "use");
  use.setAttribute("href", "#ic-" + key);           // fixed literal; never snapshot data
  use.setAttributeNS(XLINK, "xlink:href", "#ic-" + key);
  svg.append(use);
  return svg;
}
// a weapon's name chooses a category icon by keyword; anything unknown is a blade
function weaponIcon(name) {
  const w = String(name || "").toLowerCase();
  if (/bow|crossbow|sling|arbalest/.test(w)) return "ranged";
  if (/staff|wand|rod|scepter|sceptre|focus|tome|grimoire/.test(w)) return "arcane";
  if (/mace|hammer|club|maul|flail|axe|warhammer|quarterstaff|wrap|fist|bare hands|knuckle/.test(w)) return "blunt";
  return "blade";   // sword, dagger, spear, blade, greatsword, rapier, ...
}
// a class crest: the calling's signature icon. Unknown callings fall back to a blade.
function classIcon(cls) {
  const c = String(cls || "").toLowerCase();
  if (/mage|sage|necromancer|warlock|druid|sorcer|wizard|cleric|priest/.test(c)) return "arcane";
  if (/ranger|hunter|archer|scout/.test(c)) return "ranged";
  if (/barbarian|monk|brawler|fighter/.test(c)) return "blunt";
  if (/knight|paladin|warden|guard|defender/.test(c)) return "shield";
  return "blade";   // rogue, duelist, bard, and the rest carry a blade
}

// H150: armour art — src from page-owned ARMOUR_ICONS, safe for img.src (security invariant #2)
// Keys: snapshot armour name normalised (lowercase, non-alnum → _). Values: page-constant paths.
var ARMOUR_ICONS = { emberleather_coat: "web/icons/armour/a_emberleather.png", guild_vestments: "web/icons/armour/a_guild_vestments.png", militia_hauberk: "web/icons/armour/a_militia_hauberk.png", padded_gambeson: "web/icons/armour/a_padded_gambeson.png", plate_of_the_wall: "web/icons/armour/a_plate_of_the_wall.png", reed_cloth_robe: "web/icons/armour/a_reed_robe.png", rune_hemmed_vestment: "web/icons/armour/a_runed_vestment.png", tanner_s_jerkin: "web/icons/armour/a_tanners_jerkin.png", wardplate_of_the_ash_gate: "web/icons/armour/a_warded_plate_a.png", wyrmhide_coat: "web/icons/armour/a_wyrmhide_coat.png" };
function armourIcon(name) { var k = String(name || "").toLowerCase().replace(/[^a-z0-9]+/g, "_").replace(/^_|_$/g, ""); var src = ARMOUR_ICONS[k]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "armour-icon"; img.width = 20; img.height = 20; img.loading = "lazy"; return img; }
// H151: weapon art — src from page-owned WEAPON_ICONS, safe for img.src (security invariant #2)
// Keys: snapshot weapon name normalised (lowercase, non-alnum → _). Values: page-constant paths.
var WEAPON_ICONS = { ashen_staff: "web/icons/weapons/w_arcane_ashen_staff.png", bell_founder_s_mace: "web/icons/weapons/w_arcane_bellfounder_mace.png", dragontooth_mace: "web/icons/weapons/w_arcane_dragontooth_mace.png", dragontooth_staff: "web/icons/weapons/w_arcane_dragontooth_staff.png", emberwand: "web/icons/weapons/w_arcane_emberwand.png", hazel_wand: "web/icons/weapons/w_arcane_hazel_wand.png", lamp_chased_mace: "web/icons/weapons/w_arcane_lamp_chased_mace.png", reed_singer_s_wand: "web/icons/weapons/w_arcane_reed_wand.png", rune_banded_mace: "web/icons/weapons/w_arcane_rune_banded_mace.png", rune_wrapped_staff: "web/icons/weapons/w_arcane_runewrapped_staff.png", shepherd_s_staff: "web/icons/weapons/w_arcane_shepherd_staff.png", vestry_mace: "web/icons/weapons/w_arcane_vestry_mace.png", bearded_greataxe: "web/icons/weapons/w_axe_bearded_greataxe.png", bell_yard_greataxe: "web/icons/weapons/w_axe_bellyard_greataxe.png", dragontooth_axe: "web/icons/weapons/w_axe_dragontooth_axe.png", emberhaft: "web/icons/weapons/w_axe_emberhaft.png", lamp_etched_greataxe: "web/icons/weapons/w_axe_lamp_etched_greataxe.png", millstone_axe: "web/icons/weapons/w_axe_millstone_axe.png", rune_cut_hewer: "web/icons/weapons/w_axe_runed_hewer.png", woodsman_s_hatchet: "web/icons/weapons/w_axe_woodsman.png", woodyard_greataxe: "web/icons/weapons/w_axe_woodyard_greataxe.png", bellsteel_knife: "web/icons/weapons/w_blade_bellsteel_knife.png", chandler_s_wick_knife: "web/icons/weapons/w_blade_chandler_wick_knife.png", emberline_sword: "web/icons/weapons/w_blade_emberline.png", fishwife_s_knife: "web/icons/weapons/w_blade_fishwife_knife.png", guild_stamped_dagger: "web/icons/weapons/w_blade_guild_stamped_dagger.png", guild_marked_longsword: "web/icons/weapons/w_blade_guildmarked.png", heron_folded_blade: "web/icons/weapons/w_blade_heron_fold.png", ironmonger_s_blade: "web/icons/weapons/w_blade_ironmonger.png", lamp_etched_dagger: "web/icons/weapons/w_blade_lamp_etched_dagger.png", lamplit_runeblade: "web/icons/weapons/w_blade_lamplit.png", militia_sabre: "web/icons/weapons/w_blade_militia_sabre.png", ropecutter_s_knife: "web/icons/weapons/w_blade_ropecutter_knife.png", sunderfang: "web/icons/weapons/w_blade_sunderfang.png", wyrmfang_longsword: "web/icons/weapons/w_blade_wyrmfang.png", banded_quarterstaff: "web/icons/weapons/w_open_banded_staff.png", dragontooth_quarterstaff: "web/icons/weapons/w_open_dragontooth_staff_open.png", ferrywatch_knuckles: "web/icons/weapons/w_open_ferry_knuckles.png", rune_stitched_wraps: "web/icons/weapons/w_open_runed_wraps.png", pilgrim_s_quarterstaff: "web/icons/weapons/w_open_walking_quarterstaff.png", dragontooth_arbalest: "web/icons/weapons/w_ranged_dragontooth_arbalest.png", emberbolt_crossbow: "web/icons/weapons/w_ranged_emberbolt.png", guild_arbalest: "web/icons/weapons/w_ranged_guild_arbalest.png", hunter_s_crossbow: "web/icons/weapons/w_ranged_hunters_crossbow.png", reedcutter: "web/icons/weapons/w_ranged_reedcutter.png", runed_arbalest: "web/icons/weapons/w_ranged_runed_arbalest.png", twin_staved_crossbow: "web/icons/weapons/w_ranged_twin_stave.png" };
function weaponArtIcon(name) { var k = String(name || "").toLowerCase().replace(/[^a-z0-9]+/g, "_").replace(/^_|_$/g, ""); var src = WEAPON_ICONS[k]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "weapon-icon"; img.width = 20; img.height = 20; img.loading = "lazy"; return img; }

// esc() is kept for the two legacy innerHTML sites that remain (status line and
// the "nothing yet" messages) - both build from the page's OWN strings, never
// from the snapshot. New code does not use it.
function esc(s) {
  return String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
}
const cap = (s) => String(s ?? "").replace(/\b\w/g, (c) => c.toUpperCase());
const num = (n) => Number.isFinite(+n) ? (+n).toLocaleString("en") : "-";
const n0 = (v) => { const x = +v; return Number.isFinite(x) ? x : 0; };
const modOf = (v) => { const m = Math.floor((+v - 10) / 2); return (m >= 0 ? "+" : "") + m; };
const arr = (a) => Array.isArray(a) ? a : [];
const nameOf = (r) => String(r && r.name != null ? r.name : "");
// the first argument that is a present, finite number (else null). Lets a forward-
// compatible field render only when the publisher actually sends it - never a zero
// stood in for "absent", and never an invented value (web/NOTES.md honesty rule).
const pickNum = (...vals) => { for (const v of vals) if (v != null && v !== "" && Number.isFinite(+v)) return +v; return null; };

function ago(iso) {
  const t = Date.parse(iso);
  if (!Number.isFinite(t)) return null;
  const s = Math.max(0, Math.round((Date.now() - t) / 1000));
  if (s < 45) return { s, text: "just now" };
  const m = Math.round(s / 60);
  if (m < 60) return { s, text: m === 1 ? "a minute ago" : m + " minutes ago" };
  const h = Math.round(m / 60);
  if (h < 36) return { s, text: h === 1 ? "an hour ago" : h + " hours ago" };
  const d = Math.round(h / 24);
  return { s, text: d === 1 ? "a day ago" : d + " days ago" };
}
function when(iso) {
  const t = new Date(iso);
  return isNaN(t) ? "" : t.toLocaleString(undefined, { weekday: "short", hour: "2-digit", minute: "2-digit", day: "numeric", month: "short" });
}
// a hero's sigil: the first two letters of their own name, upper-cased. No image
// (the payload has none, and building an <img> from snapshot data is forbidden).
function initials(name) {
  const letters = String(name || "").replace(/[^A-Za-z0-9]/g, "");
  return (letters.slice(0, 2) || "?").toUpperCase();
}

// ---------------------------------------------------------------- crests (H15)
// A coat of arms for every hero, drawn as inline SVG the PAGE owns. The hero's name
// is hashed and the hash only picks INDICES into the fixed whitelists below (a field
// division, two tinctures, one charge). No snapshot value is ever written into the
// SVG: every path string and colour here is a constant in this file, so a hostile
// name still yields a valid crest and can never become markup, a URL or a style.
// Deterministic: the same name always gives the same arms, on every reload.
const CREST_SHIELD = "M6 6H94V58C94 92 70 110 50 116C30 110 6 92 6 58Z";
const CREST_TINCT = ["#2a1c10", "#f3e6c4", "#1d8f8a", "#c6922f"];   // ink, parchment, teal, gold
const CREST_DIV = [                                                 // paths for the second tincture
  null,                                                             // plain field
  "M50 0H100V120H50Z",                                              // per pale
  "M0 60H100V120H0Z",                                               // per fess
  "M0 0L100 120H0Z",                                                // per bend
  "M50 0H100V60H50Z M0 60H50V120H0Z",                               // quarterly
  "M0 78L50 42L100 78V120H0Z",                                      // chevron
  "M0 86H100V120H0Z",                                               // base
];
const CREST_CHARGE = (() => {
  let star = "";
  for (let i = 0; i < 10; i++) {
    const r = i % 2 ? 9 : 22, a = -Math.PI / 2 + i * Math.PI / 5;
    star += (i ? "L" : "M") + (50 + r * Math.cos(a)).toFixed(1) + " " + (56 + r * Math.sin(a)).toFixed(1);
  }
  return [
    star + "Z",                                                                    // mullet
    "M43 34H57V49H72V63H57V80H43V63H28V49H43Z",                                    // cross
    "M60 34A24 24 0 1 0 60 82A18 18 0 1 1 60 34Z",                                 // crescent
    "M50 33L69 58L50 83L31 58Z",                                                   // lozenge
    "M47 32H53V68H47Z M37 68H63V74H37Z M47 74H53V86H47Z",                          // sword
    "M33 84V50H38V43H43V50H47V43H53V50H57V43H62V50H67V84Z",                        // tower
    "M30 58a20 20 0 1 0 40 0a20 20 0 1 0 -40 0Z M40 58a10 10 0 1 0 20 0a10 10 0 1 0 -20 0Z",  // annulet
    "M40 44a10 10 0 1 0 20 0a10 10 0 1 0 -20 0Z M30 66a10 10 0 1 0 20 0a10 10 0 1 0 -20 0Z M50 66a10 10 0 1 0 20 0a10 10 0 1 0 -20 0Z", // trefoil
  ];
})();
const crestMemo = new Map();
function crestRecipe(name) {
  const key = String(name == null ? "" : name).toLowerCase();
  let r = crestMemo.get(key);
  if (r) return r;
  let a = 2166136261;                                  // FNV-1a over the name, then a seeded mixer
  for (let i = 0; i < key.length; i++) { a ^= key.charCodeAt(i); a = Math.imul(a, 16777619) >>> 0; }
  const next = () => {
    a = (a + 0x6D2B79F5) >>> 0;
    let t = Math.imul(a ^ (a >>> 15), a | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return (t ^ (t >>> 14)) >>> 0;
  };
  const div = next() % CREST_DIV.length;
  const ta = next() % CREST_TINCT.length;
  const tb = (ta + 1 + (next() % (CREST_TINCT.length - 1))) % CREST_TINCT.length;
  const spare = [];
  for (let i = 0; i < CREST_TINCT.length; i++) if (i !== ta && (div === 0 || i !== tb)) spare.push(i);
  const tc = spare[next() % spare.length];
  const ch = next() % CREST_CHARGE.length;
  r = { div, ta, tb, tc, ch };
  if (crestMemo.size > 600) crestMemo.clear();
  crestMemo.set(key, r);
  return r;
}
function crestDefs() {                                  // the shared shield clip, added once
  if (document.getElementById("coa-clip")) return;
  const svg = document.createElementNS(SVGNS, "svg");
  svg.setAttribute("class", "coa-defs"); svg.setAttribute("width", "0"); svg.setAttribute("height", "0");
  svg.setAttribute("aria-hidden", "true"); svg.setAttribute("focusable", "false");
  const clip = document.createElementNS(SVGNS, "clipPath");
  clip.setAttribute("id", "coa-clip");
  const p = document.createElementNS(SVGNS, "path");
  p.setAttribute("d", CREST_SHIELD);
  clip.append(p); svg.append(clip); document.body.append(svg);
}
function crestPath(d, fill, stroke) {
  const p = document.createElementNS(SVGNS, "path");
  p.setAttribute("d", d); p.setAttribute("fill", fill);
  if (stroke) { p.setAttribute("stroke", stroke); p.setAttribute("stroke-width", "2.5"); p.setAttribute("stroke-linejoin", "round"); }
  return p;
}
// coat(name, size): size is a page class suffix ("sm" | "md" | "lg"), never snapshot data.
function coat(name, size) {
  crestDefs();
  const r = crestRecipe(name);
  const svg = document.createElementNS(SVGNS, "svg");
  svg.setAttribute("class", "coa coa-" + (size === "sm" || size === "lg" ? size : "md"));
  svg.setAttribute("viewBox", "0 0 100 120");
  svg.setAttribute("aria-hidden", "true");
  svg.setAttribute("focusable", "false");
  const g = document.createElementNS(SVGNS, "g");
  g.setAttribute("clip-path", "url(#coa-clip)");
  g.append(crestPath("M0 0H100V120H0Z", CREST_TINCT[r.ta]));
  if (CREST_DIV[r.div]) g.append(crestPath(CREST_DIV[r.div], CREST_TINCT[r.tb]));
  g.append(crestPath(CREST_CHARGE[r.ch], CREST_TINCT[r.tc], CREST_TINCT[0]));
  svg.append(g, crestPath(CREST_SHIELD, "none", CREST_TINCT[3]));
  return svg;
}

// ---------------------------------------------------------------- status line
function showStatus() {
  const st = $("status");
  st.className = "status";
  let html;
  if (last) {
    const a = ago(last.updated_at);
    const age = a ? a.text : "at an unknown time";
    const stale = TEST === "stale" || !a || a.s > STALE_MIN * 60;
    if (stale) {
      st.classList.add("stale");
      html = `<span><b>Last word from the town ${esc(age)}</b> (${esc(when(last.updated_at))}). The game is probably not running right now, so this may be out of date.</span>`;
    } else {
      st.classList.add("live");
      html = `<span><b>Updated ${esc(age)}</b> &middot; live while the stream's game runs</span>`;
    }
    if (lastError) {
      st.classList.add("bad");
      html = `<span><b>Couldn't reach the town just now</b> (${esc(lastError)}). Showing what it said ${esc(age)}.</span><button type="button" id="retry">Try again</button>`;
    }
  } else if (lastError) {
    st.classList.add("bad");
    html = `<span><b>Couldn't reach the town's records</b> (${esc(lastError)}). The page will try again in a minute.</span><button type="button" id="retry">Try again</button>`;
  } else {
    st.classList.add("stale");
    html = `<span><b>Bellmire has not reported in yet.</b> The page will check again every minute.</span>`;
  }
  st.innerHTML = html;    // page-owned strings only; never snapshot data
  const r = $("retry");
  if (r) r.onclick = () => { r.disabled = true; r.textContent = "Asking…"; load(); };
  try { paintWelcome(); } catch (e) { /* the welcome must never break the status line */ }
}

// ---------------------------------------------------------------- the fetch
async function load() {
  try {
    if (TEST === "fail") throw new Error("test: no answer");
    const ctl = new AbortController();
    const timer = setTimeout(() => ctl.abort(), TIMEOUT_MS);
    let res;
    try {
      res = await fetch(URL_SNAPSHOT, { headers: { apikey: KEY, Authorization: "Bearer " + KEY }, cache: "no-store", signal: ctl.signal });
    } finally { clearTimeout(timer); }
    if (!res.ok) throw new Error("the records answered " + res.status);
    let rows = await res.json();
    if (TEST === "empty") rows = [];
    const row = arr(rows)[0];
    lastError = "";
    const payload = row && row.payload && typeof row.payload === "object" ? row.payload : null;
    if (payload) {
      last = row;
      render(MOCK ? withMock(payload) : payload);
    } else if (MOCK) {
      // local check only: the town has not reported, but a ?mock= was asked for.
      // Render the mock over an empty town so the checks run without live data.
      render(withMock({}));
    } else {
      last = null;
      renderNothing();
    }
  } catch (e) {
    lastError = e && e.name === "AbortError" ? "no answer in " + TIMEOUT_MS / 1000 + " s" :
      (e && e.message && !/fetch|network/i.test(e.message) ? e.message : "you may be offline, or the records are down");
    if (!last) renderNothing(true);
  }
  showStatus();
}

const SECTIONS = ["watch", "boards", "state", "map", "dice", "heroes", "bands", "chronicle", "lore", "bestiary", "shops", "season", "roll", "fallen"];

function renderNothing(failed) {
  const box = $("nothing");
  box.classList.remove("hide");
  box.innerHTML = failed       // page-owned strings only
    ? `<h2>The town's records are out of reach</h2><p>Nothing could be read just now. Check your connection; the page tries again every minute on its own.</p>`
    : `<h2>Bellmire has not reported in yet</h2><p>The town sends its news here while the stream's game is running. Once it does, the boards, every hero's sheet, the Guild Roll and the Fallen appear on this page.</p>`;
  for (const id of SECTIONS) if (id !== "dice" && id !== "lore") $(id).classList.add("hide");   // the die + lore always work
  $("town").replaceChildren();
  $("nHeroes").textContent = "";
  $("nFallen").textContent = "";
  { const nb = $("nBands"); if (nb) nb.textContent = ""; }
  { const nb = $("nBets"); if (nb) nb.textContent = ""; }
  { const nb = $("nBounty"); if (nb) nb.textContent = ""; }
  { const nb = $("nEvents"); if (nb) nb.textContent = ""; }
  { const nb = $("nChron"); if (nb) nb.textContent = ""; }
  { const nb = $("nShops"); if (nb) nb.textContent = ""; }
  { const nb = $("nNotices"); if (nb) nb.textContent = ""; }
  { const nb = $("nJobs"); if (nb) nb.textContent = ""; }
  { const nb = $("nDeeds"); if (nb) nb.textContent = ""; }
  { const nb = $("nCmds"); if (nb) nb.textContent = ""; }
  { const nb = $("nRally"); if (nb) nb.textContent = ""; }
  try { renderRail({}); } catch (e) {}
  renderCommands(null);
  renderRolls(null);
  renderLore();
}

// ---------------------------------------------------------------- the page
// Payload version gate. v1 is today's shape; v2 adds p.parties (the H10/D46 "bands
// below" contract); v3 adds the per-hero Satchel sell fields (the H11 contract). All
// are accepted so the hub keeps working the moment the publisher bumps the version;
// every new field is read DEFENSIVELY either way (absent -> honest empty state), so
// pre-accepting a version shows nothing until that field actually arrives. Anything
// OUTSIDE this set is an honest "this page needs an update", never a guess. ACTION for
// the desktop: publish the Satchel sell fields as v = "3" (or extend this set BEFORE
// shipping a different number). See docs/HUB_SECURITY.md (H11).
const KNOWN_V = new Set(["1", "2", "3", "4", "5", "6"]);   // v4 (H23): initiative, speed, gear by slot, status, per-hero last_seen + events
function render(p) {
  if (p && p.v != null && !KNOWN_V.has(String(p.v))) {
    showProblem("Bellmire is speaking a newer dialect than this page understands (format " +
                String(p.v).slice(0, 8) + "). The page needs an update.");
    return;
  }
  $("nothing").classList.add("hide");
  for (const id of SECTIONS) $(id).classList.remove("hide");
  welcomeP = p;
  const t = p.town || {};
  $("townName").textContent = t.name ? String(t.name) : "the Guild Hall";
  renderTown(t);
  renderBoards(arr(p.heroes), arr(p.fallen));
  try { renderLadder(p); } catch (e) { /* the ladder must never break the rest of the page */ }
  renderHeroes(arr(p.heroes));
  try { renderRail(p); } catch (e) { /* the rail must never break the rest of the page */ }
  renderBands(p.parties != null ? p.parties : p.bands);
  renderChronicle(p.chronicle, { auto: true });
  try { renderState(t, p); } catch (e) { /* the new tab must never break the rest of the page */ }
  try { renderMap(t); } catch (e) { /* the Map tab must never break the rest of the page */ }
  renderRoll(arr(p.guild_roll));
  renderFallen(arr(p.fallen));
  try { renderBags(p.bags); } catch (e) { /* the bag map must never break the rest of the page */ }
  renderCommands(p.commands);
  renderRolls(p.rolls);
  renderLore();
  try { renderBestiary(p); } catch (e) { /* the Bestiary must never break the rest of the page */ }
  try { renderShops(p); } catch (e) { /* the Shops tab must never break the rest of the page */ }
  try { renderSatchel(p); } catch (e) { /* the Satchel tab must never break the rest of the page */ }
  try { renderSeason(p); } catch (e) { /* the Season tab must never break the rest of the page */ }
  try { paintWelcome(); } catch (e) { /* the welcome must never break the rest of the page */ }
  try { applyHeroLink(p); } catch (e) { /* a bad link must never break the page */ }
}

// The town-status strip (H4): the day, the population, the treasury and - the day
// the publisher sends one - the raids turned back, plus a real growth-to-next-level
// bar. Every value is a published number rendered as textContent through el(); the
// bar fill is a CSSOM number, never snapshot text. Nothing is invented: a field that
// the town block does not carry simply does not appear.
function renderTown(t) {
  const box = $("town");
  box.replaceChildren();
  const pill = (k, v) => { const li = el("li"); li.append(el("span", "tk", k), el("span", "tv", v)); box.append(li); };
  if (t.level != null) pill(TOWN_TEXT.level || "Town level", t.level);
  if (t.souls != null) pill(TOWN_TEXT.souls || "Souls", num(t.souls));
  if (t.day != null) pill(TOWN_TEXT.day || "Day", t.day);
  // H49: day_phase and weather pills (snapshot D19b, cleanName + el())
  if (typeof t.day_phase === "string" && t.day_phase) { const dp = cleanName(t.day_phase).trim(); if (dp) pill(TOWN_TEXT.phase || "Phase", dp.charAt(0).toUpperCase() + dp.slice(1)); }
  if (typeof t.weather === "string" && t.weather) { const ww = cleanName(t.weather).trim(); if (ww) pill(TOWN_TEXT.weather || "Weather", ww.charAt(0).toUpperCase() + ww.slice(1)); }
  if (t.treasury != null) pill(TOWN_TEXT.treasury || "Treasury", num(t.treasury) + " g");
  if (t.renown) pill(TOWN_TEXT.renown || "Renown", num(t.renown));
  // Raids: forward-compatible. The town block in scripts/snapshot_pub.gd carries no
  // raids count today, so this shows ONLY if the publisher adds one - never a made-up
  // number. A clearly-named "turned back / repelled / held / won" field reads as a
  // defence tally; a bare "raids" reads as an occurrence count. (web/NOTES.md contract.)
  const repelled = pickNum(t.raids_turned, t.raids_repelled, t.raids_held, t.raids_won);
  if (repelled != null) pill(TOWN_TEXT.raids_turned || "Raids turned back", num(repelled));
  else { const raids = pickNum(t.raids); if (raids != null) pill(TOWN_TEXT.raids || "Raids", num(raids)); }
  // Growth to the next town level: both score and next_level_at are published, so this
  // is a true progress bar, not an invented denominator. Shown only when a real target
  // exists; otherwise the strip is just the facts above.
  const g = growthBar(t);
  if (g) box.append(g);
}

// a growth-to-next-level bar for the town strip, on the dark ground. Honest: it draws
// only when the publisher gives a positive next_level_at, and the fill is score/target
// as a CSSOM number (never snapshot text), the same safe pattern as the hero HP/XP bars.
function growthBar(t) {
  if (t.score == null || !(+t.next_level_at > 0)) return null;
  const score = n0(t.score), next = n0(t.next_level_at);
  const ratio = Math.max(0.02, Math.min(1, score / next));
  const li = el("li", "grow");
  li.setAttribute("role", "img");
  const toLevel = t.level != null ? "to town level " + (n0(t.level) + 1) : "to the next town level";
  li.setAttribute("aria-label", TOWN_TEXT.aria_growth ? TOWN_TEXT.aria_growth.replace("{n}", String(score)).replace("{at}", String(next)).replace("{next}", t.level != null ? String(n0(t.level) + 1) : "?") : "Growth " + score + " of " + next + " " + toLevel);
  const track = el("div", "growtrack");
  const fill = el("span", "growfill");
  fill.style.setProperty("--grow", ratio);   // CSSOM number only
  track.append(fill);
  li.append(el("span", "tk", TOWN_TEXT.growth_label ? TOWN_TEXT.growth_label.replace("{next}", t.level != null ? String(n0(t.level) + 1) : "?") : "Growth"), track, el("span", "tv growv", num(score) + " / " + num(next)));
  return li;
}

// ============================================================ THE STATE OF BELLMIRE (H18)
// The place, not just its people: a ladder of the town's growth, the live numbers as
// tiles, a roster of what stands, and a timeline of what has befallen it. Every string
// - a town name, a building name, a remembered chronicle line - reaches the DOM only
// through el() (createElement + textContent). Icons come from ICON_SET; a snapshot
// value only ever chooses WHICH known icon. The only snapshot number that styles
// anything is the growth fraction, set through the CSSOM as a number. No fetch, no URL.
// The ladder and the canon roster read the frozen lore (H12) as-is: no parallel words.
const CANON_BUILDINGS = [               // page-owned: [label, match key, icon, town level it arrives at, lore tier index]
  ["The Huts", "hut", "hut", 1, 0], ["The Well", "well", "well", 2, 1], ["The Guild Post", "guild", "town", 3, 2],
  ["Market Square", "market", "stall", 5, 4], ["The Chapel", "chapel", "chapel", 6, 5], ["Craft Row", "craft", "anvil", 7, 6],
  ["The Garrison", "garrison", "tower", 8, 7], ["The Ford", "ford", "ford", 9, 8], ["The First Wall", "wall", "wall", 10, 9],
  ["Corner Towers", "tower", "tower", 11, 10],
];
const BUILDING_ICON_KEYS = [["well", "well"], ["hut", "hut"], ["home", "hut"], ["house", "hut"], ["market", "stall"], ["stall", "stall"],
  ["chapel", "chapel"], ["temple", "chapel"], ["forge", "anvil"], ["smith", "anvil"], ["craft", "anvil"], ["garrison", "tower"],
  ["barrack", "tower"], ["tower", "tower"], ["wall", "wall"], ["gate", "wall"], ["ford", "ford"], ["bridge", "ford"], ["guild", "guild"],
  ["stable", "stables"], ["bath", "bathhouse"],                                                                                       // H55: special buildings
  ["crane", "ford"], ["wharf", "ford"], ["landing", "ford"], ["chandl", "stall"], ["boathouse", "hut"], ["lean-to", "hut"],    // H44: harbour_works
  ["stock", "wall"], ["pillory", "wall"], ["wash", "well"], ["trough", "well"], ["cistern", "well"],                            // H44: commons_works
  ["notice", "town"], ["board", "town"], ["nail", "town"], ["puddle", "well"], ["pool", "well"], ["stones", "well"]];            // H44: commons_works
function buildingIcon(name) {           // keyword -> a whitelisted id; never a snapshot value used as one
  const n = String(name || "").toLowerCase();
  for (const [k, id] of BUILDING_ICON_KEYS) if (n.indexOf(k) >= 0) return id;
  return "town";
}
const TOWN_SCALE = /disaster|\bfire\b|burn|drought|famine|sickness|plague|hurricane|tornado|earthquake|meteor|scarstorm|flood|blight|volcano|cold ?snap|festival|\bfair\b|harvest|siege|bandit|camp|grows into|falls back|stands as|raid/i;
function townStamp(ts) {
  const d0 = new Date(); d0.setHours(0, 0, 0, 0);
  const d = new Date(ts), dd = new Date(ts); dd.setHours(0, 0, 0, 0);
  const n = Math.round((d0 - dd) / 86400000);
  let tm = ""; try { tm = d.toLocaleTimeString("en", { hour: "2-digit", minute: "2-digit" }); } catch (e) { tm = ""; }
  return (n <= 0 ? "Today" : n === 1 ? "Yesterday" : n + " days gone") + (tm ? " \u00b7 " + tm : "");
}
function stTile(k, v) {
  const d = el("div", "st-tile");
  d.append(el("span", "st-k", k), el("span", "st-v", v));
  return d;
}
function renderState(t, p) {
  t = t && typeof t === "object" ? t : {};
  const lore = LORE_FROZEN && LORE_FROZEN.growth_tiers;
  const tiers = arr(lore && lore.tiers).filter((x) => x && typeof x === "object" && x.name);
  const N = tiers.length;
  const lvl = t.level != null && t.level !== "" && Number.isFinite(+t.level) && N ? Math.max(1, Math.min(N, Math.floor(+t.level))) : 0;
  // ---- H18.1 the ladder
  const ladder = $("stLadder"), cap = $("stLadderCap");
  ladder.replaceChildren();
  if (!N) { ladder.append(el("li", "empty", "The town has not yet named its stages.")); cap.textContent = ""; }
  else {
    tiers.forEach((tr, i) => {
      const st = !lvl ? "ahead" : i + 1 < lvl ? "done" : i + 1 === lvl ? "now" : "ahead";
      const li = el("li", "rung " + st);
      if (st === "now") li.setAttribute("aria-current", "step");
      const body = el("div", "rg-body");
      body.append(el("span", "rg-name", String(tr.name)));
      if (st === "now" && tr.see) body.append(el("span", "rg-see", String(tr.see)));
      li.append(el("span", "rg-dot", String(i + 1)), body,
        el("span", "st-sr", st === "done" ? " (reached)" : st === "now" ? " (the town is here)" : " (still ahead)"));
      ladder.append(li);
    });
    const left = N - lvl;
    cap.textContent = !lvl ? "Bellmire has not yet said how far it has come."
      : left > 0 ? String(tiers[lvl - 1].name) + " - " + left + (left === 1 ? " stage" : " stages") + " still to climb."
      : "Bellmire has climbed every rung.";
    // H45: town standing caption from growth_tiers.card
    const cardEl = $("stCard");
    if (cardEl) {
      const cards = arr(lore && lore.card);
      cardEl.textContent = lvl && cards[lvl - 1] ? String(cards[lvl - 1]) : "";
      cardEl.hidden = !cardEl.textContent;
    }
  }
  // H46/H48: hour cry — tier- and time-sensitive crier line.
  // H48: prefer snapshot data over LORE_FROZEN. Three shapes accepted from the game:
  //   t.hour_cry  — single pre-resolved string (game picked tier + time)
  //   t.hour_cries — full { "1": { "dawn": [...], ... }, ... } structure
  //   (absent)    — fall back to LORE_FROZEN.hour_cries
  // Game's time slot (t.time_slot) overrides browser local hour when present.
  // All snapshot strings go through cleanName + el() (never innerHTML).
  const cryEl = $("stCry");
  if (cryEl) {
    let cry = "";
    if (typeof t.hour_cry === "string" && t.hour_cry) {
      // Game sent a single resolved line — use it directly
      cry = cleanName(t.hour_cry).trim().slice(0, 140);
    } else {
      // Full structure: snapshot > LORE_FROZEN
      const hcData = (t.hour_cries && typeof t.hour_cries === "object") ? t.hour_cries
                   : (LORE_FROZEN && LORE_FROZEN.hour_cries);
      const hcTier = !lvl ? "" : lvl < 5 ? "1" : lvl < 9 ? "2" : "3";
      // Game's time slot wins over browser local hour
      let slot;
      if (typeof t.time_slot === "string" && /^(dawn|noon|dusk|night)$/.test(t.time_slot)) {
        slot = t.time_slot;
      } else {
        const hr = new Date().getHours();
        slot = hr < 6 ? "night" : hr < 12 ? "dawn" : hr < 18 ? "noon" : "dusk";
      }
      const pool = hcData && hcTier && hcData[hcTier] && arr(hcData[hcTier][slot]);
      const doy = Math.floor(Date.now() / 86400000);
      cry = pool.length ? String(pool[doy % pool.length]) : "";
    }
    cryEl.textContent = cry;
    cryEl.hidden = !cry;
  }
  // ---- the live numbers, as tiles
  const tiles = $("stTiles"); tiles.replaceChildren();
  if (lvl) tiles.append(stTile("Town level", lvl + " of " + N));
  if (t.day != null && t.day !== "") tiles.append(stTile("Day", num(t.day)));
  // H49: day phase and weather from the snapshot (D19b era fields, additive).
  // day_phase is the game's time-of-day (dawn/noon/dusk/night); weather is a short label.
  // Both go through cleanName + el() (textContent). Neither is used as a URL, style, class or id.
  if (typeof t.day_phase === "string" && t.day_phase) {
    const dp = cleanName(t.day_phase).trim();
    if (dp) tiles.append(stTile("Time of day", dp.charAt(0).toUpperCase() + dp.slice(1)));
  }
  if (typeof t.weather === "string" && t.weather) {
    const ww = cleanName(t.weather).trim();
    if (ww) tiles.append(stTile("Weather", ww.charAt(0).toUpperCase() + ww.slice(1)));
  }
  if (t.souls != null && t.souls !== "") tiles.append(stTile("Souls", num(t.souls)));
  if (t.treasury != null && t.treasury !== "") tiles.append(stTile("Treasury", num(t.treasury) + " g"));
  const repelled = pickNum(t.raids_turned, t.raids_repelled, t.raids_held, t.raids_won);
  if (repelled != null) tiles.append(stTile("Raids turned back", num(repelled)));
  else { const raids = pickNum(t.raids); if (raids != null) tiles.append(stTile("Raids", num(raids))); }
  if (t.renown) tiles.append(stTile("Renown", num(t.renown)));
  if (!tiles.childElementCount) tiles.append(el("p", "empty", "The town has not sent its numbers yet."));
  const grow = $("stGrow"); grow.replaceChildren();
  if (t.score != null && +t.next_level_at > 0) {
    const score = n0(t.score), next = n0(t.next_level_at);
    const wrap = el("div", "st-grow");
    wrap.setAttribute("role", "img");
    wrap.setAttribute("aria-label", "Growth " + score + " of " + next + " toward the next stage");
    const track = el("div", "st-track"), fill = el("span", "st-fill");
    fill.style.setProperty("--grow", Math.max(0.02, Math.min(1, score / next)));   // CSSOM number only
    track.append(fill);
    wrap.append(el("span", "st-k", "Growth to the next stage"), track, el("span", "st-gv", num(score) + " / " + num(next)));
    grow.append(wrap);
  }
  // ---- H18.2 what stands
  const roster = $("stRoster"), rtag = $("stRosterTag"); roster.replaceChildren();
  const live = [];
  for (const b of arr(t.buildings != null ? t.buildings : p && p.buildings)) {
    const o = typeof b === "string" ? { name: b } : b && typeof b === "object" ? b : null;
    const name = o ? cleanName(o.name).trim().slice(0, 60) : "";
    if (!name) continue;
    const does = ctrlStrip(o.does != null ? o.does : o.desc != null ? o.desc : o.what != null ? o.what : "").slice(0, 140);
    live.push({ name, built: o.built !== false, does });
  }
  const bld = (name, ic, built, line, tag) => {
    const li = el("li", "bld " + (built ? "built" : "unbuilt"));
    li.append(icon(ic, "bld-ic"));
    const b = el("div", "bld-body");
    b.append(el("span", "bld-name", name));
    if (line) b.append(el("span", "bld-line", line));
    b.append(el("span", "bld-tag", tag));
    li.append(b);
    return li;
  };
  if (live.length) {
    rtag.textContent = "as the town reports it";
    const have = live.map((b) => b.name.toLowerCase());
    for (const b of live) roster.append(bld(b.name, buildingIcon(b.name), b.built, b.does, b.built ? "standing" : "not yet raised"));
    for (const c of CANON_BUILDINGS) {
      if (have.some((n) => n.indexOf(c[1]) >= 0)) continue;
      const tr = tiers[c[4]];
      roster.append(bld(c[0], c[2], false, tr && tr.see ? String(tr.see) : "", "not yet raised"));
    }
  } else {
    rtag.textContent = "canon, not live - read from the town's level";
    for (const c of CANON_BUILDINGS) {
      const tr = tiers[c[4]], built = lvl >= c[3] && lvl > 0;
      roster.append(bld(c[0], c[2], built, tr && tr.see ? String(tr.see) : "", built ? "standing" : "not yet raised"));
    }
  }
  // ---- H41/H44 how far each part has grown: the town's own per-building tier list (t.tiers), published by S204.
  // Each entry is validated to a bounded shape: a cleaned name and an integer tier 0..9. Tier only ever
  // picks HOW MANY known pips are lit (class names), never a style or a URL. Absent = honest note, no guess.
  // H44: when entries carry a `kind` field (e.g. "harbour_works"), rows are grouped by family with a subheader.
  // The kind value only SELECTS a page-owned label from WORKS_LABELS; it never reaches the DOM as text.
  const WORKS_LABELS = { wall_works: "Wall Works", street_works: "Street Works", market_works: "Market Works", craft_works: "Craft Works",
    garrison_works: "Garrison Works", harbour_works: "Harbour Works", commons_works: "Commons Works",
    church_works: "Church Works", tavern_works: "Tavern Works",
    keep_works: "Keep Works", mill_works: "Mill Works", homes_works: "Homes Works",
    sites_works: "Site Works", specials_works: "Special Works" };
  // H47: district life flavour — page-owned display names for district IDs
  const DISTRICT_LABELS = { keep: "The Keep", temple: "The Temple", garrison: "The Garrison",
    mill: "The Mill", craft: "Craft Row", market: "The Market", homes_s: "South Lanes", homes_w: "West Lane" };
  // H50: special buildings — page-owned display names and icon hints
  const SPECIAL_LABELS = { stables: "Stables", guild: "Delvers' Guild", bathhouse: "Bathhouse", mage_tower: "Mage's Tower" };
  const SPECIAL_ICONS = { stables: "stables", guild: "guild", bathhouse: "bathhouse", mage_tower: "tower" };
  const tl2 = $("stTiers"), tg2 = $("stTiersTag"); tl2.replaceChildren();
  const tierRows = [];
  for (const b of arr(t.tiers).slice(0, 60)) {
    const o = b && typeof b === "object" ? b : null;
    const name = o ? cleanName(o.name).trim().slice(0, 60) : "";
    const tr = o ? Math.floor(+o.tier) : NaN;
    if (!name || !Number.isFinite(tr) || tr < 0 || tr > 9) continue;
    const mx = o && Number.isFinite(Math.floor(+o.tier_max)) && +o.tier_max >= tr && +o.tier_max <= 9 ? Math.floor(+o.tier_max) : Math.max(3, tr);
    const kind = o && typeof o.kind === "string" && WORKS_LABELS[o.kind] ? o.kind : "";
    const crier = o && typeof o.crier === "string" ? cleanName(o.crier).trim().slice(0, 140) : "";
    tierRows.push({ name, tr, mx, kind, crier });
  }
  if (!tierRows.length) {
    tg2.textContent = "no tier data in this snapshot";
  } else {
    tg2.textContent = "as the town reports it";
    // H44: render core buildings first (no kind), then each works family grouped with a subheader
    const core = tierRows.filter((r) => !r.kind);
    const families = [];
    const seen = new Set();
    for (const r of tierRows) { if (r.kind && !seen.has(r.kind)) { seen.add(r.kind); families.push(r.kind); } }
    const tierLi = (r) => {
      const li = el("li", "tier-row " + (r.tr > 0 ? "built" : "unbuilt"));
      li.append(icon(buildingIcon(r.name), "bld-ic"));
      const body = el("div", "bld-body");
      body.append(el("span", "bld-name", r.name));
      if (r.crier) body.append(el("span", "tier-crier", r.crier));
      const pips = el("span", "tier-pips");
      pips.setAttribute("role", "img");
      pips.setAttribute("aria-label", r.tr > 0 ? "Tier " + r.tr + " of " + r.mx : "Not yet raised");
      for (let i = 1; i <= r.mx; i++) pips.append(el("span", "pip" + (i <= r.tr ? " on" : "")));
      body.append(pips, el("span", "bld-tag", r.tr > 0 ? (r.tr >= r.mx ? "fully grown" : "tier " + r.tr + " of " + r.mx) : "not yet raised"));
      li.append(body);
      return li;
    };
    for (const r of core) tl2.append(tierLi(r));
    for (const fam of families) {
      const hdr = el("li", "tier-family");
      hdr.setAttribute("role", "presentation");
      hdr.append(el("span", "tier-fam-label", WORKS_LABELS[fam]));
      tl2.append(hdr);
      for (const r of tierRows.filter((r) => r.kind === fam)) tl2.append(tierLi(r));
    }
  }
  // ---- H47/H48: district life flavour — tier-aware ambient lines for each district.
  // H48: prefer snapshot data over LORE_FROZEN. Two shapes accepted from the game:
  //   t.district_whispers — resolved array: [{id:"keep", line:"..."}, ...]
  //   t.district_life     — full { "keep": { "1": [...], ... }, ... } structure
  //   (absent)            — fall back to LORE_FROZEN.district_life
  // All snapshot strings go through cleanName + el() (never innerHTML).
  const dlList = $("stDistricts"); dlList.replaceChildren();
  const dlTag = $("stDistrictsTag");
  const DL_IDS = ["keep", "temple", "garrison", "mill", "craft", "market", "homes_s", "homes_w"];
  if (lvl) {
    let count = 0;
    // Shape 1: game sends pre-resolved array
    const whispers = arr(t.district_whispers).slice(0, 20);
    if (whispers.length) {
      for (const w of whispers) {
        if (!w || typeof w !== "object") continue;
        const did = typeof w.id === "string" ? w.id.slice(0, 40) : "";
        const line = typeof w.line === "string" ? cleanName(w.line).trim().slice(0, 140) : "";
        if (!did || !line) continue;
        const li = el("li", "dl-row");
        li.append(el("span", "dl-name", DISTRICT_LABELS[did] || cleanName(did).trim().slice(0, 40)));
        li.append(el("span", "dl-line", line));
        dlList.append(li);
        count++;
      }
    } else {
      // Shape 2: full structure — snapshot > LORE_FROZEN
      const dlData = (t.district_life && typeof t.district_life === "object") ? t.district_life
                   : (LORE_FROZEN && LORE_FROZEN.district_life);
      if (dlData) {
        const dlTier = lvl < 5 ? "1" : lvl < 9 ? "2" : "3";
        const doy = Math.floor(Date.now() / 86400000);
        for (const did of DL_IDS) {
          const pool = dlData[did] && arr(dlData[did][dlTier]);
          if (!pool.length) continue;
          const line = String(pool[(doy + count) % pool.length]);
          if (!line) continue;
          const li = el("li", "dl-row");
          li.append(el("span", "dl-name", DISTRICT_LABELS[did] || did));
          li.append(el("span", "dl-line", line));
          dlList.append(li);
          count++;
        }
      }
    }
    dlTag.textContent = count ? "whispers from the quarters" : "";
  } else {
    dlTag.textContent = "the town has not yet named its quarters";
  }

  // ---- H50: special buildings tier cards — stables, guild, bathhouse, mage_tower.
  // Data: snapshot t.special_tiers > LORE_FROZEN.special_tiers (C-291).
  // Shape: { stables: { tiers: [{name, crier, plaque, see?}, ...], events: {to_2, to_3} }, ... }
  // All snapshot strings go through cleanName + el() (never innerHTML).
  const spList = $("stSpecials"), spTag = $("stSpecialsTag");
  spList.replaceChildren();
  const SP_IDS = ["stables", "guild", "bathhouse", "mage_tower"];
  if (lvl) {
    const spData = (t.special_tiers && typeof t.special_tiers === "object") ? t.special_tiers
                 : (LORE_FROZEN && LORE_FROZEN.special_tiers);
    if (spData) {
      const spTier = lvl < 5 ? 0 : lvl < 9 ? 1 : 2;  // 0-indexed into tiers[3]
      let spCount = 0;
      for (const sid of SP_IDS) {
        const bld = spData[sid];
        if (!bld || typeof bld !== "object") continue;
        const tiers = Array.isArray(bld.tiers) ? bld.tiers : [];
        const entry = tiers[spTier];
        if (!entry || typeof entry !== "object") continue;
        const name = cleanName(typeof entry.name === "string" ? entry.name : "").trim().slice(0, 60);
        if (!name) continue;
        const crier = cleanName(typeof entry.crier === "string" ? entry.crier : "").trim().slice(0, 140);
        const plaque = cleanName(typeof entry.plaque === "string" ? entry.plaque : "").trim().slice(0, 80);
        // H57: resolve "see" description — inline entry.see (stables) or special_tiers_see[sid][spTier]
        const seeInline = typeof entry.see === "string" ? cleanName(entry.see).trim().slice(0, 200) : "";
        const seeSep = (!seeInline && LORE_FROZEN && LORE_FROZEN.special_tiers_see
          && Array.isArray(LORE_FROZEN.special_tiers_see[sid]))
          ? cleanName(String(LORE_FROZEN.special_tiers_see[sid][spTier] || "")).trim().slice(0, 200) : "";
        const seeText = seeInline || seeSep;
        const li = el("li", "sp-row" + (seeText ? " sp-expandable" : ""));
        li.append(icon(SPECIAL_ICONS[sid] || "building", "bld-ic"));
        const body = el("div", "bld-body");
        body.append(el("span", "bld-name", name));
        if (crier) body.append(el("span", "sp-crier", crier));
        if (plaque) body.append(el("span", "sp-plaque", plaque));
        // H57: "see" description — shown when card is expanded
        if (seeText) {
          const seeEl = el("span", "sp-see", seeText);
          body.append(seeEl);
          li.addEventListener("click", () => { li.classList.toggle("open"); li.setAttribute("aria-expanded", li.classList.contains("open") ? "true" : "false"); });
          li.setAttribute("role", "button");
          li.setAttribute("aria-expanded", "false");
          li.setAttribute("tabindex", "0");
          li.addEventListener("keydown", (e) => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); li.click(); } });
        }
        // Tier pips — same pattern as works tier cards
        const pips = el("span", "tier-pips");
        pips.setAttribute("role", "img");
        pips.setAttribute("aria-label", "Tier " + (spTier + 1) + " of " + tiers.length);
        for (let i = 0; i < tiers.length; i++) pips.append(el("span", "pip" + (i <= spTier ? " on" : "")));
        body.append(pips, el("span", "bld-tag", spTier + 1 >= tiers.length ? "fully grown" : "tier " + (spTier + 1) + " of " + tiers.length));
        li.append(body);
        spList.append(li);
        spCount++;
      }
      spTag.textContent = spCount ? "the town's own halls" : "";
    } else {
      spTag.textContent = "";
    }
  } else {
    spTag.textContent = "the town has not yet raised its halls";
  }

  // ---- H51: weather life — tier- and weather-aware ambient flavour lines (C-292).
  // Data: snapshot t.weather_life > LORE_FROZEN.weather_life.
  // Shape: { onset: { rain: { "1": [...], ... }, ... }, ambient: { clear: { "1": [...], ... }, ... } }
  // Reads t.weather (snapshot weather label: rain/overcast/clear/clearing) for onset + ambient.
  // All snapshot strings go through cleanName + el() (never innerHTML).
  const wlList = $("stWeather"); wlList.replaceChildren();
  const wlTag = $("stWeatherTag");
  if (lvl) {
    const wlData = (t.weather_life && typeof t.weather_life === "object") ? t.weather_life
                 : (LORE_FROZEN && LORE_FROZEN.weather_life);
    if (wlData) {
      const wlTier = lvl < 5 ? "1" : lvl < 9 ? "2" : "3";
      const wNow = typeof t.weather === "string" ? cleanName(t.weather).trim().toLowerCase() : "";
      const doy = Math.floor(Date.now() / 86400000);
      let wlCount = 0;
      // Onset line: what just changed (rain/overcast/clear/clearing)
      if (wNow && wlData.onset && wlData.onset[wNow]) {
        const pool = arr(wlData.onset[wNow][wlTier]);
        if (pool.length) {
          const line = String(pool[doy % pool.length]);
          if (line) {
            const li = el("li", "wl-row wl-onset");
            li.append(el("span", "wl-label", "Onset"));
            li.append(el("span", "wl-line", line));
            wlList.append(li);
            wlCount++;
          }
        }
      }
      // Ambient line: ongoing conditions (rain/overcast/clear — no "clearing" ambient)
      const ambientKey = wNow === "clearing" ? "clear" : wNow;
      if (ambientKey && wlData.ambient && wlData.ambient[ambientKey]) {
        const pool = arr(wlData.ambient[ambientKey][wlTier]);
        if (pool.length) {
          const line = String(pool[(doy + 1) % pool.length]);
          if (line) {
            const li = el("li", "wl-row wl-ambient");
            li.append(el("span", "wl-label", "Ambient"));
            li.append(el("span", "wl-line", line));
            wlList.append(li);
            wlCount++;
          }
        }
      }
      wlTag.textContent = wlCount ? "the sky over Bellmire" : "";
    } else {
      wlTag.textContent = "";
    }
  } else {
    wlTag.textContent = "the sky has not yet spoken";
  }

  // ---- H52: works upgrade events — the moment a works feature steps up a tier.
  // Data: snapshot t.works_upgrades (array) > LORE_FROZEN.works_upgrade_events (C-290 / C-293 / C-294 / C-295).
  // Shape (LORE_FROZEN): { <family>: { <feature>: { to_2: {crier, plaque}, to_3: {crier, plaque} } } }
  // Shape (snapshot array): [{family, feature, to, crier, plaque}, ...]
  // Shows upgrades for features that the tier data (t.tiers) reports at tier >= 2.
  // Falls back to a preview of to_2 entries when no tier data is present.
  // All snapshot strings go through cleanName + el() (never innerHTML).
  const FEATURE_LABELS = {
    gate: "Gate", tower: "Tower", bridge: "Bridge", docks: "Docks", lamps: "Lamps", signposts: "Signposts",
    scales: "Scales", awning: "Awning", loading_yard: "Loading Yard", crier_post: "Crier Post",
    forge: "Forge", tannery: "Tannery", potter: "Potter", ropemaker: "Ropemaker",
    training_yard: "Training Yard", armoury: "Armoury", stockade: "Stockade", stable_yard: "Stable Yard",
    crane: "Crane", chandlery: "Chandlery", wharf: "Wharf", boathouse: "Boathouse",
    stocks: "Stocks", watering_trough: "Watering Trough", notice_board: "Notice Board", wash_house: "Wash House",
    lych_gate: "Lych Gate", almshouse: "Almshouse", lamp_row: "Lamp Row", tithe_barn: "Tithe Barn",
    brew_house: "Brew House", bench_yard: "Bench Yard", skittle_alley: "Skittle Alley", smokehouse: "Smokehouse",
    record_room: "Record Room", treasury: "Treasury", hall_garden: "Hall Garden", court_bench: "Court Bench",
    millrace: "Millrace", grain_loft: "Grain Loft", mill_pond: "Mill Pond", bakehouse: "Bakehouse",
    kitchen_gardens: "Kitchen Gardens", chimneys: "Chimneys", drains: "Drains", shutters: "Shutters",
    log_pond: "Log Pond", lamp_shed: "Lamp Shed", bow_rack: "Bow Rack", dairy: "Dairy",
    paddock: "Paddock", signing_book: "Signing Book", boiler: "Boiler", wards: "Wards"
  };
  const ueList = $("stUpgrades"); ueList.replaceChildren();
  const ueTag = $("stUpgradesTag");
  if (lvl) {
    const ueData = (t.works_upgrades && typeof t.works_upgrades === "object") ? t.works_upgrades
                 : (LORE_FROZEN && LORE_FROZEN.works_upgrade_events);
    let ueCount = 0;
    // Shape 1: pre-resolved array from the game
    if (Array.isArray(ueData)) {
      for (const ev of ueData.slice(0, 40)) {
        if (!ev || typeof ev !== "object") continue;
        const fam = typeof ev.family === "string" && WORKS_LABELS[ev.family] ? ev.family : "";
        const feat = typeof ev.feature === "string" ? ev.feature.slice(0, 40) : "";
        const crier = typeof ev.crier === "string" ? cleanName(ev.crier).trim().slice(0, 140) : "";
        const plaque = typeof ev.plaque === "string" ? cleanName(ev.plaque).trim().slice(0, 80) : "";
        if (!crier && !plaque) continue;
        const li = el("li", "ue-row");
        const body = el("div", "bld-body");
        const label = (fam ? WORKS_LABELS[fam] + " — " : "") + (FEATURE_LABELS[feat] || cleanName(feat).trim().slice(0, 40) || "?");
        body.append(el("span", "ue-name", label));
        if (crier) body.append(el("span", "ue-crier", crier));
        if (plaque) body.append(el("span", "ue-plaque", plaque));
        li.append(body);
        ueList.append(li);
        ueCount++;
      }
    } else if (ueData && typeof ueData === "object") {
      // Shape 2: nested dict — walk families that have tier data in t.tiers
      const upgraded = new Map();
      for (const b of arr(t.tiers).slice(0, 60)) {
        const o = b && typeof b === "object" ? b : null;
        if (!o) continue;
        const kind = typeof o.kind === "string" && WORKS_LABELS[o.kind] ? o.kind : "";
        const id = typeof o.id === "string" ? o.id.slice(0, 40) : "";
        const tr = Math.floor(+o.tier);
        if (kind && id && Number.isFinite(tr) && tr >= 2) upgraded.set(kind + "." + id, { family: kind, feature: id, tier: tr });
      }
      if (upgraded.size) {
        for (const [, info] of upgraded) {
          const famData = ueData[info.family];
          if (!famData || typeof famData !== "object") continue;
          const featData = famData[info.feature];
          if (!featData || typeof featData !== "object") continue;
          const step = info.tier >= 3 && featData.to_3 ? featData.to_3 : featData.to_2;
          if (!step || typeof step !== "object") continue;
          const crier = typeof step.crier === "string" ? cleanName(step.crier).trim().slice(0, 140) : "";
          const plaque = typeof step.plaque === "string" ? cleanName(step.plaque).trim().slice(0, 80) : "";
          if (!crier && !plaque) continue;
          const li = el("li", "ue-row");
          const body = el("div", "bld-body");
          const label = WORKS_LABELS[info.family] + " — " + (FEATURE_LABELS[info.feature] || info.feature);
          body.append(el("span", "ue-name", label));
          if (crier) body.append(el("span", "ue-crier", crier));
          if (plaque) body.append(el("span", "ue-plaque", plaque));
          li.append(body);
          ueList.append(li);
          ueCount++;
        }
      } else {
        // No tier data — preview: show to_2 entries from LORE_FROZEN
        const UE_FAMILIES = ["wall_works", "street_works", "market_works", "craft_works",
          "garrison_works", "harbour_works", "commons_works", "church_works", "tavern_works",
          "keep_works", "mill_works", "homes_works",
          "sites_works", "specials_works"];
        for (const fam of UE_FAMILIES) {
          const famData = ueData[fam];
          if (!famData || typeof famData !== "object") continue;
          for (const feat of Object.keys(famData).slice(0, 10)) {
            const featData = famData[feat];
            if (!featData || typeof featData !== "object") continue;
            const step = featData.to_2;
            if (!step || typeof step !== "object") continue;
            const crier = typeof step.crier === "string" ? cleanName(step.crier).trim().slice(0, 140) : "";
            const plaque = typeof step.plaque === "string" ? cleanName(step.plaque).trim().slice(0, 80) : "";
            if (!crier && !plaque) continue;
            const li = el("li", "ue-row");
            const body = el("div", "bld-body");
            const label = WORKS_LABELS[fam] + " — " + (FEATURE_LABELS[feat] || feat);
            body.append(el("span", "ue-name", label));
            if (crier) body.append(el("span", "ue-crier", crier));
            if (plaque) body.append(el("span", "ue-plaque", plaque));
            li.append(body);
            ueList.append(li);
            ueCount++;
            if (ueCount >= 12) break;
          }
          if (ueCount >= 12) break;
        }
      }
    }
    ueTag.textContent = ueCount ? "what the builders have done" : "";
  } else {
    ueTag.textContent = "the builders have not yet spoken";
  }

  // ---- H59: quest board — daily rotation of posted quests from System 18 (S220).
  // Data: snapshot p.quest_board > LORE_FROZEN.quest_board.
  // Shape: { posted: [{id, title, note, category, rank, reward_band}],
  //          hub_text: {title, subtitle, ...}, categories: {...}, day: int, rank_cap: "F" }
  // All snapshot strings go through cleanName + el() (never innerHTML).
  const qbList = $("stQBoard"), qbTag = $("stQBoardTag");
  qbList.replaceChildren();
  if (lvl) {
    const qbData = (p.quest_board && typeof p.quest_board === "object") ? p.quest_board
                 : (LORE_FROZEN && LORE_FROZEN.quest_board);
    if (qbData && typeof qbData === "object") {
      const posted = Array.isArray(qbData.posted) ? qbData.posted : [];
      const cats = (qbData.categories && typeof qbData.categories === "object") ? qbData.categories : {};
      const ht = (qbData.hub_text && typeof qbData.hub_text === "object") ? qbData.hub_text : {};
      const day = Number.isFinite(+qbData.day) ? Math.floor(+qbData.day) : 0;
      const rankCap = typeof qbData.rank_cap === "string" ? cleanName(qbData.rank_cap).trim().slice(0, 4) : "";
      const sub = typeof ht.subtitle === "string" ? cleanName(ht.subtitle).trim().slice(0, 120) : "";
      qbTag.textContent = sub || "today\u2019s notes";
      // H83: quest category → icon mapping (every id is in ICON_SET; unknown → "other").
      const QUEST_CAT_ICON = { gather: "loot", survive: "shield", deliver: "coin", slay: "blade", town: "town", social: "guild" };
      const REWARD_BAND_LABEL = ["", "modest pay", "fair pay", "good pay", "rich pay", "lavish pay"];
      if (!posted.length) {
        qbList.append(el("li", "empty", "The board is bare. Check back soon."));
      } else {
        for (const q of posted) {
          if (!q || typeof q !== "object") continue;
          const title = typeof q.title === "string" ? cleanName(q.title).trim().slice(0, 80) : "";
          if (!title) continue;
          const note = typeof q.note === "string" ? cleanName(q.note).trim().slice(0, 200) : "";
          const cat = typeof q.category === "string" ? cleanName(q.category).trim().slice(0, 20) : "";
          const rank = typeof q.rank === "string" ? cleanName(q.rank).trim().slice(0, 4) : "";
          const rband = Number.isFinite(+q.reward_band) ? Math.min(5, Math.max(0, Math.floor(+q.reward_band))) : 0;
          const catLabel = cats[cat] || (cat ? cat.charAt(0).toUpperCase() + cat.slice(1) : "");
          const catIcon = QUEST_CAT_ICON[cat] || "other";
          const li = el("li", "qb-card");
          const body = el("div", "bld-body");
          // H83: card header — category icon, title, rank badge
          const head = el("div", "qb-head");
          head.append(icon(catIcon, "qb-icon"));
          head.append(el("span", "qb-title", title));
          if (rank) head.append(el("span", "qb-rank qb-rank-" + rank.toLowerCase(), rank));
          body.append(head);
          // H83: quest description (the note from the quest giver)
          if (note) body.append(el("p", "qb-desc", note));
          // H83: card footer — category, reward band, accept button
          const foot = el("div", "qb-foot");
          if (catLabel) foot.append(el("span", "qb-cat", catLabel));
          if (rband > 0 && REWARD_BAND_LABEL[rband]) {
            const rw = el("span", "qb-reward");
            rw.append(icon("coin", "qb-coin"));
            rw.append(document.createTextNode(" " + REWARD_BAND_LABEL[rband]));
            foot.append(rw);
          }
          // H82: Accept button — files a quest_accept request via the hub action queue.
          // The button appears only when the viewer is signed in and the desk is open.
          // The quest name is a snapshot string: it reaches the action queue through
          // clean() and JSON.stringify (never markup), and the engine still decides.
          if (questQueueAccept) {
            const qid = typeof q.id === "string" ? cleanName(q.id).trim().slice(0, 40) : title;
            const ab = el("button", "chip qb-accept", "Accept");
            ab.type = "button";
            ab.setAttribute("aria-label", "Accept quest: " + title);
            ab.addEventListener("click", (ev) => {
              ev.stopPropagation();
              if (questQueueAccept(qid)) {
                ab.disabled = true; ab.textContent = "Filed";
              }
            });
            foot.append(ab);
          }
          body.append(foot);
          li.append(body);
          qbList.append(li);
        }
      }
      if (day > 0 || rankCap) {
        const info = el("li", "qb-meta");
        const parts = [];
        if (day > 0) parts.push("day " + day);
        if (rankCap) parts.push("notes up to rank " + rankCap);
        info.textContent = parts.join(" \u00b7 ");
        qbList.append(info);
      }
      // H83: rank_note — explanatory text from hub_text
      const rnote = typeof ht.rank_note === "string" ? cleanName(ht.rank_note).trim().slice(0, 200) : "";
      if (rnote) qbList.append(el("li", "qb-meta qb-ranknote", rnote));
    } else {
      qbTag.textContent = "";
    }
  } else {
    qbTag.textContent = "the board is bare";
  }

  // ---- H58: starter quests — town-first quests tied to named works features (C-299).
  // Data: snapshot p.quest_starters > LORE_FROZEN.quest_starters.
  // Shape: { <id>: { name, desc, reward_text, level_req, works } }
  // level_req is the town level the works must have reached before the quest is offered.
  // works is "family.feature" — resolved to labels via WORKS_LABELS + FEATURE_LABELS.
  // All snapshot strings go through cleanName + el() (never innerHTML).
  const qsList = $("stQuests"), qsTag = $("stQuestsTag");
  qsList.replaceChildren();
  if (lvl) {
    const qsData = (p.quest_starters && typeof p.quest_starters === "object") ? p.quest_starters
                 : (LORE_FROZEN && LORE_FROZEN.quest_starters);
    if (qsData && typeof qsData === "object") {
      let qsCount = 0;
      const qsEntries = [];
      for (const qid of Object.keys(qsData)) {
        if (qid.charAt(0) === "_") continue;  // skip _note keys
        const q = qsData[qid];
        if (!q || typeof q !== "object") continue;
        const name = typeof q.name === "string" ? cleanName(q.name).trim().slice(0, 80) : "";
        if (!name) continue;
        const desc = typeof q.desc === "string" ? cleanName(q.desc).trim().slice(0, 200) : "";
        const reward = typeof q.reward_text === "string" ? cleanName(q.reward_text).trim().slice(0, 140) : "";
        const lreq = Number.isFinite(+q.level_req) ? Math.max(1, Math.floor(+q.level_req)) : 0;
        const worksRaw = typeof q.works === "string" ? q.works.slice(0, 60) : "";
        // Resolve works "family.feature" to display labels
        let worksLabel = "";
        if (worksRaw) {
          const dot = worksRaw.indexOf(".");
          const fam = dot > 0 ? worksRaw.slice(0, dot) : "";
          const feat = dot > 0 ? worksRaw.slice(dot + 1) : worksRaw;
          const famLabel = WORKS_LABELS[fam] || "";
          const featLabel = FEATURE_LABELS[feat] || cleanName(feat).trim().slice(0, 40);
          worksLabel = famLabel ? famLabel + " \u2014 " + featLabel : featLabel;
        }
        const available = lvl >= lreq;
        // H83: store works family stem for building icon lookup
        const worksFam = worksRaw ? worksRaw.slice(0, worksRaw.indexOf("_works")) : "";
        qsEntries.push({ name, desc, reward, lreq, worksLabel, worksFam, available });
      }
      // Sort: available quests first (by level_req ascending), then locked ones
      qsEntries.sort((a, b) => (a.available === b.available) ? a.lreq - b.lreq : a.available ? -1 : 1);
      for (const q of qsEntries) {
        const li = el("li", "qs-row" + (q.available ? " qs-open" : " qs-locked") + (q.desc ? " qs-expandable" : ""));
        const body = el("div", "bld-body");
        // H83: works building icon for starter quests
        const WORKS_ICON = { tavern: "stall", sites: "hut", street: "wall", wall: "wall", market: "stall", church: "chapel", craft: "anvil", castle: "tower", guild: "guild", bath: "bathhouse", ford: "ford", stable: "stables", garrison: "shield", harbour: "ford", commons: "hut", keep: "tower", mill: "anvil", homes: "hut", specials: "tower" };
        const qs_head = el("div", "qs-head");
        if (q.worksFam && WORKS_ICON[q.worksFam]) qs_head.append(icon(WORKS_ICON[q.worksFam], "qs-wicon"));
        qs_head.append(el("span", "qs-name", q.name));
        body.append(qs_head);
        if (q.worksLabel) body.append(el("span", "qs-works", q.worksLabel));
        const tag = q.available ? "available (town level " + q.lreq + ")" : "needs town level " + q.lreq;
        body.append(el("span", "qs-tag", tag));
        if (q.desc) {
          const details = el("div", "qs-details");
          details.append(el("span", "qs-desc", q.desc));
          if (q.reward) details.append(el("span", "qs-reward", q.reward));
          // H82: Accept button for starter quests (same queue, same security as posted quests)
          if (q.available && questQueueAccept) {
            const ab = el("button", "chip qb-accept", "Accept");
            ab.type = "button";
            ab.setAttribute("aria-label", "Accept quest: " + q.name);
            ab.addEventListener("click", (ev) => {
              ev.stopPropagation();
              if (questQueueAccept(q.name)) {
                ab.disabled = true; ab.textContent = "Filed";
              }
            });
            details.append(ab);
          }
          body.append(details);
          li.addEventListener("click", () => { li.classList.toggle("open"); li.setAttribute("aria-expanded", li.classList.contains("open") ? "true" : "false"); });
          li.setAttribute("role", "button");
          li.setAttribute("aria-expanded", "false");
          li.setAttribute("tabindex", "0");
          li.addEventListener("keydown", (e) => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); li.click(); } });
        }
        li.append(body);
        qsList.append(li);
        qsCount++;
      }
      qsTag.textContent = qsCount ? "notes pinned by the townsfolk" : "";
    } else {
      qsTag.textContent = "";
    }
  } else {
    qsTag.textContent = "the board is bare";
  }

  // ---- H18.3 what has befallen it: the browser's own Chronicle history, town-scale only
  const tl = $("stTime"), ttag = $("stTimeTag"); tl.replaceChildren();
  chronMemEnsure();
  const rows = arr(chronMem).filter((r) => r && typeof r.s === "string" && (r.t === "raid" || (r.t === "town" && TOWN_SCALE.test(r.s) && !/^Day \d+ begins/i.test(r.s))))
    .sort((x, y) => histTs(y) - histTs(x)).slice(0, 14);
  ttag.textContent = "kept by this browser";
  if (!rows.length) tl.append(el("li", "empty", "Bellmire has known only quiet days."));
  for (const r of rows) {
    const li = el("li", "tm " + (r.t === "raid" ? "raid" : "town"));
    li.append(icon(/fire|burn|volcano|meteor/i.test(r.s) ? "flame" : r.t === "raid" ? "raid" : "town", "tm-ic"));
    const b = el("div", "tm-body");
    b.append(el("span", "tm-when", townStamp(histTs(r))), el("span", "tm-text", r.s));
    li.append(b);
    tl.append(li);
  }
}

// ============================================================ THE BOARDS
// Research (web/NOTES.md): top-3 emphasis is real, but a bare global top-10 is
// hostile to everyone outside it - so the leader is featured, the top three wear
// gold/silver/bronze sigils, value bars show the spread, and a name lookup pins
// any hero's real row and rank underneath (the neighbourhood view, as far as a
// page with no login can reach). Five boards: the research caps it there.
const BOARDS = [
  { key: "gold",     tab: "Gold",      title: "Most gold",        unit: "gold",     dead: false, second: "level",   secondLabel: "level" },
  { key: "deepest",  tab: "Deepest",   title: "Deepest floor",    unit: "floor",    dead: true,  second: "kills",   secondLabel: "kills" },
  { key: "kills",    tab: "Deadliest", title: "Deadliest",        unit: "kills",    dead: true,  second: "deepest", secondLabel: "floor" },
  { key: "delves",   tab: "Delves",    title: "Most delves",      unit: "delves",   dead: false, second: "deepest", secondLabel: "floor" },
  { key: "standing", tab: "Standing",  title: "Highest standing", unit: "standing", dead: false, second: "kills",   secondLabel: "kills" },
];
const BOARD_TOP = 10;
let boardKey = "gold";
let boardFind = "";

function boardRanked(spec, heroes, fallen) {
  const living = heroes.map((h) => ({ r: h, dead: false }));
  const gone = spec.dead ? fallen.map((f) => ({ r: f, dead: true })) : [];
  const rows = living.concat(gone).filter((e) => e.r && typeof e.r === "object");
  rows.sort((a, b) =>
    n0(b.r[spec.key]) - n0(a.r[spec.key]) ||
    n0(b.r[spec.second]) - n0(a.r[spec.second]) ||
    nameOf(a.r).localeCompare(nameOf(b.r), "en", { sensitivity: "base" }));
  // assign shared places (1,2,2,2,5) over everyone with a positive value
  const ranked = rows.filter((e) => n0(e.r[spec.key]) > 0);
  let place = 0, prev = null;
  ranked.forEach((e, i) => {
    const v = n0(e.r[spec.key]);
    if (v !== prev) { place = i + 1; prev = v; }
    e.place = place;
  });
  return ranked;
}

function subline(spec, r) {
  const bits = [];
  const cls = r.class ? cap(r.class) : "";
  if (r.level != null) bits.push((cls ? cls + ", " : "") + "level " + r.level);
  else if (cls) bits.push(cls);
  if (r[spec.second] != null && spec.secondLabel !== "level" && spec.second !== spec.key)
    bits.push(num(r[spec.second]) + " " + spec.secondLabel);
  return bits.join("  ·  ");
}

// a hero's tier from their rank on the board. SSS/SS/S descending, the gacha/
// fighting-game convention; the LETTERS carry the meaning so it stays colourblind
// -safe, colour only reinforces it (web/NOTES.md). Tier is a flourish on top of
// the exact rank, which is still shown.
function tierOf(place) {
  if (place <= 1) return { label: "SSS", cls: "sss" };
  if (place <= 3) return { label: "SS", cls: "ss" };
  if (place <= 6) return { label: "S", cls: "s" };
  if (place <= 10) return { label: "A", cls: "a" };
  return { label: "B", cls: "b" };
}

// one board row. featured=true is the leader's bigger treatment.
function boardRow(spec, e, max, opts) {
  opts = opts || {};
  const t = tierOf(e.place);
  const li = el("li", "brow t-" + t.cls + (e.dead ? " gone" : "") + (opts.featured ? " lead" : "") + (opts.self ? " self" : ""));
  li.style.setProperty("--fill", max > 0 ? (n0(e.r[spec.key]) / max) : 0);

  const rank = el("span", "brank");
  const med = el("span", "tier", t.label);
  med.setAttribute("aria-label", "Tier " + t.label + ", rank " + e.place);
  rank.append(med, el("span", "rnum2", "#" + e.place));
  li.append(rank);

  const mid = el("span", "bmid");
  const line = el("span", "bname");
  if (e.place <= 5) line.append(coat(nameOf(e.r), "sm"));
  line.append(document.createTextNode(nameOf(e.r) || "(no name)"));
  if (e.dead) frag(line, el("span", "tag", "fallen"));
  mid.append(line, el("span", "bsub", subline(spec, e.r)));
  li.append(mid);

  const val = el("span", "bval");
  val.append(el("b", null, num(e.r[spec.key])), el("span", "bunit", spec.unit));
  li.append(val);
  return li;
}

function renderBoards(heroes, fallen) {
  const spec = BOARDS.find((b) => b.key === boardKey) || BOARDS[0];

  const tabs = $("boardTabs");
  tabs.replaceChildren();
  for (const b of BOARDS) {
    const on = b.key === spec.key;
    const t = el("button", "chip" + (on ? " on" : ""), b.tab);
    t.type = "button";
    t.setAttribute("role", "tab");
    t.setAttribute("aria-selected", on ? "true" : "false");
    t.addEventListener("click", () => { boardKey = b.key; renderBoards(heroes, fallen); $("boards").scrollIntoView({ block: "nearest" }); });
    tabs.append(t);
  }

  const ranked = boardRanked(spec, heroes, fallen);
  const topBox = $("boardTop");
  const listBox = $("boardList");
  const selfBox = $("boardSelf");
  const note = $("boardNote");
  topBox.replaceChildren();
  listBox.replaceChildren();
  selfBox.replaceChildren();
  $("boardCount").textContent = "";

  if (!ranked.length) {
    listBox.append(el("li", "empty", heroes.length
      ? (BOARDS_TEXT.empty || "Nobody has earned a place on this board yet.")
      : (BOARDS_TEXT.no_heroes || "No heroes yet. Type !enlist in chat to raise one.")));
    note.textContent = "";
    return;
  }

  const max = n0(ranked[0].r[spec.key]);
  const top = ranked.slice(0, BOARD_TOP);
  // the leader is featured above the rule; the rest form the list
  topBox.append(boardRow(spec, top[0], max, { featured: true }));
  for (const e of top.slice(1)) listBox.append(boardRow(spec, e, max, {}));

  // find-your-hero: pin the matched hero's real row + rank beneath the top ten
  const q = boardFind.trim().toLowerCase();
  if (q) {
    const hit = ranked.find((e) => nameOf(e.r).toLowerCase().includes(q));
    if (hit && hit.place > BOARD_TOP) {
      selfBox.append(el("p", "selfnote", BOARDS_TEXT.further || "Further down the board:"));
      selfBox.append(boardRow(spec, hit, max, { self: true }));
    } else if (hit) {
      selfBox.append(el("p", "selfnote", (BOARDS_TEXT.you_top || "{name} is in the top ten, at number {n}.").replace("{name}", nameOf(hit.r)).replace("{n}", hit.place)));
    } else {
      selfBox.append(el("p", "selfnote", BOARDS_TEXT.you_none || "No hero by that name holds a place on this board."));
    }
  }

  const counted = spec.dead ? (BOARDS_TEXT.scope_both || "the living and the fallen") : (BOARDS_TEXT.scope_living || "living heroes");
  $("boardCount").textContent = ranked.length + " ranked";
  note.textContent = ranked.length > BOARD_TOP
    ? spec.title + ": the top ten of " + ranked.length + ", counting " + counted + ". Bars show each hero against the leader."
    : spec.title + ", counting " + counted + ".";
}


// ---------------------------------------------------------------- System 43: the Guild ladder
// The S..F letter the engine already scores (roster.gd letter_score / letter_rank, published as
// `rank_feed` by_key). READ-ONLY: no action is enqueued, nothing is computed here that the engine
// has not published except the progress-bar ratio. A letter only ever SELECTS from the LADDER_LETTERS
// whitelist (a snapshot value is never a class, id, URL, src or style); hero names and every
// number reach the DOM through el()/textContent; the bar fill is a CSSOM custom property holding
// a clamped number. A missing or malformed feed hides the block - nothing is invented.
const LADDER_LETTERS = ["S", "A", "B", "C", "D", "E", "F"];
const LADDER_PARTS = [["solo_deepest", "Deepest solo floor"], ["kills", "Kills"], ["minibosses", "Minibosses slain"],
                      ["lords", "Lords felled"], ["gear", "Gear (weapon + armour)"]];
const LADDER_PEERS = 8, LADDER_ROWS = 400;
const ownNum = (o, k) => (o && typeof o === "object" && Object.prototype.hasOwnProperty.call(o, k)) ? Math.max(0, Math.floor(n0(o[k]))) : 0;
const ladderLetter = (v) => (typeof v === "string" && LADDER_LETTERS.includes(v)) ? v : "";
function ladderClean(raw) {
  if (!raw || typeof raw !== "object" || String(raw.v) !== "1") return null;
  const rungs = [];
  for (const r of arr(raw.ladder)) {
    const l = ladderLetter(r && r.letter);
    if (l && !rungs.some((x) => x.letter === l)) rungs.push({ letter: l, at: ownNum(r, "at") });
  }
  if (rungs.length < 2) return null;
  rungs.sort((a, b) => b.at - a.at);
  const counts = {}; for (const l of LADDER_LETTERS) counts[l] = ownNum(raw.counts, l);
  const w = {}; for (const [k] of LADDER_PARTS) w[k] = ownNum(raw.weights, k);
  const by = new Map();
  const bk = raw.by_key && typeof raw.by_key === "object" ? raw.by_key : {};
  for (const name of Object.keys(bk).slice(0, LADDER_ROWS)) {
    const row = bk[name], letter = ladderLetter(row && row.letter);
    if (!letter) continue;
    const parts = {}; for (const [k] of LADDER_PARTS) parts[k] = ownNum(row.parts, k);
    by.set(cleanName(name).toLowerCase(), { name: cleanName(name), letter, score: ownNum(row, "score"), parts,
      next: ladderLetter(row.next), need: ownNum(row, "need"), band: arr(row.band).map(ladderLetter).filter(Boolean) });
  }
  return { rungs, counts, w, by };
}
function ladderRung(rung, count, me) {
  const inBand = !!me && me.band.includes(rung.letter);
  const li = el("li", "ladrung" + (me && me.letter === rung.letter ? " mine" : inBand ? " inband" : ""));
  li.append(el("span", "ladletter", rung.letter), el("span", "ladat", rung.at ? "from " + num(rung.at) + " pts" : "everyone starts here"),
            el("span", "ladcount", count === 1 ? "1 hero" : num(count) + " heroes"));
  return li;
}
function renderLadder(p) {
  const box = $("ladder");
  if (!box) return;
  box.replaceChildren();
  const L = ladderClean(p && p.rank_feed);
  if (!L) { box.classList.add("hide"); return; }
  box.classList.remove("hide");
  box.append(el("h3", "ladtitle", LAD_TEXT.title || "The Guild ladder"));
  const pinned = getMyHero();
  const me = pinned ? L.by.get(pinned.toLowerCase()) : null;
  if (me) {
    const card = el("div", "ladme");
    card.append(el("span", "ladbig", me.letter));
    const body = el("div", "ladmebody");
    body.append(el("p", "ladwho", (LAD_TEXT.ranked_as || "{name} is ranked {letter}-rank").replace("{name}", me.name).replace("{letter}", me.letter)));
    body.append(el("p", "ladscore", (LAD_TEXT.points || "{n} guild points").replace("{n}", num(me.score))));
    const cur = L.rungs.find((r) => r.letter === me.letter), nxt = L.rungs.find((r) => r.letter === me.next);
    if (nxt && cur && nxt.at > cur.at) {
      const ratio = Math.max(0.03, Math.min(1, (me.score - cur.at) / (nxt.at - cur.at)));
      const track = el("div", "xptrack ladtrack"), fill = el("span", "xpfill");
      fill.style.setProperty("--xp", ratio);
      track.append(fill);
      track.setAttribute("role", "img");
      track.setAttribute("aria-label", (LAD_TEXT.aria_track || "{n} points to {letter}-rank").replace("{n}", num(me.need)).replace("{letter}", me.next));
      body.append(track, el("p", "ladnext", (LAD_TEXT.need_more || "{n} more points to {letter}-rank (at {at})").replace("{n}", num(me.need)).replace("{letter}", me.next).replace("{at}", num(nxt.at))));
    } else {
      body.append(el("p", "ladnext", LAD_TEXT.top || "The top of the ladder. There is no higher letter."));
    }
    card.append(body);
    box.append(card);
    const dl = el("dl", "ladparts");
    for (const [k, label] of LADDER_PARTS) {
      const n = me.parts[k], pts = n * L.w[k];
      dl.append(el("dt", "", label), el("dd", "", num(n) + (L.w[k] ? " × " + L.w[k] + " = " + num(pts) + " pts" : "")));
    }
    box.append(dl);
    if (me.band.length) {
      const lo = me.band[0], hi = me.band[me.band.length - 1];
      box.append(el("p", "note quiet", lo === hi ? (LAD_TEXT.band_one || "The open queue puts you with {letter}-rank delvers. Private parties skip the band.").replace("{letter}", lo) : (LAD_TEXT.band_range || "The open queue puts you with {lo} to {hi}-rank delvers. Private parties skip the band.").replace("{lo}", lo).replace("{hi}", hi)));
    }
  } else {
    box.append(el("p", "note quiet", pinned
      ? (LAD_TEXT.not_listed || "Your pinned hero is not on the ladder right now (fallen, or not raised yet).")
      : (LAD_TEXT.pin_prompt || "Pin your hero in the Heroes tab to see your own letter and what it takes to climb.")));
  }
  const ol = el("ol", "ladrungs");
  for (const r of L.rungs) ol.append(ladderRung(r, L.counts[r.letter], me));
  box.append(ol);
  if (me) {
    const peers = [...L.by.values()].filter((h) => h.letter === me.letter).sort((a, b) => b.score - a.score || a.name.localeCompare(b.name));
    if (peers.length > 1) {
      const wrap = el("div", "ladpeers");
      wrap.append(el("p", "eyebrow", (LAD_TEXT.peers || "Also ranked {letter}").replace("{letter}", me.letter)));
      const row = el("div", "chips");
      for (const h of peers.slice(0, LADDER_PEERS)) row.append(el("span", "chip" + (h === me ? " on" : ""), h.name + " · " + num(h.score)));
      wrap.append(row);
      if (peers.length > LADDER_PEERS) wrap.append(el("p", "note quiet", (LAD_TEXT.peers_more || "and {n} more.").replace("{n}", peers.length - LADDER_PEERS)));
      box.append(wrap);
    }
  }
}

// ============================================================ HEROES (unchanged look, safe render)
// ============================================================ MY HERO (H11)
// A viewer with no login can mark ONE hero as theirs so it is easy to find each
// visit - the hub stand-in for the on-stream Satchel (L51) that always kept a viewer's
// own hero in view, which D48/L63 took OFF the stream. Only the hero NAME is remembered,
// in THIS browser, as a per-viewer convenience: it is never a secret, never sent
// anywhere, never used to choose any page behaviour beyond matching a hero by name.
// Like every snapshot string it reaches the DOM ONLY through el()/textContent, and it
// is only ever string-COMPARED against hero names - never built into a selector, URL,
// src, href or style. Storage throws in private windows, so every access is wrapped;
// the page works with or without it. (docs/HUB_SECURITY.md, H11.)
const MY_HERO_KEY = "bellmire.myhero";
const cleanName = (s) => String(s == null ? "" : s).replace(/[\u0000-\u001f\u007f]/g, "").slice(0, 500);
function getMyHero() { try { return cleanName(localStorage.getItem(MY_HERO_KEY) || ""); } catch (e) { return ""; } }
function storeMyHero(name) {
  const n = cleanName(name);
  try { if (n) localStorage.setItem(MY_HERO_KEY, n); else localStorage.removeItem(MY_HERO_KEY); } catch (e) {}
}
function setMyHero(name) {                       // store + repaint the heroes section
  storeMyHero(name);
  if (last) {
    const lp = MOCK ? withMock(last.payload) : last.payload;
    renderHeroes(arr(lp.heroes));
    try { renderLadder(lp); } catch (e) { /* never break the heroes repaint */ }
  }
}
function isMyHero(h) { const m = getMyHero().toLowerCase(); return !!m && String((h && h.name) || "").toLowerCase() === m; }

// The "your hero" banner at the top of the Heroes section. Shows the pinned name as
// textContent, whether that hero is among the living right now, and quick actions.
// Honest: if the pinned hero is not in the snapshot it says so and invents nothing.
function renderMyHeroBanner(hs) {
  const box = $("myHero");
  if (!box) return;
  box.replaceChildren();
  const mine = getMyHero();
  if (!mine) { box.classList.add("hide"); return; }
  box.classList.remove("hide");
  const live = arr(hs).find((h) => String(h.name || "").toLowerCase() === mine.toLowerCase());
  const line = el("p", "mhline");
  line.append(el("span", "mhlabel", (HEROES_TEXT.pinned || "Your hero") + ": "));
  const nm = el("b", "mhname"); nm.append(document.createTextNode(mine));   // viewer text
  line.append(nm);
  if (live) {
    const show = el("button", "linkbtn", "Show"); show.type = "button";
    show.addEventListener("click", () => {
      const card = [...$("heroList").querySelectorAll("details.hero")]
        .find((d) => (d.querySelector(".hname") || {}).textContent === String(live.name));
      if (card) { card.open = true; card.scrollIntoView({ block: "center", behavior: "smooth" }); }
    });
    line.append(document.createTextNode("  \u00b7  "), show);
  } else {
    line.append(el("span", "mhgone", " \u2014 not among the living right now (fallen, or not raised yet)."));
  }
  const un = el("button", "linkbtn", HEROES_TEXT.unpin || "Unpin"); un.type = "button";
  un.addEventListener("click", () => setMyHero(""));
  line.append(document.createTextNode("  \u00b7  "), un);
  box.append(line);
}

// ---------------------------------------------------------------- the Satchel (H11)
// The viewer's sellable items and what the counter would pay for them - the hub home
// for the on-stream Satchel's sell sheet (L51), which L63 took off the stream. READ-
// ONLY and forward-compatible exactly like the HP/XP bars and the bands: the block
// appears ONLY when the snapshot actually carries sellable items, and invents no item,
// price or total. Every item name is viewer/lore text and reaches the DOM ONLY via
// el()/createTextNode; prices and the total are PAGE-COMPUTED numbers set as text,
// never snapshot markup; the kind only SELECTS a whitelisted ICON_SET glyph - no field
// is ever used as a URL/src/href/style. The contract is pinned in docs/HUB_SECURITY.md.
const SATCHEL_ICON = {
  weapon: "blade", sword: "blade", blade: "blade", dagger: "blade", spear: "blade",
  bow: "ranged", ranged: "ranged", staff: "arcane", wand: "arcane", arcane: "arcane",
  hammer: "blunt", mace: "blunt", blunt: "blunt", armour: "shield", armor: "shield",
  shield: "shield", potion: "potion", brew: "potion", oil: "flask", flask: "flask",
  gold: "coin", coin: "coin", loot: "loot", treasure: "loot", gem: "loot", trinket: "loot",
};
function satchelIconId(kind) { return SATCHEL_ICON[String(kind || "").toLowerCase()] || "loot"; }
function sellOf(it) {
  const s = it.sell != null ? it.sell : it.value != null ? it.value
          : it.sell_price != null ? it.sell_price : it.price != null ? it.price : it.worth;
  return (s != null && Number.isFinite(+s)) ? Math.max(0, Math.round(+s)) : null;
}
function satchelRows(h) {
  const rows = [];
  const gear = (g, iconId, note) => {
    if (!g || !g.name) return; const s = sellOf(g); if (s == null) return;
    rows.push({ name: cap(g.name), qty: 1, sell: s, icon: iconId, note });
  };
  gear(h.weapon || {}, weaponIcon((h.weapon || {}).name), "equipped");
  gear(h.armour || {}, "shield", "equipped");
  const raw = arr(h.satchel != null ? h.satchel : h.inventory != null ? h.inventory : h.items);
  for (const it of raw) {
    if (!it || typeof it !== "object") continue;
    const name = firstStr(it.name, it.item, it.label, it.title);
    if (!name) continue;
    const qty = Math.max(1, Math.round(n0(it.qty) || n0(it.count) || n0(it.n) || 1));
    rows.push({ name: name.slice(0, 60), qty, sell: sellOf(it), icon: satchelIconId(firstStr(it.kind, it.slot, it.type, it.cat)) });
    if (rows.length >= 40) break;
  }
  return rows;
}
function satchelBlock(h) {
  const rows = satchelRows(h);
  if (!rows.length) return null;
  const wrap = document.createDocumentFragment();
  wrap.append(el("p", "eyebrow", "Satchel \u2014 what the counter would pay"));
  const list = el("ul", "satchel");
  for (const r of rows) {
    const li = el("li", "sitem");
    li.append(icon(r.icon, "sic"));
    const nm = el("span", "sname");
    nm.append(document.createTextNode(r.name));                 // viewer text: textContent
    if (r.qty > 1) nm.append(el("span", "sqty", " \u00d7" + r.qty));
    if (r.note) nm.append(el("span", "stag", r.note));
    li.append(nm);
    li.append(el("span", "sprice", r.sell == null ? "\u2014" : num(r.sell * r.qty) + " gold"));
    list.append(li);
  }
  wrap.append(list);
  const stated = n0(h.satchel_total) || n0(h.sell_total);
  let sum = 0, priced = false;
  for (const r of rows) if (r.sell != null) { sum += r.sell * r.qty; priced = true; }
  const foot = el("p", "satchelfoot");
  if (stated > 0) foot.append(el("span", "sk", "Counter pays "), el("b", null, num(stated)), el("span", "sk", " gold"));
  else if (priced) foot.append(el("span", "sk", "Counter would pay "), el("b", null, num(sum)), el("span", "sk", " gold for the priced items"));
  else foot.append(el("span", "sk", "No sell prices quoted yet."));
  wrap.append(foot);
  return wrap;
}

function renderHeroes(hs) {
  $("nHeroes").textContent = hs.length ? hs.length : "";
  $("heroesNote").textContent = hs.length ? (hs.length === 1 ? (HEROES_TEXT.count_one || "1 hero living") : (HEROES_TEXT.count_n || "{n} heroes living").replace("{n}", hs.length)) : "";
  const hey = $("heroesEyebrow"); if (hey) hey.textContent = HEROES_TEXT.subtitle || "Everyone alive in the town right now.";
  renderMyHeroBanner(hs);
  const q = heroFilter.trim().toLowerCase();
  let list = q ? hs.filter((h) => String(h.name || "").toLowerCase().includes(q)) : hs.slice();
  const box = $("heroList");
  box.replaceChildren();
  if (!hs.length) { box.append(el("p", "empty", HEROES_TEXT.none || "No living heroes yet. Type !enlist in chat to raise one.")); $("heroMore").classList.add("hide"); return; }
  if (!list.length) { box.append(el("p", "empty", HEROES_TEXT.no_match || "No hero by that name. (Fallen heroes are in The Fallen.)")); $("heroMore").classList.add("hide"); return; }
  // H11: the viewer's pinned hero floats to the front, opens and is marked, so it is
  // the first thing they see - the hub's replacement for the on-stream Satchel.
  let mineName = "";
  const mineKey = getMyHero().toLowerCase();
  if (mineKey) {
    const idx = list.findIndex((h) => String(h.name || "").toLowerCase() === mineKey);
    if (idx > 0) { const m = list.splice(idx, 1)[0]; list.unshift(m); }
    if (idx >= 0) mineName = String(list[0].name);
  }
  const openNames = new Set();
  if (mineName) openNames.add(mineName);
  if (params.get("open") === "all") list.slice(0, 6).forEach((x) => openNames.add(String(x.name)));
  else if (params.get("open") && list[0]) openNames.add(String(list[0].name));
  for (const h of list.slice(0, heroShown)) box.append(heroCard(h, openNames.has(String(h.name)), mineName !== "" && String(h.name) === mineName));
  const more = $("heroMore");
  if (list.length > heroShown) {
    more.classList.remove("hide");
    more.replaceChildren();
    const b = el("button", "linkbtn", `Show more (${heroShown} of ${list.length})`);
    b.type = "button";
    b.addEventListener("click", () => { heroShown += HERO_PAGE; renderHeroes(hs); });
    more.append(b);
  } else more.classList.add("hide");
}

function kv(dt, ...dd) {
  const w = el("div", "kv");
  w.append(el("dt", null, dt));
  const d = el("dd");
  for (const x of dd) d.append(typeof x === "string" ? document.createTextNode(x) : x);
  w.append(d);
  return w;
}

// The HP bar. The snapshot carries hp but no max hp, so a true current/max gauge
// needs a denominator the data does not give. This is forward-compatible: if the
// publisher ever adds max_hp / hp_max / maxhp, it becomes a real depletion bar
// that colours by ratio; until then it shows a full "vitality" bar with the
// number, claiming nothing about injury (web/NOTES.md). One line flips it over.
function hpBar(h) {
  const max = n0(h.max_hp) || n0(h.hp_max) || n0(h.maxhp) || n0(h.hpmax) || 0;
  const hp = n0(h.hp);
  const hasMax = max > 0 && max >= hp;
  const ratio = hasMax ? Math.max(0.03, Math.min(1, hp / max)) : 1;
  const grade = !hasMax ? "flat" : ratio <= 0.25 ? "low" : ratio <= 0.5 ? "mid" : "ok";
  const wrap = el("div", "hpbar " + grade);
  wrap.setAttribute("role", "img");
  wrap.setAttribute("aria-label", hasMax ? "Hit points " + hp + " of " + max : "Hit points " + hp);
  const track = el("div", "hptrack");
  const fill = el("span", "hpfill");
  fill.style.setProperty("--hp", ratio);     // CSSOM number only, never snapshot text
  track.append(fill);
  wrap.append(el("span", "hpk", "HP"), track, el("span", "hpv", hasMax ? num(hp) + " / " + num(max) : num(hp)));
  return wrap;
}

// v6 MANA BAR. Reads h.mana / h.mana_max defensively: no bar unless mana_max > 0
// (non-casters publish 0/0 and a v5 row has neither - both show nothing, claiming
// nothing). Numbers only reach the DOM through el()/textContent; the fill is a CSSOM number.
function manaBar(h) {
  const max = pickNum(h.mana_max), cur = pickNum(h.mana);
  if (max == null || !(max > 0) || cur == null) return null;
  const mp = Math.max(0, Math.min(max, cur));
  const ratio = Math.max(0.03, Math.min(1, mp / max));
  const wrap = el("div", "hpbar manabar");
  wrap.setAttribute("role", "img");
  wrap.setAttribute("aria-label", "Mana " + Math.round(mp) + " of " + Math.round(max));
  const track = el("div", "hptrack");
  const fill = el("span", "hpfill");
  fill.style.setProperty("--hp", ratio);     // CSSOM number only, never snapshot text
  track.append(fill);
  wrap.append(el("span", "hpk", "MP"), track, el("span", "hpv", num(Math.round(mp)) + " / " + num(Math.round(max))));
  return wrap;
}
// v6 MINIBOSS KEY. The publisher sends the MB_NAME key ("" when none). It is attacker-
// adjacent text, so only a plain snake_case token is accepted, and it is shown as text.
function mbKey(v) { const k = typeof v === "string" ? v.trim().toLowerCase() : ""; return /^[a-z][a-z0-9_]{0,39}$/.test(k) ? k : ""; }
// v6 MINIBOSS DISPLAY NAME. The key is the file name (trade word); the PLAYER's word is the MB_NAME
// value ("Shacklemaw"), sent as parties[].miniboss_name. Letters/digits/space/'-.,  only, <=40 chars;
// anything else (angle brackets included) is dropped. Shown as text only. A key with no name shows NOTHING.
function mbName(v) { const n = typeof v === "string" ? v.replace(/\s+/g, " ").trim() : ""; return /^[\p{L}][\p{L}\p{N} '\-.,]{0,39}$/u.test(n) ? n : ""; }

// The level + XP bar. Like HP, the snapshot has xp but no per-hero next-level
// threshold, so it is forward-compatible: if the publisher adds xp_next /
// next_xp / xp_to_next / to_next, it draws a real progress bar to the next level;
// otherwise it shows the level and the xp earned, with a quiet filled bar and no
// invented denominator.
function xpBar(h) {
  const next = n0(h.xp_next) || n0(h.next_xp) || n0(h.xp_to_next) || n0(h.to_next) || 0;
  const xp = n0(h.xp);
  const hasNext = next > 0 && next >= xp;
  const ratio = hasNext ? Math.max(0.03, Math.min(1, xp / next)) : 1;
  const wrap = el("div", "xpbar" + (hasNext ? "" : " flat"));
  wrap.setAttribute("role", "img");
  wrap.setAttribute("aria-label", hasNext ? "Level " + n0(h.level) + ", " + xp + " of " + next + " xp to next"
                                          : "Level " + n0(h.level) + ", " + xp + " xp");
  wrap.append(el("span", "lvl", "Lv " + n0(h.level)));
  const track = el("div", "xptrack");
  const fill = el("span", "xpfill");
  fill.style.setProperty("--xp", ratio);
  track.append(fill);
  wrap.append(track, el("span", "xpv", hasNext ? num(xp) + " / " + num(next) : num(xp) + " xp"));
  return wrap;
}

// a weapon/armour card with its item icon and a full-name tooltip
function gearCard(iconId, label, value, tip) {
  const c = el("div", "gcard");
  if (tip) c.title = String(tip);          // tooltip: a property, never parsed as markup
  c.append(icon(iconId, "gic"));
  const t = el("div", "gt");
  t.append(el("span", "gl", label), el("span", "gv", value));
  c.append(t);
  return c;
}
// a carried-item chip with an icon
function carryChip(iconId, text) {
  const c = el("div", "cchip");
  c.title = String(text);
  c.append(icon(iconId, "cic"), el("span", null, text));
  return c;
}

function heroCard(h, isOpen, isMine) {
  const det = el("details", "hero" + (isMine ? " mine" : ""));
  const sum = el("summary");
  // the crest: the hero's initials in a class-tinted ring, with the calling's icon
  const sg = el("span", "hsigil cls-" + classIcon(h.class), initials(h.name));
  sg.title = (h.species ? cap(h.species) + " " : "") + cap(h.class || "adventurer");
  const crest = el("span", "hcrest");
  crest.setAttribute("aria-hidden", "true");
  crest.append(icon(classIcon(h.class)));
  sg.append(crest);
  const idb = el("span", "hid");
  idb.append(el("span", "hname", nameOf(h) || "(no name)"));
  // name gets the full body width; the class line and the AC/HP pair share a row below it
  const meta = el("span", "hmeta");
  const what = el("span", "hwhat",
    `${cap(h.species)} ${cap(h.class)}, level ${h.level}`.trim() + (h.rank ? "  ·  " + h.rank : ""));
  const quick = el("span", "hquick");
  quick.append(el("span", "hq", "AC"), el("b", null, h.ac), el("span", "hq", "HP"), el("b", null, h.hp));
  meta.append(what, quick);
  idb.append(meta);
  if (h.title) idb.append(el("span", "htitle", h.title));
  // S157 / System 40: the specialization's display name; "" (unspecialized) draws nothing
  const specTxt = typeof h.spec_name === "string" ? h.spec_name.trim() : "";
  if (specTxt) idb.append(el("span", "hspec", specTxt));
  const coa = coat(h.name, "md");
  coa.classList.add("hcoa");
  sum.append(sg, idb, coa);
  det.append(sum);

  // lazy-render: the full sheet is built on first open, not for all 60+ cards up
  // front. A busy night is 200 heroes; most cards are never opened.
  let built = false;
  const build = () => { if (built) return; built = true; det.append(heroSheet(h)); };
  det.addEventListener("toggle", () => { if (det.open) build(); });
  if (isOpen) { det.open = true; build(); }
  return det;
}

// ============================================================ H20: THE CHARACTER SHEET
// A sheet, not a stat line. Built from the snapshot row ONLY: a field the publisher does
// not send is drawn as a deliberate empty cell (dashed, "not published") and named in a
// foot line - never estimated, never derived (no modifier-based initiative, no guessed max
// HP). Every string reaches the DOM via el()/textContent; the HP/XP fills are CSSOM
// numbers; icons are ICON_SET ids; the only snapshot-chosen thing is WHICH known icon.
// Living heroes build from p.heroes; the fallen build the same sheet from their memorial
// row (mode "fallen"), where most combat fields are honestly empty.
const SHEET_SLOTS = [   // [label, gear-object key, icon, source]  - source: "w" weapon, "a" armour, "" extra
  ["Main hand", "main_hand", null, "w"], ["Off hand", "off_hand", "shield", ""],
  ["Head", "head", "loot", ""], ["Body", "body", "shield", "a"],
  ["Hands", "hands", "loot", ""], ["Feet", "feet", "loot", ""],
  ["Cloak", "cloak", "loot", ""], ["Neck", "neck", "loot", ""], ["Ring", "ring", "loot", ""],
];
function sheetPayload() { try { return last ? (MOCK ? withMock(last.payload) : last.payload) : null; } catch (e) { return null; } }
const slotText = (v) => (v == null ? "" : typeof v === "object" ? (v.name != null ? String(v.name).trim() : "") : String(v).trim());
// does `text` name `key` (lower-cased) as a whole word? Short names must not match inside other words.
function namesIn(text, key) {
  const s = String(text).toLowerCase();
  let i = s.indexOf(key);
  while (i >= 0) {
    const before = i === 0 ? "" : s[i - 1], after = s[i + key.length] || "";
    if (!/[a-z0-9]/.test(before) && !/[a-z0-9]/.test(after)) return true;
    i = s.indexOf(key, i + 1);
  }
  return false;
}
// the H14 history (live + remembered in this browser), filtered to the lines naming THIS hero
function personalLines(name, ring) {
  // H23.2: the publisher's own per-hero ring (h.events, newest first, [{t, s, at}]) wins when it
  // carries anything; each row goes through the same chronShape as a live line. Else name-match.
  if (Array.isArray(ring) && ring.length) {
    const own = chronEntries(ring).slice(0, 8);
    if (own.length) return own;
  }
  const key = String(name || "").trim().toLowerCase();
  if (!key) return [];
  const p = sheetPayload();
  chronMemEnsure();
  const live = p ? chronEntries(p.chronicle) : [];
  const liveKeys = new Set(live.map(histKey));
  const rem = chronMem.filter((r) => !liveKeys.has(histKey(r))).map((r) => Object.assign(chronShape(r), { ts: histTs(r) }));
  const out = [];
  for (const e of live.concat(rem)) {
    const m = heroMatch(e, key);          // H26.2: the town's `who` first, the name guess only for untagged lines
    if (m) { if (m === 2) e.inf = true; out.push(e); }
  }
  return out.slice(0, 8);
}
// where is this hero right now, in the town's own voice. Returns chips + any honest gap.
function heroConditions(h, fallen, gaps) {
  const out = [];
  if (fallen) {
    const day = pickNum(h.day);
    out.push({ cls: "st-fallen", ic: "death", text: "Fallen" + (day != null && day > 0 ? " on day " + num(day) : "") });
    return out;
  }
  const p = sheetPayload();
  const key = nameOf(h).trim().toLowerCase();
  let member = null, band = null;
  if (p && Array.isArray(p.parties)) {
    for (const b of normalizeParties(p.parties)) {
      const m = b.members.find((x) => x.name.trim().toLowerCase() === key);
      if (m) { member = m; band = b; break; }
    }
  }
  if (band) {
    out.push({ cls: "st-band", ic: "delve", text: "Delving with " + (band.name || "a band") + (band.floor != null ? ", floor " + num(band.floor) : "") });
    if (member.status === "burning") out.push({ cls: "st-burning", ic: "flame", text: "Burning" });
    else if (member.status === "fallen") out.push({ cls: "st-fallen", ic: "death", text: "Down in the dark" });
    else if (member.status === "other" && member.statusText) out.push({ cls: "st-other", ic: null, text: member.statusText });
  } else if (p && Array.isArray(p.parties)) {
    out.push({ cls: "st-town", ic: "town", text: "Not in any band the town reports" });
  }
  const own = firstStr(h.status, h.state, h.activity, h.where).toLowerCase().trim();
  if (own) {
    const canon = PARTY_STATUS[own];
    if (canon === "burning" && !out.some((c) => c.cls === "st-burning")) out.push({ cls: "st-burning", ic: "flame", text: "Burning" });
    else if (canon === "fallen") out.push({ cls: "st-fallen", ic: "death", text: "Down" });
    else if (!canon) out.push({ cls: "st-other", ic: null, text: titleCase(own).slice(0, 28) });
  } else if (!band) gaps.push("what the hero is doing now (status / state)");
  const max = pickNum(h.max_hp, h.hp_max, h.maxhp, h.hpmax), hp = pickNum(h.hp);
  const mhp = member && member.max != null ? member.max : max;
  const chp = member && member.hp != null ? member.hp : hp;
  if (mhp != null && chp != null && mhp > 0 && chp / mhp <= 0.5 && !(member && member.status === "fallen")) out.push({ cls: "st-hurt", ic: null, text: "Wounded" });
  return out;
}
function sheetCell(k, v, sub, gap) {
  const c = el("div", "stat" + (gap ? " unpub" : ""));
  c.append(el("div", "k", k), el("div", "v", gap ? "\u2014" : v), el("div", "m", gap ? "" : (sub || "")));
  if (gap) c.title = "The town does not publish this yet.";
  return c;
}
function sheetSec(title) {
  const sec = el("section", "ssec");
  sec.append(el("p", "eyebrow", title));
  return sec;
}
const signed = (n) => (n >= 0 ? "+" : "\u2212") + Math.abs(n);

function heroSheet(h, mode) {
  const fallen = mode === "fallen";
  const s = h.stats && typeof h.stats === "object" ? h.stats : {};
  const gaps = [];
  const sheet = el("div", "sheet charsheet" + (fallen ? " fallen" : ""));

  // ---- identity: crest, name, title, calling, level; the pin sits at the right
  const sid = el("div", "sid");
  sid.append(coat(h.name, "lg"));
  const who = el("div", "swho");
  who.append(el("div", "sname", nameOf(h) || "(no name)"));
  if (h.title) who.append(el("div", "stitle", String(h.title)));
  const lv = pickNum(h.level);
  const callingTxt = `${cap(h.species)} ${cap(h.class)}`.trim() || "Adventurer";
  who.append(el("div", "scall", callingTxt + (lv != null && lv > 0 ? ", level " + num(lv) : "") + (h.rank ? "  \u00b7  " + h.rank : "")));
  const sheetSpec = typeof h.spec_name === "string" ? h.spec_name.trim() : "";
  if (sheetSpec) who.append(el("div", "sspec", "Path of the " + sheetSpec));
  sid.append(who);
  if (!fallen) {
    // H11: pin this hero as "mine" so it is easy to find next visit
    const mineNow = isMyHero(h);
    const pin = el("button", "pinbtn" + (mineNow ? " on" : ""), mineNow ? "Your hero \u2014 unpin" : "Pin as my hero");
    pin.type = "button";
    pin.setAttribute("aria-pressed", mineNow ? "true" : "false");
    pin.title = "Remembered in this browser only, so your hero is easy to find next time.";
    pin.addEventListener("click", () => setMyHero(mineNow ? "" : (h.name || "")));
    sid.append(pin);
    // H28: put a link straight to this hero on the clipboard
    const cp = el("button", "pinbtn linkcopy", "Copy a link to this hero");
    cp.type = "button";
    cp.title = "Copies an address that opens this hero's sheet. The address holds a number, not the name.";
    cp.addEventListener("click", () => heroLinkCopy(h, cp));
    sid.append(cp);
  }
  sheet.append(sid);

  // ---- H20.2 condition and state, with an honest "last seen"
  const conds = el("div", "sconds");
  for (const c of heroConditions(h, fallen, gaps)) {
    const chip = el("span", "scond " + c.cls);
    if (c.ic) chip.append(icon(c.ic, "bmic"));
    chip.append(document.createTextNode(c.text));
    conds.append(chip);
  }
  if (!fallen && last) {
    const a = ago(last.updated_at);
    const stale = TEST === "stale" || !a || a.s > STALE_MIN * 60;
    // H23.2: a per-hero last_seen (ISO string, validated; never a URL/style) says when THIS hero
    // last acted - distinct from the whole-town updated_at, which only says the town reported.
    const ls = typeof h.last_seen === "string" && CHRON_AT_OK.test(h.last_seen) ? ago(h.last_seen) : null;
    if (ls) {
      conds.append(el("span", "sseen" + (stale ? " stale" : ""),
        "Last seen " + ls.text + (stale ? " \u2014 but the town itself last reported " + (a ? a.text : "at an unknown time") + ", so this sheet may be out of date" : "")));
    } else {
      conds.append(el("span", "sseen" + (stale ? " stale" : ""),
        stale ? "Last word from the town " + (a ? a.text : "at an unknown time") + " \u2014 this sheet may be out of date"
              : "As of the town's last word, " + a.text));
      gaps.push("a per-hero 'last seen' time (the sheet can only say when the whole town last reported)");
    }
  }
  if (conds.childNodes.length) sheet.append(conds);

  // ---- fallen: the manner of it, in the town's words
  if (fallen) {
    const doom = el("div", "sdoom");
    const cause = h.killed_by ? String(h.killed_by) : "";
    const day = pickNum(h.day);
    if (cause || (day != null && day > 0)) doom.append(el("p", "sdline", "Taken by " + (cause || "the dark") + (day != null && day > 0 ? ", day " + num(day) : "") + "."));
    if (h.epitaph) doom.append(el("p", "sepi", "\u201c" + String(h.epitaph) + "\u201d"));
    if (doom.childNodes.length) sheet.append(doom);
    else sheet.append(el("p", "empty", "The town wrote no epitaph for this one."));
  } else {
    sheet.append(hpBar(h));
    const mpBar = manaBar(h); if (mpBar) sheet.append(mpBar);
    sheet.append(xpBar(h));
    if (pickNum(h.max_hp, h.hp_max, h.maxhp, h.hpmax) == null) gaps.push("max HP (HP shows as vitality, not a depletion bar)");
    if (pickNum(h.xp_next, h.next_xp, h.xp_to_next, h.to_next) == null) gaps.push("XP to next level");
  }

  // ---- abilities
  const ab = sheetSec("Abilities");
  const stats = el("div", "stats");
  const missingStats = [];
  for (const k of ["str", "dex", "con", "int", "wis", "cha"]) {
    const v = pickNum(s[k]);
    if (v == null) missingStats.push(k.toUpperCase());
    stats.append(sheetCell(k, v != null ? v : "", v != null ? modOf(v) : "", v == null));
  }
  if (missingStats.length) gaps.push("ability scores (" + missingStats.join(", ") + ")");
  ab.append(stats);
  sheet.append(ab);

  // ---- combat
  const cb = sheetSec("Combat");
  const cg = el("div", "stats combat");
  const ac = pickNum(h.ac), hpv = pickNum(h.hp), maxv = pickNum(h.max_hp, h.hp_max, h.maxhp, h.hpmax);
  const th = pickNum(h.to_hit), pf = pickNum(h.prof), ini = pickNum(h.initiative, h.init), spd = pickNum(h.speed);
  cg.append(
    sheetCell("AC", ac, "", ac == null),
    sheetCell("HP", hpv != null ? num(hpv) : "", maxv != null && maxv >= (hpv || 0) ? "of " + num(maxv) : "", hpv == null),
    sheetCell("To hit", th != null ? signed(th) : "", "", th == null),
    sheetCell("Prof.", pf != null ? signed(pf) : "", "", pf == null),
    sheetCell("Initiative", ini != null ? signed(ini) : "", "", ini == null),
    sheetCell("Speed", spd, "", spd == null),
  );
  if (ac == null) gaps.push("armour class");
  if (hpv == null && !fallen) gaps.push("hit points");
  if (th == null) gaps.push("to-hit bonus");
  if (pf == null) gaps.push("proficiency bonus");
  if (ini == null) gaps.push("initiative");
  if (spd == null) gaps.push("speed");
  cb.append(cg);
  const sv = el("dl", "kvlist");
  const svTxt = h.saves ? String(h.saves) : "";
  sv.append(kv("Saves", svTxt ? svTxt : el("span", "gapnote", "not published")));
  if (!svTxt) gaps.push("saving throws");
  // S162 wear and repair: numbers only (pickNum), so nothing here is a snapshot string. 0-100 durability,
  // the fall counter, and the smithy's price to mend both. Missing keys read as "not published".
  if (!fallen) {
    const dw = pickNum(h.dur_weapon), da = pickNum(h.dur_armour), nd = pickNum(h.deaths), rp = pickNum(h.repair);
    const wear = (v) => v == null ? el("span", "gapnote", "not published") : Math.max(0, Math.min(100, Math.round(v))) + "% sound";
    sv.append(kv("Weapon wear", wear(dw)), kv("Armour wear", wear(da)));
    sv.append(kv("Falls", nd == null ? el("span", "gapnote", "not published") : (nd > 0 ? "Fell " + num(nd) + (nd === 1 ? " time" : " times") : "Never fallen")));
    sv.append(kv("Repair price", rp == null ? el("span", "gapnote", "not published") : (rp > 0 ? num(rp) + " gold at the smithy" : "Nothing to mend")));
    if (dw == null && da == null) gaps.push("gear wear and repair price");
  }
  cb.append(sv);
  sheet.append(cb);

  // ---- gear by slot: an empty slot is drawn as an empty slot, never omitted
  const gb = sheetSec("Gear by slot");
  const grid = el("div", "slots");
  const gear = h.gear && typeof h.gear === "object" ? h.gear : (h.equipment && typeof h.equipment === "object" ? h.equipment : {});
  const w = h.weapon, ar = h.armour != null ? h.armour : h.armor;
  const unpubSlots = [];
  for (const [label, key, ic, src] of SHEET_SLOTS) {
    let val = "", known = false;
    if (src === "w") { known = true; val = slotText(w) || slotText(gear[key]); }
    else if (src === "a") { known = true; val = slotText(ar) || slotText(gear[key]); }
    else if (gear[key] !== undefined) { known = true; val = slotText(gear[key]); }
    const cell = el("div", "slot" + (val ? " filled" : " vacant") + (known ? "" : " unpub"));
    const wi = src === "w" ? weaponIcon(val) : ic;
    cell.append(icon(wi || "blade", "sic"));
    const tx = el("div", "stx");
    tx.append(el("span", "sl", label));
    if (val) {
      let line = cap(val);
      if (src === "w" && w && typeof w === "object" && w.dice) line += "  \u00b7  " + w.dice;
      if (src === "a" && ac != null) line += "  \u00b7  AC " + ac;
      tx.append(el("span", "sv", line));
      const eqd = equipDesc(val);
      if (eqd) tx.append(el("span", "sv-desc", eqd));
      cell.title = line + (eqd ? " \u2014 " + eqd : "");
    } else {
      tx.append(el("span", "sv none", known ? (src === "w" ? "Empty \u2014 bare hands" : src === "a" ? "Empty \u2014 no armour" : "Empty") : "\u2014"));
      cell.title = known ? label + " is empty." : "The town does not publish this slot yet.";
      if (!known) unpubSlots.push(label.toLowerCase());
    }
    cell.append(tx);    // H23.3: the slot text block was built but never attached

    // H150: armour art in body slot — icon from page-owned ARMOUR_ICONS whitelist
    if (src === "a" && val) { var aIco = armourIcon(val); if (aIco) cell.append(aIco); }
    // H151: weapon art in weapon slot — icon from page-owned WEAPON_ICONS whitelist
    if (src === "w" && val) { var wIco = weaponArtIcon(val); if (wIco) cell.append(wIco); }
    grid.append(cell);
  }
  if (unpubSlots.length) gaps.push("gear slots (" + unpubSlots.join(", ") + ")");
  gb.append(grid);
  // cosmetics: a dye swatch colour comes from a WHITELISTED class, never an inline style
  // H98: pet display added - pet icon from PET_ICONS whitelist, same el()-only discipline
  if (h.worn || h.dye || h.pet) {
    const cos = el("div", "cosmetics");
    if (h.pet) {
      const petName = ctrlStrip(String(h.pet)).slice(0, 60);
      const pc = el("span", "cositem cospet");
      pc.append(petPic(petName, "cospet-pic"), el("span", "cospet-name", petName));
      cos.append(pc);
    }
    if (h.worn) cos.append(el("span", "cositem", String(h.worn)));
    if (h.dye) {
      const d = String(h.dye).trim();
      const known = /^(black|white|red|blue|green|gold|purple|teal|brown|gr[ae]y)$/i.test(d);
      const chip = el("span", "dyechip" + (known ? " dye-" + d.toLowerCase().replace("gray", "grey") : ""));
      const sw = el("span", "dyeswatch"); sw.setAttribute("aria-hidden", "true");
      chip.append(sw, document.createTextNode(cap(d) + " dye"));
      cos.append(chip);
    }
    gb.append(cos);
  }
  sheet.append(gb);

  // ---- carrying + satchel (living only)
  if (!fallen) {
    const cr = sheetSec("Carrying");
    const carry = el("div", "carry");
    const brew = h.brews ? String(h.brews) : (+h.potions ? `${num(h.potions)} Mending` : "no brews");
    carry.append(carryChip("potion", brew), carryChip("flask", `${num(h.oil)} oil`), carryChip("coin", `${num(h.gold)} gold`));
    cr.append(carry);
    sheet.append(cr);
    // Satchel (H11): appears only when the snapshot carries items to sell; never faked.
    const satchel = satchelBlock(h);
    if (satchel) sheet.append(satchel);
  }

  // ---- the record, then THIS hero's own chronicle (H20.3)
  const rc = sheetSec("Record");
  const rec = el("dl", "kvlist");
  const dp = pickNum(h.deepest), kl = pickNum(h.kills), dl = pickNum(h.delves);
  rec.append(
    kv("Deepest", dp != null && dp > 0 ? "floor " + num(dp) : el("span", "gapnote", dp === 0 ? "never below the town" : "not published")),
    kv("Foes slain", kl != null ? num(kl) : el("span", "gapnote", "not published")),
  );
  if (!fallen) rec.append(kv("Delves", dl != null ? num(dl) : el("span", "gapnote", "not published")), kv("Standing", num(h.standing)));
  rc.append(rec);
  sheet.append(rc);

  const life = sheetSec("Their own chronicle");
  const lines = personalLines(h.name, fallen ? null : h.events);
  if (!lines.length) {
    life.append(el("p", "empty", "No line in the chronicle names them yet. (The hub remembers about two days of it, in this browser.)"));
  } else {
    const ul = el("ul", "plife");
    for (const e of lines) {
      const li = el("li", "pl kind-" + e.key);
      li.append(icon(e.icon, "chipic"));
      li.append(el("span", "pls", e.s));
      if (e.inf) li.append(el("span", "pinf", "inferred from name"));
      const a = e.at ? ago(e.at) : (e.ts ? ago(new Date(e.ts).toISOString()) : null);
      if (a) li.append(el("span", "plw", a.text));
      ul.append(li);
    }
    life.append(ul);
    if (lines.some((e) => e.inf)) life.append(el("p", "plnote", "Lines marked \u201cinferred from name\u201d were matched by this page from the wording; the rest are tagged to this hero by the town."));
    const deaths = lines.filter((e) => e.t === "death").length;
    if (deaths) life.append(el("p", "plnote", deaths === 1 ? "The chronicle records one death." : "The chronicle records " + deaths + " deaths."));
  }
  sheet.append(life);

  // ---- H20.4: what the sheet wanted and the town did not send
  const wanted = ["background / origin", "alignment", "skills and proficiencies", "spells and spell slots", "hit dice", "inventory beyond the satchel"];
  const gp = el("p", "sgaps");
  gp.append(el("b", null, "Not yet sent by the town: "), document.createTextNode(gaps.concat(wanted).join("; ") + "."));
  sheet.append(gp);
  return sheet;
}


// ============================================================ TOWN MAP (H88)
// A bird's-eye plan view of Bellmire at its current tier. The art lane shipped
// 3 tier PNGs (web/icons/map/map_t{1,2,3}_{256,512}.png); this tab picks the one
// that matches the town's economy level and shows all three for comparison.
// C-329 integration: stage names, descriptions, level notes, alt text, hints
// and plan note come from LORE_FROZEN.hub_map_text (page-owned, not snapshot).
// SECURITY: the map file path is built from MAP_TIERS, a page-owned constant array
// of exactly three entries. The town level is a number clamped to 1-3; the index
// is compared against MAP_TIERS.length before use. No snapshot value reaches
// a URL, src, href, style, class, or id. All text through el() (textContent).
// LORE_FROZEN text is page-owned and treated the same as hardcoded strings.
const MAP_TIERS = [
  { file: "icons/map/map_t1_512.png", thumb: "icons/map/map_t1_256.png", name: "Hamlet", range: "1–4" },
  { file: "icons/map/map_t2_512.png", thumb: "icons/map/map_t2_256.png", name: "Village", range: "5–8" },
  { file: "icons/map/map_t3_512.png", thumb: "icons/map/map_t3_256.png", name: "Town",    range: "9–12" },
];
function mapTierIndex(level) {
  // Same mapping as the hour-cry tiers: 1-4 -> 0, 5-8 -> 1, 9-12 -> 2
  if (level == null || !Number.isFinite(+level) || +level < 1) return -1;
  const lv = Math.floor(+level);
  return lv < 5 ? 0 : lv < 9 ? 1 : 2;
}
function renderMap(t) {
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
}

// ============================================================ THE GUILD ROLL
function renderRoll(rows) {
  const nb = $("nRoll"); if (nb) nb.textContent = rows.length ? rows.length : "";
  const note = $("guildRollNote");
  const box = $("rollList");
  box.replaceChildren();
  if (!rows.length) {
    if (note) note.textContent = "";
    box.append(el("li", "empty", ROLL_TEXT.empty || "The roll is empty. Nobody has earned a place yet."));
    return;
  }
  const living = rows.filter((r) => r.alive !== false).length;
  const fallen = rows.length - living;
  if (note) note.textContent = (fallen ? (ROLL_TEXT.count_split || "{n} ranked ({living} living, {fallen} fallen)").replace("{n}", rows.length).replace("{living}", living).replace("{fallen}", fallen) : (ROLL_TEXT.count || "{n} ranked").replace("{n}", rows.length)) + ". " + (ROLL_TEXT.note || "Standing is earned by kills and depth in the scar.");
  rows.forEach((r, i) => {
    const li = el("li", r.alive === false ? "gone" : "");
    li.append(el("span", "pos", i + 1));
    const mid = el("span", "rmid");
    const nm = el("span", "rname");
    if (i < 5) nm.append(coat(nameOf(r), "sm"));
    nm.append(document.createTextNode(nameOf(r)));
    mid.append(nm, el("span", "rrank", (ROLL_TEXT.rank_level || "{rank}, level {level}").replace("{rank}", r.rank).replace("{level}", r.level) + (r.alive === false ? "  \u00b7  " + (ROLL_TEXT.fallen_tag || "fallen") : "")));
    li.append(mid);
    const sc = el("span", "rscore");
    sc.append(el("b", null, num(r.standing)), el("span", "rsub", (ROLL_TEXT.sub || "{kills} kills \u00b7 floor {deepest}").replace("{kills}", num(r.kills)).replace("{deepest}", num(r.deepest))));
    li.append(sc);
    box.append(li);
  });
}

// ============================================================ THE FALLEN (H16: Hall of the Fallen)
// A memorial, not a list. Every field is optional and defended: a missing one is simply
// not drawn (an honest blank) - never "undefined", never a guess. All text goes through
// el()/textContent; the crest is page-owned heraldry chosen by hashing the name (H15).
// The epitaph is whatever the snapshot carries (the town writes it at the hero's death);
// the frozen lore (H12) holds no epitaph set, so there is no parallel list here.
function fallenText(v) {                       // string | {name} | null -> trimmed text or ""
  if (v == null) return "";
  if (typeof v === "object") return v.name != null ? String(v.name).trim() : "";
  return String(v).trim();
}
function fallenRow(label, value, cls) {
  const row = el("div", "gfact" + (cls ? " " + cls : ""));
  row.append(el("span", "gk", label), el("span", "gv", value));
  return row;
}
// S162 / System 33: the corpse-run bags, drawn as skull markers grouped by floor (the hub has no
// tile map, so the floors ARE the map: shallow to deep). Every number goes through pickNum and is
// clamped; every string through ctrlStrip + el(). `open` is only ever true when it is the boolean
// true. Nothing from the snapshot becomes markup, a URL or a style.
function bagLeft(s) {
  if (s == null) return "unknown";
  const m = Math.floor(s / 60);
  if (m < 1) return "under a minute";
  return m >= 60 ? Math.floor(m / 60) + "h " + (m % 60) + "m" : m + " min";
}
function renderBags(raw) {
  const box = $("bagsBox");
  if (!box) return;
  box.replaceChildren();
  if (!Array.isArray(raw)) { box.append(el("p", "empty", BAG_TEXT.unpublished || "Corpse bags: not published yet.")); return; }
  const rows = [];
  for (const b of raw.slice(0, 40)) {
    if (b == null || typeof b !== "object") continue;
    const nz = (v) => { const x = pickNum(v); return x != null && x >= 0 ? Math.min(Math.round(x), 999999999) : null; };
    rows.push({ name: ctrlStrip(nameOf(b)).slice(0, 40) || (BAG_TEXT.unknown_name || "Someone"), floor: nz(b.floor), gold: nz(b.gold), potions: nz(b.potions),
      oil: nz(b.oil), ownerLeft: nz(b.owner_left_s), left: nz(b.left_s), open: b.open === true });
  }
  const head = el("h3", "st-h", (BAG_TEXT.title || "Bags left below") + " ");
  head.append(el("small", null, rows.length ? (rows.length === 1 ? (BAG_TEXT.count_one || "1 bag") : (BAG_TEXT.count_n || "{n} bags").replace("{n}", rows.length)) : ""));
  box.append(head);
  if (!rows.length) { box.append(el("p", "empty", BAG_TEXT.empty || "No one has left a bag in the dark. The floors are clear.")); return; }
  const floors = new Map();
  for (const r of rows) { const k = r.floor == null ? -1 : r.floor; if (!floors.has(k)) floors.set(k, []); floors.get(k).push(r); }
  const list = el("ol", "bagmap");
  for (const k of Array.from(floors.keys()).sort((a, b) => a - b)) {
    const li = el("li", "bagfloor");
    li.append(el("span", "bagfl", k < 0 ? (BAG_TEXT.floor_unknown || "Floor ?") : (BAG_TEXT.floor || "Floor {n}").replace("{n}", num(k))));
    const marks = el("ul", "bagmarks");
    for (const r of floors.get(k)) {
      const m = el("li", "bagmark" + (r.open ? " open" : ""));
      m.append(icon("death", "bagskull"));
      const body = el("span", "bagbody");
      body.append(el("b", null, (BAG_TEXT.bag_of || "{name}\u2019s bag").replace("{name}", r.name)));
      const loot = [];
      if (r.gold) loot.push((BAG_TEXT.gold || "{n} gold").replace("{n}", num(r.gold)));
      if (r.potions) loot.push(r.potions === 1 ? (BAG_TEXT.potion_one || "1 potion") : (BAG_TEXT.potion_n || "{n} potions").replace("{n}", num(r.potions)));
      if (r.oil) loot.push((BAG_TEXT.oil || "{n} oil").replace("{n}", num(r.oil)));
      body.append(el("span", "bagloot", loot.length ? loot.join(" · ") : (BAG_TEXT.nothing || "nothing of note")));
      body.append(el("span", "bagstate", r.open
        ? (r.left != null ? (BAG_TEXT.open_gone || "Open to anyone · gone in {t}").replace("{t}", bagLeft(r.left)) : (BAG_TEXT.open || "Open to anyone"))
        : (r.ownerLeft != null ? (BAG_TEXT.owner_open || "Owner only · open in {t}").replace("{t}", bagLeft(r.ownerLeft)) : (BAG_TEXT.owner_only || "Owner only"))));
      m.append(body);
      marks.append(m);
    }
    li.append(marks);
    list.append(li);
  }
  box.append(list);
}
// H147: fallen memorial icons — src from page-owned FALLEN_ICONS, safe for img.src (security invariant #2)
var FALLEN_ICONS = { empty: "web/icons/fallen/fallen_empty.png", stone: "web/icons/fallen/fallen_stone.png" };
function fallenIcon(key) { var src = FALLEN_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "fallen-icon"; img.width = 22; img.height = 22; return img; }
function renderFallen(fs) {
  $("nFallen").textContent = fs.length ? fs.length : "";
  const box = $("fallenList");
  box.replaceChildren();
  if (!fs.length) { var feIco = fallenIcon("empty"); if (feIco) box.append(feIco); box.append(el("p", "empty", FL_TEXT.empty || "No one has fallen. Yet.")); return; }
  for (let fi = 0; fi < fs.length; fi++) {
    const f = fs[fi];
    if (f == null || typeof f !== "object") continue;
    const g = el("article", "grave");
    g.dataset.fi = String(fi);            // H24: integer the page owns, so the finder can land here
    const head = el("div", "ghead");
    var fsIco = fallenIcon("stone"); if (fsIco) head.append(fsIco);
    head.append(coat(nameOf(f), "md"));
    const who = el("div", "gwho");
    who.append(document.createTextNode(nameOf(f)));
    const klass = f.class ? String(f.class) : "";
    const lvl = Number.isFinite(+f.level) && +f.level > 0 ? (typeof FL_UNITS.level === "string" ? FL_UNITS.level : "level {n}").replace("{n}", num(f.level)) : "";
    const rec = [klass ? (typeof FL_TEXT.class_prefix === "string" ? FL_TEXT.class_prefix : "the {class}").replace("{class}", klass) : "", lvl].filter(Boolean).join(", ");
    if (rec) who.append(el("span", "grec", rec));
    head.append(who);
    g.append(head);
    // their earned title, if they carried one, kept with them on the memorial
    if (f.title) g.append(el("div", "gtitle", String(f.title)));
    if (f.epitaph) g.append(el("div", "gepi", "\u201c" + String(f.epitaph) + "\u201d"));
    const facts = el("div", "gfacts");
    const cause = f.killed_by ? String(f.killed_by) : "";
    const day = +f.day > 0 ? (typeof FL_UNITS.day === "string" ? FL_UNITS.day : "day {n}").replace("{n}", num(f.day)) : "";
    if (cause || day) facts.append(fallenRow(FL_LABELS.taken_by || "Taken by", [cause, day].filter(Boolean).join(", "), "gcause"));
    if (Number.isFinite(+f.deepest) && +f.deepest > 0) facts.append(fallenRow(FL_LABELS.deepest || "Deepest", (typeof FL_UNITS.floor === "string" ? FL_UNITS.floor : "floor {n}").replace("{n}", num(f.deepest))));
    if (Number.isFinite(+f.kills) && +f.kills > 0) facts.append(fallenRow(FL_LABELS.slain || "Slain", +f.kills === 1 ? (FL_UNITS.foe_one || "1 foe") : (typeof FL_UNITS.foe_n === "string" ? FL_UNITS.foe_n : "{n} foes").replace("{n}", num(f.kills))));
    const wep = fallenText(f.weapon), arm = fallenText(f.armour != null ? f.armour : f.armor);
    if (wep || arm) {
      const row = el("div", "gfact gwore");
      row.append(el("span", "gk", FL_LABELS.wore || "Wore"));
      const gv = el("span", "gv");
      if (wep) frag(gv, icon(weaponIcon(wep), "gico"), el("span", null, cap(wep)));
      if (wep && arm) gv.append(el("span", "gsep", " \u00b7 "));
      if (arm) frag(gv, icon("shield", "gico"), el("span", null, cap(arm)));
      row.append(gv);
      facts.append(row);
    }
    if (facts.childNodes.length) g.append(facts);
    // H20: the same character sheet, read from the memorial row; built lazily on first open
    const sd = el("details", "gsheet");
    sd.append(el("summary", null, FL_LABELS.sheet || "Read their sheet"));
    let sbuilt = false;
    sd.addEventListener("toggle", () => { if (sd.open && !sbuilt) { sbuilt = true; sd.append(heroSheet(f, "fallen")); } });
    if (params.get("open") === "all") { sd.open = true; sbuilt = true; sd.append(heroSheet(f, "fallen")); }
    g.append(sd);
    box.append(g);
  }
}

// ============================================================ BANDS BELOW (H10)
// The parties currently delving, read from the snapshot's parties array. The hub
// has room the stream does not, so it shows EVERY active band, not just one. This
// is the viewer side of D46 (which takes the band panel off the stream and puts the
// band into the snapshot). Forward-compatible exactly like the rolls feed and the
// hero HP bars: the section shows an honest empty state until the publisher sends
// p.parties, and invents nothing - no band, no member, no health it was not given.
//
// CONTRACT (pinned for D46, also in docs/HUB_SECURITY.md). p.parties is an array;
// every field optional and defended. Canonical key, then accepted aliases:
//   name    the band's display name          (band, party, title)  - viewer text
//   floor   integer dungeon floor it is on    (depth)
//   members array of per-member objects:
//     name    the hero's name                (who, hero)           - viewer text
//     hp      current hit points             (health)
//     max_hp  max hit points                 (hp_max, maxhp, hpmax)
//     status  ok | fallen | burning | ...     (state, condition)
//     class   the calling, optional          (calling)             - viewer text
// When p.v becomes "2" the publisher carries this (see the version gate above).
// Every string reaches the DOM only through el()/textContent; HP widths are page-
// computed CSSOM numbers, never snapshot text; `status` only ever picks a whitelisted
// icon + CSS class; no field is EVER used as a URL/src/href/style.
const PARTY_MAX = 24, MEMBER_MAX = 12;
// status -> a canonical key. unknown non-empty -> "other" (shown as its own text);
// absent -> "ok" (healthy: no tag, just the bar). fallen/burning carry an icon + class.
const PARTY_STATUS = {
  ok: "ok", alive: "ok", fine: "ok", well: "ok", up: "ok", healthy: "ok", active: "ok", delving: "ok",
  fallen: "fallen", dead: "fallen", down: "fallen", slain: "fallen", ko: "fallen", out: "fallen",
  burning: "burning", afire: "burning", aflame: "burning", ablaze: "burning", ignited: "burning", onfire: "burning",
};
const STATUS_META = {
  fallen:  { label: "fallen",  icon: "death", cls: "st-fallen" },
  burning: { label: "burning", icon: "flame", cls: "st-burning" },
};
function partyMember(m) {
  const rawS = firstStr(m.status, m.state, m.condition).toLowerCase().trim();
  const status = PARTY_STATUS[rawS] || (rawS ? "other" : "ok");
  return {
    name: firstStr(m.name, m.who, m.hero).slice(0, 40),
    hp: pickNum(m.hp, m.health),
    max: pickNum(m.max_hp, m.hp_max, m.maxhp, m.hpmax),
    cls: firstStr(m.class, m.calling).slice(0, 24),
    status: status,
    statusText: status === "other" ? titleCase(rawS).slice(0, 24) : "",
  };
}
function normalizeParties(raw) {
  return arr(raw)
    .filter((p) => p && typeof p === "object")
    .map((p) => ({
      name: firstStr(p.name, p.band, p.party, p.title).slice(0, 60),
      floor: (function () { const v = pickNum(p.floor, p.depth); return v != null && v >= 0 ? Math.round(v) : null; })(),
      miniboss: mbKey(p.miniboss),              // key kept for matching only; NEVER displayed
      minibossName: mbName(p.miniboss_name),    // the player-facing word; the chip shows this or nothing
      members: arr(p.members != null ? p.members : (p.roster != null ? p.roster : p.heroes))
        .filter((m) => m && typeof m === "object")
        .map(partyMember)
        .filter((m) => m.name || m.hp != null)
        .slice(0, MEMBER_MAX),
    }))
    .filter((p) => p.name || p.members.length)
    .slice(0, PARTY_MAX);
}
// a member's HP bar - the same safe pattern as the hero hpBar: a real depletion bar
// when max_hp is published, a flat vitality bar otherwise, the fill a CSSOM number
// (never snapshot text). A fallen member reads empty and grey. Claims nothing it
// was not told.
function memberHpBar(m) {
  const max = n0(m.max), hp = n0(m.hp);
  const fallen = m.status === "fallen";
  const hasMax = max > 0 && max >= hp;
  let ratio = hasMax ? Math.max(0.03, Math.min(1, hp / max)) : 1;
  if (fallen) ratio = 0;
  const grade = fallen ? "gone" : !hasMax ? "flat" : ratio <= 0.25 ? "low" : ratio <= 0.5 ? "mid" : "ok";
  const wrap = el("div", "hpbar " + grade);
  wrap.setAttribute("role", "img");
  wrap.setAttribute("aria-label", fallen ? "Fallen" : hasMax ? "Hit points " + hp + " of " + max : "Hit points " + hp);
  const track = el("div", "hptrack");
  const fill = el("span", "hpfill");
  fill.style.setProperty("--hp", ratio);     // CSSOM number only, never snapshot text
  track.append(fill);
  wrap.append(el("span", "hpk", "HP"), track, el("span", "hpv", fallen ? "\u2014" : hasMax ? num(hp) + " / " + num(max) : num(hp)));
  return wrap;
}
function memberRow(m) {
  const li = el("li", "bmember" + (m.status === "fallen" ? " gone" : "") + (m.status === "burning" ? " burning" : ""));
  const top = el("div", "bmtop");
  const nm = el("span", "bmname");
  nm.append(document.createTextNode(m.name || "(no name)"));        // viewer text: textContent
  if (m.cls) nm.append(el("span", "bmcls", "  \u00b7  " + cap(m.cls)));
  top.append(nm);
  const meta = STATUS_META[m.status];
  if (meta) {
    const tag = el("span", "bmtag " + meta.cls);
    tag.append(icon(meta.icon, "bmic"));                            // whitelisted glyph id
    tag.append(document.createTextNode(meta.label));
    top.append(tag);
  } else if (m.status === "other" && m.statusText) {
    top.append(el("span", "bmtag st-other", m.statusText));         // unknown status: its own name, as text
  }
  li.append(top);
  if (m.hp != null) li.append(memberHpBar(m));
  return li;
}
function partyCard(p) {
  const card = el("div", "bandcard");
  const head = el("div", "bandhead");
  const nm = el("span", "bandname");
  nm.append(document.createTextNode(p.name || "A band"));           // viewer text: textContent
  head.append(nm);
  if (p.floor != null) head.append(el("span", "bandfloor", "Floor " + num(p.floor)));
  if (p.minibossName) head.append(el("span", "bandboss", "Boss fight \u00b7 " + p.minibossName));   // v6: display NAME only, charset-checked, text only; a bare key shows nothing
  const total = p.members.length;
  const fallen = p.members.filter((m) => m.status === "fallen").length;
  if (total) head.append(el("span", "bandmeta",
    total + (total === 1 ? " delver" : " delvers") + (fallen ? "  \u00b7  " + fallen + " fallen" : "")));
  card.append(head);
  const ul = el("ul", "bandmembers");
  if (!p.members.length) ul.append(el("li", "empty", "No members reported for this band."));
  else for (const m of p.members) ul.append(memberRow(m));
  card.append(ul);
  return card;
}
function renderBands(raw) {
  const box = $("bandList");
  if (!box) return;
  const note = $("bandNote"), count = $("bandCount"), nb = $("nBands");
  const parties = normalizeParties(raw);
  box.replaceChildren();
  if (nb) nb.textContent = parties.length ? parties.length : "";
  if (!parties.length) {
    box.append(el("p", "empty", BAND_TEXT.empty || "No bands are delving right now. When a party goes down into the scar it appears here \u2014 every member, with their health and whether they still stand."));
    if (count) count.textContent = "";
    if (note) note.textContent = "";
    return;
  }
  parties.forEach((p, bi) => { const cardEl = partyCard(p); cardEl.dataset.bi = String(bi); box.append(cardEl); });   // H24: integer index
  const heads = parties.reduce((a, p) => a + p.members.length, 0);
  if (count) count.textContent = parties.length === 1 ? (BAND_TEXT.count_one || "1 band") : (BAND_TEXT.count_n || "{n} bands").replace("{n}", parties.length);
  if (note) note.textContent = (BAND_TEXT.note || "{bands} in the scar now, {delvers} in all. The hub shows every active band; the stream no longer has to.")
    .replace("{bands}", (parties.length === 1 ? (BAND_TEXT.count_one || "1 band") : (BAND_TEXT.count_n || "{n} bands").replace("{n}", parties.length)))
    .replace("{delvers}", (heads === 1 ? (BAND_TEXT.delver_one || "1 delver") : (BAND_TEXT.delver_n || "{n} delvers").replace("{n}", heads)));
}

// ============================================================ THE CHRONICLE
// The known kinds get an icon and a nice plural label; any OTHER kind the game
// publishes still gets its own chip (a generic glyph + its own name, Title-cased),
// so a new event type needs no page change. The kind string is sanitised for the
// CSS class and whitelisted for the icon - it is never written to the DOM as
// markup, only as textContent in the chip label and the entry heading.
const CHRON_KINDS = [
  { t: "fight", label: "Fights", one: "Fight" }, { t: "death", label: "Deaths", one: "Death" },
  { t: "raid", label: "Raids", one: "Raid" }, { t: "town", label: "Town", one: "Town" },
  { t: "lore", label: "Lore", one: "Lore" }, { t: "loot", label: "Loot", one: "Loot" },
  { t: "delve", label: "Delves", one: "Delve" },
];
const CHRON_ICON = new Set(CHRON_KINDS.map((k) => k.t));   // kinds that have a drawn glyph
const CHRON_MAX = 50;
let chronOff = new Set();          // kind keys switched OFF
let chronText = "";                // free-text filter
let chronHero = "", chronTopic = "all";   // H21.2 hero + event-kind filters (persisted, page-local)
let chronFocusKeep = 0;            // the moment currently marked (until the viewer changes a filter)
let chronFocusId = null;           // H21.4 a moment id (an integer the page owns) to open on
const chronOpen = new Map();       // H21.1 episode key -> viewer's open/fold choice
let chronHeroSig = "";
let chronData = null;              // the latest raw chronicle (for hover-paused repaints)
let chronHover = false;            // true while the pointer is over the feed
let chronPending = false;          // an auto-refresh arrived while hovering

const titleCase = (s) => String(s).replace(/[_-]+/g, " ").replace(/\b\w/g, (c) => c.toUpperCase());

function chronEntries(raw) {
  return arr(raw)
    .filter((e) => e && typeof e === "object" && typeof e.s === "string" && e.s.trim() !== "")
    .slice(0, CHRON_MAX)
    .map(chronShape);
}
// H26: the town's own tags (D60). Each is validated to a bounded shape before it is stored or drawn:
// `day` a whole number 0..999999, `kind` a bounded identifier, `who` at most 6 names of 40 characters.
// All three are optional; absent or malformed means "untagged" and the page falls back, visibly.
const chronDay = (v) => { const n = typeof v === "number" ? v : (typeof v === "string" && /^\d{1,6}$/.test(v) ? +v : NaN); return Number.isInteger(n) && n >= 0 && n <= 999999 ? n : null; };
const chronKind = (v) => { const k = String(v == null ? "" : v).toLowerCase().trim(); return /^[a-z0-9][a-z0-9_-]{0,23}$/.test(k) ? k : ""; };
const chronWho = (v) => {
  const out = [];
  for (const w of (typeof v === "string" ? [v] : arr(v)).slice(0, 8)) {
    if (typeof w !== "string") continue;
    const n = ctrlStrip(w).slice(0, 40);
    if (n && !out.includes(n)) out.push(n);
  }
  return out.slice(0, 6);
};
function chronShape(e) {
      const rawT = String(e.t == null ? "" : e.t).toLowerCase().trim();
      const t = /^[a-z0-9][a-z0-9 _-]{0,23}$/.test(rawT) ? rawT : "other";   // sane key, else "other"
      const known = CHRON_KINDS.find((k) => k.t === t);
      return { t, known: !!known, label: known ? known.one : (t === "other" ? "Other" : titleCase(t)),
                icon: CHRON_ICON.has(t) ? t : "other",
               key: t.replace(/[^a-z0-9]+/g, "-"),           // for the CSS class only
               s: String(e.s), at: typeof e.at === "string" ? e.at : "",
               day: chronDay(e.day), kd: chronKind(e.kind), who: chronWho(e.who) };
}
// copy the validated tags from a shaped line onto a remembered row (only the ones it has)
function chronCarry(r, e) {
  if (r.day == null && e.day != null) r.day = e.day;
  if (!r.kind && e.kd) r.kind = e.kd;
  if ((!r.who || !r.who.length) && e.who && e.who.length) r.who = e.who.slice();
}

// ---- H14: the chronicle remembers. A small rolling history lives in THIS browser only
// (localStorage; no write path to any server, no fetch). Newest first, hard-capped at
// CHRON_HIST_MAX rows / 48 h / CHRON_HIST_BYTES, oldest dropped first. Everything read
// back is attacker-controlled text that has crossed one storage round-trip, so it is
// re-validated field by field and then shaped by the SAME chronShape + el()/textContent
// path as a live line. Storage may be absent, full or throw: every access is wrapped and
// the page renders fine with the history empty.
const CHRON_HIST_KEY = "bellmire.chron.v1";
const CHRON_HIST_MAX = 300, CHRON_HIST_MS = 48 * 3600000, CHRON_HIST_BYTES = 120000, CHRON_S_CAP = 400;
const CHRON_AT_OK = /^\d{4}-\d\d-\d\dT[0-9:.]{5,16}(Z|[+-]\d\d:\d\d)?$/;
let chronMem = [];                 // remembered rows [{t, s, at, k}], newest first
let chronMemLoaded = false;
const CHRON_SEQ_KEY = "bellmire.chron.seq.v1", CHRON_SEEN_KEY = "bellmire.chron.seen.v1", CHRON_F_KEY = "bellmire.chron.f.v1";
let chronSeq = 0, chronSeenAtLoad = 0;
const histTs = (r) => { const a = Date.parse(r.at); return isFinite(a) ? a : (r.k || 0); };
const histKey = (r) => r.t + "|" + r.s;
function histClean(a) {
  const out = [];
  for (const r of arr(a).slice(0, CHRON_HIST_MAX * 2)) {
    if (!r || typeof r !== "object" || typeof r.s !== "string") continue;
    const s = ctrlStrip(r.s).slice(0, CHRON_S_CAP);
    if (!s) continue;
    const rt = String(r.t == null ? "" : r.t).toLowerCase().trim();
    const at = typeof r.at === "string" && r.at.length <= 40 && CHRON_AT_OK.test(r.at) ? r.at : "";
    const row = { t: /^[a-z0-9][a-z0-9 _-]{0,23}$/.test(rt) ? rt : "other", s, at,
               k: typeof r.k === "number" && isFinite(r.k) ? r.k : Date.now(),
               n: Number.isInteger(r.n) && r.n > 0 && r.n < 2e9 ? r.n : 0 };
    const d = chronDay(r.day), kd = chronKind(r.kind), w = chronWho(r.who);    // H26: re-validated after the storage round trip
    if (d != null) row.day = d;
    if (kd) row.kind = kd;
    if (w.length) row.who = w;
    out.push(row);
  }
  return out;
}
function chronMemEnsure() {
  if (chronMemLoaded) return;
  chronMemLoaded = true;
  try {
    const raw = localStorage.getItem(CHRON_HIST_KEY);
    chronMem = raw && raw.length <= CHRON_HIST_BYTES * 2 ? histClean(JSON.parse(raw)) : [];
  } catch (e) { chronMem = []; }
  try { chronSeq = Math.max(0, parseInt(localStorage.getItem(CHRON_SEQ_KEY), 10) || 0); } catch (e) { chronSeq = 0; }
  for (const r of chronMem) if (r.n > chronSeq) chronSeq = r.n;
  try { const v = parseInt(localStorage.getItem(CHRON_SEEN_KEY), 10); chronSeenAtLoad = isFinite(v) && v > 0 && v <= Date.now() ? v : 0; } catch (e) { chronSeenAtLoad = 0; }
  const away = parseFloat(params.get("away"));      // local check: pretend the last look was N hours ago
  if (isFinite(away) && away >= 0.5 && away <= 72) chronSeenAtLoad = Date.now() - away * 3600000;
  chronFiltLoad();
}
// fold the live entries into the history, prune, cap, persist.
function chronRemember(live) {
  chronMemEnsure();
  const now = Date.now(), by = new Map();
  for (const r of chronMem) { if (!r.n) r.n = ++chronSeq; if (!by.has(histKey(r))) by.set(histKey(r), r); }
  for (const e of live) {
    const r = { t: e.t, s: ctrlStrip(e.s).slice(0, CHRON_S_CAP), at: CHRON_AT_OK.test(e.at) ? e.at : "", k: now };
    if (!r.s) continue;
    chronCarry(r, e);
    const old = by.get(histKey(r));
    if (old) { if (!old.at && r.at) old.at = r.at; chronCarry(old, e); } else { r.n = ++chronSeq; by.set(histKey(r), r); }
  }
  let rows = [...by.values()].filter((r) => histTs(r) >= now - CHRON_HIST_MS)
    .sort((a, b) => histTs(b) - histTs(a)).slice(0, CHRON_HIST_MAX);
  let json = "";
  try {
    json = JSON.stringify(rows);
    while (json.length > CHRON_HIST_BYTES && rows.length) { rows.pop(); json = JSON.stringify(rows); }
  } catch (e) { rows = []; }
  chronMem = rows;
  try { localStorage.setItem(CHRON_HIST_KEY, json || "[]"); } catch (e) { /* full or blocked: carry on in memory */ }
  try { localStorage.setItem(CHRON_SEQ_KEY, String(chronSeq)); } catch (e) {}
}
// the town's own voice for a day divider
function dayVoice(ts) {
  const d0 = new Date(); d0.setHours(0, 0, 0, 0);
  const d = new Date(ts); d.setHours(0, 0, 0, 0);
  const n = Math.round((d0 - d) / 86400000);
  return n <= 0 ? "Earlier today, by the bells" : n === 1 ? "Yesterday, as the town tells it" : "Two days gone, and not forgotten";
}

// ---- H21: the campaign journal. Episodes, filters, "while you were away", moment links.
// Everything below is page-local: state lives in this browser's localStorage under
// page-owned keys, every read is re-validated, and the only text that reaches the DOM
// from the snapshot or the history is the chronicle line / a hero name, via el() only.
// A moment link is "#moment-<n>" where n is an integer the PAGE assigned to a remembered
// line - no snapshot string is ever written into a URL, src, href or style.
const CHRON_DISASTER = /disaster|\bfire\b|burn|drought|famine|sickness|plague|hurricane|tornado|earthquake|meteor|scarstorm|flood|blight|volcano|cold ?snap/i;
const CHRON_FESTIVAL = /festival|\bfair\b|harvest|feast|celebrat|revel|tournament|carnival/i;
// H26: a topic prefers the town's own `kind` tag when a line has one; only an untagged line is
// matched by its wording (the old guess), and the Event filter says how many lines that was.
const topicOf = (k, label, kinds, guess) => ({ k, label, kinds, test: (e) => (e.kd ? kinds.includes(e.kd) : guess(e)) });
const CHRON_TOPICS = [
  { k: "all", label: "Every kind of event", kinds: [], test: () => true },
  topicOf("raid", "Raids", ["raid"], (e) => e.t === "raid" || /\braid|bandit|siege/i.test(e.s)),
  topicOf("disaster", "Disasters", ["disaster", "hunger"], (e) => CHRON_DISASTER.test(e.s)),
  topicOf("festival", "Festivals", ["festival"], (e) => CHRON_FESTIVAL.test(e.s)),
  topicOf("death", "Deaths", ["death"], (e) => e.t === "death"),
  topicOf("delve", "Delves", ["delve"], (e) => e.t === "delve"),
  topicOf("find", "Finds", ["find"], (e) => e.t === "loot"),
  topicOf("growth", "Town growth", ["growth"], (e) => e.t === "town" || /grows into|town level|\bbuilt\b|raised/i.test(e.s)),
  topicOf("town", "Town life", ["day", "treasury", "caravan", "arrival", "watch", "rally"], (e) => e.t === "town"),
];
// H26.2: does this line belong to this hero (key lower-cased)? 1 = the town's own `who` tag says so,
// 2 = inferred by the page from the name in the wording (only for a line with no `who`), 0 = no.
function heroMatch(e, key) {
  if (!key) return 1;
  if (e.who && e.who.length) return e.who.some((n) => n.toLowerCase() === key) ? 1 : 0;
  return namesIn(e.s, key) ? 2 : 0;
}
function chronFiltLoad() {
  try {
    const raw = localStorage.getItem(CHRON_F_KEY);
    if (!raw || raw.length > 4000) return;
    const f = JSON.parse(raw);
    if (!f || typeof f !== "object") return;
    chronHero = typeof f.h === "string" ? ctrlStrip(f.h).slice(0, 40) : "";
    chronTopic = CHRON_TOPICS.some((x) => x.k === f.t) ? f.t : "all";
    chronOff = new Set(arr(f.o).filter((k) => typeof k === "string" && /^[a-z0-9][a-z0-9 _-]{0,23}$/.test(k)).slice(0, 24));
  } catch (e) { /* unreadable: start unfiltered */ }
}
function chronFiltSave() {
  try { localStorage.setItem(CHRON_F_KEY, JSON.stringify({ h: chronHero, t: chronTopic, o: [...chronOff] })); } catch (e) {}
}
const CHRON_EP_GAP = 90 * 60000, CHRON_EP_SPAN = 6 * 3600000, CHRON_AWAY_MIN = 30 * 60000;
const plural = (n, one, many) => num(n) + " " + (n === 1 ? one : many);
// a one-line sense of a stretch, built only from page-owned words and counts
function chronSense(items) {
  const c = {}; let dis = 0, fes = 0;
  for (const e of items) { c[e.t] = (c[e.t] || 0) + 1; if (CHRON_DISASTER.test(e.s)) dis++; if (CHRON_FESTIVAL.test(e.s)) fes++; }
  const lead = c.death ? "A hard stretch" : dis ? "Trouble in the town" : c.raid ? "Steel at the gate" : fes ? "Merrymaking" : c.delve ? "Delvers in the dark" : c.town ? "The town changed" : "A quiet stretch";
  const parts = [];
  if (c.death) parts.push(plural(c.death, "death", "deaths"));
  if (c.raid) parts.push(plural(c.raid, "raid", "raids"));
  if (c.delve) parts.push(plural(c.delve, "delve", "delves"));
  if (c.town) parts.push(plural(c.town, "town report", "town reports"));
  if (dis) parts.push(plural(dis, "disaster line", "disaster lines"));
  if (fes) parts.push(plural(fes, "festival line", "festival lines"));
  return lead + (parts.length ? " - " + parts.join(", ") : "") + ".";
}
function chronRange(a, b) {   // a newest, b oldest
  const tm = (ts) => { try { return new Date(ts).toLocaleTimeString("en", { hour: "2-digit", minute: "2-digit" }); } catch (e) { return ""; } };
  const x = tm(b), y = tm(a);
  return x === y ? x : x + " \u2013 " + y;
}
function chronGapText(ms) {
  const m = Math.round(ms / 60000);
  if (m < 90) return plural(m, "minute", "minutes");
  const h = Math.round(m / 60);
  return h < 36 ? "about " + plural(h, "hour", "hours") : "about " + plural(Math.round(h / 24), "day", "days");
}
// ---- H21.3 while you were away
let chronAway = null, chronAwayDone = false, chronAwayDismissed = false, chronHiddenAt = 0;
function chronScore(e) {
  let s = e.t === "death" ? 5 : e.t === "raid" ? 4 : e.t === "town" ? 3 : e.t === "delve" ? 2 : 1;
  if (CHRON_DISASTER.test(e.s)) s += 3;
  if (CHRON_FESTIVAL.test(e.s)) s += 2;
  return s;
}
function chronAwayCompute(liveCount) {
  chronAwayDone = true;
  chronAway = null;
  const seen = chronSeenAtLoad, now = Date.now();
  if (!seen || now - seen < CHRON_AWAY_MIN) return;
  const rows = chronMem.map((r) => Object.assign(chronShape(r), { ts: histTs(r) }));
  const fresh = rows.filter((e) => e.ts > seen);
  const oldestMem = rows.length ? Math.min.apply(null, rows.map((e) => e.ts)) : now;
  const incomplete = now - seen > CHRON_HIST_MS
    || (liveCount >= CHRON_MAX && oldestMem > seen)
    || (rows.length >= CHRON_HIST_MAX && oldestMem > seen);
  chronAway = { gap: now - seen, fresh, incomplete };
}
function paintAway() {
  const box = $("chronAway");
  if (!box) return;
  box.replaceChildren();
  const a = chronAway;
  if (!a || chronAwayDismissed) { box.classList.add("hide"); return; }
  box.classList.remove("hide");
  const head = el("div", "away-head");
  head.append(el("strong", null, "While you were away"), el("span", "away-gap", chronGapText(a.gap) + " since you last looked"));
  const dis = el("button", "chip clear", "Dismiss");
  dis.type = "button";
  dis.addEventListener("click", () => { chronAwayDismissed = true; paintAway(); });
  head.append(dis);
  box.append(head);
  if (!a.fresh.length) {
    box.append(el("p", "away-sum", "Nothing new has been written since you last looked."));
  } else {
    const c = {};
    for (const e of a.fresh) c[e.t] = (c[e.t] || 0) + 1;
    const parts = [];
    if (c.death) parts.push(plural(c.death, "death", "deaths"));
    if (c.raid) parts.push(plural(c.raid, "raid", "raids"));
    if (c.delve) parts.push(plural(c.delve, "delve", "delves"));
    if (c.town) parts.push(plural(c.town, "town report", "town reports"));
    const top = a.fresh.map((e) => ({ e, s: chronScore(e) })).sort((x, y) => y.s - x.s || y.e.ts - x.e.ts).slice(0, 5)
      .sort((x, y) => y.e.ts - x.e.ts).map((x) => x.e);
    box.append(el("p", "away-sum", plural(a.fresh.length, "line", "lines") + " written" + (parts.length ? " - " + parts.join(", ") : "") +
      (a.fresh.length > top.length ? ". The ones that matter most:" : ".")));
    const ul = el("ul", "away-list");
    for (const e of top) {
      const li = el("li");
      const ag = ago(e.at);
      if (ag) li.append(el("span", "away-t", ag.text));
      li.append(document.createTextNode(e.s));      // viewer text: text node only
      ul.append(li);
    }
    box.append(ul);
  }
  box.append(el("p", "away-note", a.incomplete
    ? "The town reports only its latest " + CHRON_MAX + " lines and this browser keeps about two days, so part of that gap may be missing - this is a summary of what is here, not a full record."
    : "This is what the town's latest report and this browser's memory hold."));
}
function chronMarkSeen(force) {
  try { if (force || document.visibilityState !== "hidden") localStorage.setItem(CHRON_SEEN_KEY, String(Date.now())); } catch (e) {}
}
document.addEventListener("visibilitychange", () => {
  if (!chronAwayDone) return;
  if (document.visibilityState === "hidden") { chronHiddenAt = Date.now(); chronMarkSeen(true); return; }
  if (chronHiddenAt && Date.now() - chronHiddenAt >= CHRON_AWAY_MIN) {   // came back to a long-hidden tab
    chronSeenAtLoad = chronHiddenAt; chronAwayDone = false; chronAwayDismissed = false; chronAway = null;
  }
  chronHiddenAt = 0;
});
window.addEventListener("pagehide", () => { if (chronAwayDone) chronMarkSeen(true); });
// ---- H28 a hero you can point at
// "#hero-<n>" opens that hero's sheet. n is an integer: FNV-1a (32-bit) of the lower-cased
// name, computed by THIS page. The fragment is the only thing read from the URL, it must match
// the strict pattern below, and n is only ever COMPARED to the same number computed for each
// hero in the snapshot - never a selector, URL, src, href, style or markup. A hostile name just
// yields a number. No match -> the roster and a constant message; nothing is fetched or written.
function heroAddr(name) {
  const key = String(name == null ? "" : name).toLowerCase();
  let a = 2166136261;
  for (let i = 0; i < key.length; i++) { a ^= key.charCodeAt(i); a = Math.imul(a, 16777619) >>> 0; }
  return a >>> 0;
}
function heroLinkFrom() {
  const m = /^hero-(\d{1,10})$/.exec(String(location.hash || "").replace(/^#/, ""));
  if (!m) return /^hero-/.test(String(location.hash || "").replace(/^#/, "")) ? 4294967296 : -1;   // a malformed hero address matches nobody
  const n = +m[1];
  return n <= 4294967295 ? n : 4294967296;
}
let heroLinkHandled = -1;
function applyHeroLink(p, force) {
  const n = heroLinkFrom();
  const note = $("heroLinkNote");
  if (n < 0) { heroLinkHandled = -1; if (note) { note.classList.add("hide"); note.textContent = ""; } return; }
  if (!force && n === heroLinkHandled) return;            // the 60 s refresh must not re-land the viewer
  if (!p || typeof p !== "object") return;                // no report yet: try again when one arrives
  heroLinkHandled = n;
  const hs = arr(p.heroes);
  const idx = hs.findIndex((h) => { const nm = nameOf(h); return nm && heroAddr(nm) === n; });
  setActiveTab("heroes");
  if (idx < 0) {
    if (note) { note.textContent = "That hero is not on tonight\u2019s roll."; note.classList.remove("hide"); }
    return;
  }
  if (note) { note.classList.add("hide"); note.textContent = ""; }
  heroFilter = ""; const f = $("find"); if (f) f.value = "";
  heroShown = Math.max(heroShown, Math.ceil((idx + 2) / HERO_PAGE) * HERO_PAGE);
  renderHeroes(hs);
  const want = nameOf(hs[idx]);
  const card = [...$("heroList").querySelectorAll("details.hero")].find((d) => (d.querySelector(".hname") || {}).textContent === want);
  if (card) { card.open = true; finderLand(card); }
}
window.addEventListener("hashchange", () => { try { applyHeroLink(welcomeP, true); } catch (e) {} });
function heroLinkCopy(h, btn) {
  const nm = nameOf(h);
  const label = "Copy a link to this hero";
  const flash = (m) => { btn.textContent = m; setTimeout(() => { btn.textContent = label; }, 2000); };
  if (!nm) { flash("No link for this hero"); return; }
  const url = location.href.replace(/[#?].*$/, "") + "#hero-" + heroAddr(nm);
  try { history.replaceState(null, "", "#hero-" + heroAddr(nm)); heroLinkHandled = heroAddr(nm); } catch (e) {}
  try { navigator.clipboard.writeText(url).then(() => flash("Link copied"), () => flash("Link is in the address bar")); } catch (e) { flash("Link is in the address bar"); }
}
// ---- H21.4 a moment you can point at
function momentLink(n, btn) {
  const flash = (m) => { btn.textContent = m; setTimeout(() => { btn.textContent = "Link"; }, 1800); };
  try { history.replaceState(null, "", "#moment-" + (n | 0)); } catch (e) {}
  try { navigator.clipboard.writeText(location.href).then(() => flash("Copied"), () => flash("In address bar")); } catch (e) { flash("In address bar"); }
}
// ---- H21.2 the tool row (hero + event selects). Names come from the snapshot roster and are
// written as option text via el(); the select's own value is only ever COMPARED, never rendered.
function chronToolsSync() {
  const sel = $("chronHero"), top = $("chronTopic"), clr = $("chronClear");
  if (top) top.value = chronTopic;
  if (sel) {
    const p = sheetPayload(), names = new Set();
    if (p) for (const h of arr(p.heroes).concat(arr(p.fallen))) { const n = cleanName(nameOf(h)); if (n) names.add(n); }
    if (chronHero) names.add(chronHero);
    const list = [...names].sort((a, b) => a.localeCompare(b)).slice(0, 400);
    const sig = chronHero + "\u0001" + list.join("\u0001");
    if (sig !== chronHeroSig) {              // leave an open dropdown alone when nothing changed
      chronHeroSig = sig;
      sel.replaceChildren();
      const all = el("option", null, "Every hero"); all.value = ""; sel.append(all);
      for (const n of list) { const o = el("option", null, n); o.value = n; sel.append(o); }
    }
    sel.value = chronHero;
  }
  if (clr) clr.classList.toggle("hide", !(chronHero || chronTopic !== "all" || chronOff.size || chronText.trim()));
}

// store the latest data and repaint. An AUTO refresh (from the 60 s poll) is held
// back while the viewer is reading the feed (pointer over it), so a busy moment
// does not reshuffle lines under them; the held update is applied when they leave.
// A user action (chip, search, clear) always paints at once.
function renderChronicle(raw, opts) {
  if (raw !== undefined) {
    chronData = raw;
    if (Array.isArray(raw)) {
      const le = chronEntries(raw);
      chronRemember(le);
      if (!chronAwayDone) chronAwayCompute(le.length);
      chronMarkSeen(false);
    }
  }
  const auto = opts && opts.auto;
  if (auto && chronHover && $("chronList").childElementCount) { chronPending = true; return; }
  chronPending = false;
  paintChronicle();
}

function paintChronicle() {
  const raw = chronData;
  const chips = $("chronChips"), list = $("chronList"), note = $("chronNote"), find = $("chronFind"), tools = $("chronTools");
  chips.replaceChildren();
  list.replaceChildren();
  const hasData = Array.isArray(raw);
  if (find) find.classList.toggle("hide", !hasData);
  if (tools) tools.classList.toggle("hide", !hasData);
  paintAway();
  if (!hasData) {
    note.textContent = "The chronicle will appear here once the town reports it.";
    note.className = "note quiet";
    { const nb = $("nChron"); if (nb) nb.textContent = ""; }
    return;
  }
  chronMemEnsure();
  if (chronFocusId != null) {     // a moment link: show everything so the line can be found
    chronHero = ""; chronTopic = "all"; chronOff = new Set(); chronText = ""; if (find) find.value = "";
  }
  chronToolsSync();
  const live = chronEntries(raw);
  const idByKey = new Map(chronMem.map((r) => [histKey(r), r.n]));
  const liveKeys = new Set(live.map(histKey));
  const now = Date.now();
  for (const e of live) { const t = Date.parse(e.at); e.ts = isFinite(t) ? t : now; e.n = idByKey.get(histKey(e)) || 0; }
  const rem = chronMem.filter((r) => !liveKeys.has(histKey(r)))
    .map((r) => Object.assign(chronShape(r), { rem: true, ts: histTs(r), n: r.n || 0 }));
  const entries = live.concat(rem).sort((x, y) => y.ts - x.ts);
  { const nb = $("nChron"); if (nb) nb.textContent = entries.length ? entries.length : ""; }
  if (!entries.length) {
    note.textContent = "Nothing has been written in the chronicle yet.";
    note.className = "note quiet";
    { const nb = $("nChron"); if (nb) nb.textContent = ""; }
    return;
  }

  // one chip per kind actually present: known kinds first (canonical order), then
  // any novel kinds the game published, alphabetically.
  const seen = new Map();   // key -> {key, label, icon, count}
  for (const e of entries) {
    const g = seen.get(e.t) || { t: e.t, key: e.key, icon: e.icon, label: e.known ? CHRON_KINDS.find((k) => k.t === e.t).label : e.label, count: 0 };
    g.count++; seen.set(e.t, g);
  }
  const order = CHRON_KINDS.filter((k) => seen.has(k.t)).map((k) => seen.get(k.t))
    .concat([...seen.values()].filter((g) => !CHRON_ICON.has(g.t)).sort((a, b) => a.label.localeCompare(b.label)));
  for (const g of order) {
    const on = !chronOff.has(g.t);
    const c = el("button", "chip kind-" + g.key + (on ? " on" : ""));
    c.type = "button";
    c.setAttribute("aria-pressed", on ? "true" : "false");
    c.append(icon(g.icon, "chipic"), document.createTextNode(g.label), el("span", "cnt", g.count));
    c.addEventListener("click", () => { if (chronOff.has(g.t)) chronOff.delete(g.t); else chronOff.add(g.t); chronFiltSave(); paintChronicle(); });
    chips.append(c);
  }
  if (chronOff.size) {
    const clear = el("button", "chip clear", "Show all kinds");
    clear.type = "button";
    clear.addEventListener("click", () => { chronOff.clear(); chronFiltSave(); paintChronicle(); });
    chips.append(clear);
  }

  const q = chronText.trim().toLowerCase();
  const hkey = chronHero.trim().toLowerCase();
  const topic = CHRON_TOPICS.find((x) => x.k === chronTopic) || CHRON_TOPICS[0];
  const pass = (e) => !chronOff.has(e.t) && (!q || e.s.toLowerCase().includes(q)) && heroMatch(e, hkey) > 0 && topic.test(e);
  const anyFilter = !!(q || hkey || chronOff.size || chronTopic !== "all");
  const shownAll = entries.filter(pass);
  if (!shownAll.length) {
    note.className = "note quiet";
    note.textContent = q ? "No entries match \u201c" + q + "\u201d" + (chronOff.size ? " in the kinds shown." : ".")
      : (hkey || chronTopic !== "all") ? "Nothing in the journal matches that hero and event."
      : "Every kind is switched off - tap a chip to bring the chronicle back.";
    return;
  }

  // ---- H26.1 days, not stretches: a line that carries the town's own `day` is grouped by it; a line
  // without one (a v=3-era payload, an untagged row) falls back to the H21 wall-clock heuristic,
  // and every group says which basis it is on.
  const eps = [];
  for (const e of entries) {
    const cur = eps[eps.length - 1];
    if (e.day != null) {
      if (cur && cur.day === e.day) { cur.items.push(e); cur.last = e.ts; }
      else eps.push({ day: e.day, first: e.ts, last: e.ts, items: [e] });
    } else if (cur && cur.day == null && cur.last - e.ts <= CHRON_EP_GAP && cur.first - e.ts <= CHRON_EP_SPAN) { cur.items.push(e); cur.last = e.ts; }
    else eps.push({ day: null, first: e.ts, last: e.ts, items: [e] });
  }
  let drawn = 0, sawEarlier = false, dayGroups = 0, clockGroups = 0;
  for (const ep of eps) {
    const items = ep.items.filter(pass);
    if (!items.length) continue;
    const hasLive = ep.items.some((e) => !e.rem);
    const key = (ep.day != null ? "d" + ep.day + "-" : "e") + ep.last;
    if (ep.day != null) dayGroups++; else clockGroups++;
    const focusIn = chronFocusId != null && ep.items.some((e) => e.n === chronFocusId);
    const dflt = drawn === 0 || anyFilter;     // the newest stretch (or any filter hit) is open; older ones fold
    let open = focusIn ? true : (chronOpen.has(key) ? chronOpen.get(key) : dflt);
    if (!hasLive && !sawEarlier) { sawEarlier = true; list.append(el("li", "cdiv cdiv-earlier", "Earlier")); }
    const li = el("li", "cep" + (open ? " open" : ""));
    const hid = "cep-" + drawn;
    const head = el("button", "cep-head");
    head.type = "button";
    head.setAttribute("aria-expanded", open ? "true" : "false");
    head.setAttribute("aria-controls", hid);
    const fresh = drawn === 0 && now - ep.first < CHRON_EP_GAP;
    const title = ep.day != null ? "Day " + num(ep.day) + (fresh ? " \u2013 now, as the town tells it" : "")
      : fresh ? "Now, as the town tells it" : dayVoice(ep.first);
    head.append(el("span", "cep-title", title),
      el("span", "cep-when", chronRange(ep.first, ep.last) + " \u00b7 " + plural(items.length, "line", "lines")),
      el("span", "cep-basis", ep.day != null ? "Grouped by the town\u2019s own day." : "No town day on these lines - grouped by gaps in this browser\u2019s clock, a guess."),
      el("span", "cep-sense", chronSense(items)));
    const body = el("ol", "cep-list");
    body.id = hid;
    body.hidden = !open;
    head.addEventListener("click", () => {
      open = !open;
      chronOpen.set(key, open);
      li.classList.toggle("open", open);
      head.setAttribute("aria-expanded", open ? "true" : "false");
      body.hidden = !open;
    });
    drawn++;
    li.append(head, body);
    for (const e of items) {
      const row = el("li", "centry kind-" + e.key + (e.rem ? " remembered" : "") + (e.n && e.n === chronFocusKeep ? " focus" : ""));
      if (e.n) row.id = "moment-" + e.n;           // an integer the page assigned
      const badge = el("span", "cbadge");
      badge.setAttribute("aria-hidden", "true");
      badge.append(icon(e.icon));                 // whitelisted glyph id
      row.append(badge);
      const cb = el("div", "cbody");
      const ch = el("div", "chead");
      ch.append(el("span", "ckind", e.label));    // textContent; a novel kind shows its own name, escaped
      if (e.who && e.who.length) ch.append(el("span", "cwho", e.who.join(", ")));   // the town's `who` tag, textContent
      if (hkey && heroMatch(e, hkey) === 2) {
        const inf = el("span", "cinf", "inferred from name");
        inf.title = "This line carries no hero tag from the town; the page matched the name in its wording.";
        ch.append(inf);
      }
      const a = ago(e.at);
      if (a) {
        const time = el("time", "cwhen", a.text);
        time.dateTime = e.at;
        time.title = when(e.at);
        ch.append(time);
      }
      if (e.n) {
        const lk = el("button", "cmoment", "Link");
        lk.type = "button";
        lk.title = "Link to this moment (opens on this line in a browser that remembers it)";
        lk.setAttribute("aria-label", "Copy a link to this moment");
        lk.addEventListener("click", () => momentLink(e.n, lk));
        ch.append(lk);
      }
      cb.append(ch, el("p", "cline", e.s));       // viewer text: textContent
      row.append(cb);
      body.append(row);
    }
    list.append(li);
  }
  note.className = "note";
  note.textContent = (shownAll.length === entries.length
    ? entries.length + (entries.length === 1 ? " entry" : " entries")
    : "Showing " + shownAll.length + " of " + entries.length) + ", newest first, in " +
    (clockGroups === 0 ? plural(drawn, "day", "days") + " by the town\u2019s own calendar"
      : dayGroups === 0 ? plural(drawn, "stretch", "stretches") + " guessed from gaps in the clock (these lines carry no town day)"
      : plural(dayGroups, "town day", "town days") + " and " + plural(clockGroups, "clock-guessed stretch", "clock-guessed stretches")) +
    (drawn > 1 ? " - tap one to fold or open it." : ".");
  {
    const extra = [];
    if (chronTopic !== "all") {
      const noKind = entries.filter((e) => !e.kd).length, shownNoKind = shownAll.filter((e) => !e.kd).length;
      extra.push(noKind ? plural(noKind, "line", "lines") + " in the journal carry no kind from the town and could not be classified; " +
        (shownNoKind ? (shownNoKind === 1 ? "1 of them was" : num(shownNoKind) + " of them were") + " matched by wording." : "none was matched by wording.")
        : "Every line carries the town\u2019s own kind.");
    }
    if (hkey) {
      const inferred = shownAll.filter((e) => heroMatch(e, hkey) === 2).length;
      extra.push(inferred ? plural(inferred, "line is", "lines are") + " inferred from the hero\u2019s name" + (shownAll.length > inferred ? "; the other " + (shownAll.length - inferred) + " are tagged to them by the town." : ".")
        : "Every line shown is tagged to this hero by the town.");
    }
    if (extra.length) note.textContent += " " + extra.join(" ");
  }
  if (chronFocusId != null) {
    const target = document.getElementById("moment-" + chronFocusId);   // id built from an integer we own
    chronFocusId = null;
    if (target) { chronFocusKeep = +target.id.slice(7) || 0; target.classList.add("focus"); try { target.scrollIntoView({ block: "center" }); } catch (e) {} }
    else { note.className = "note quiet"; note.textContent = "That moment is no longer in this browser's memory - it keeps only about two days of the chronicle."; }
  }
}

// ============================================================ COMMANDS
const FALLBACK_CMDS = { order: ["enlist", "hero", "delve", "help"], commands: {
  enlist: { args: "[class] [people]", short: "Raise your hero: a calling and a people, either order.", example: "!enlist knight dwarf" },
  hero: { short: "Your hero's sheet.", example: "!hero" },
  delve: { short: "Go down into the scar with your hero.", example: "!delve" },
  help: { args: "[command]", short: "The command list; !help <command> for one in detail.", example: "!help forge" } } };

// H114: command-to-group map (client-side; server group field wins if present).
const CMD_GROUPS = { enlist:"hero",hero:"hero",rank:"hero",catchup:"hero",reroll:"hero",respec:"hero",paths:"hero",specialize:"hero",
  party:"party",muster:"party",solo:"party",
  delve:"quests",errand:"quests",
  inventory:"gear",weapon:"gear",armour:"gear",forge:"gear",armoury:"gear",brew:"gear",repair:"gear",oil:"gear",wear:"gear",dye:"gear",satchel:"gear",upgrade:"gear",
  look:"town",town:"town",bestiary:"town",miniboss:"town",guild:"town",rep:"town",memorial:"town",hub:"town",festival:"town",checkin:"town",daily:"town",room:"town",caravan:"town",
  bank:"gold",store:"gold",take:"gold",fish:"gold",dice:"gold",patrons:"gold",
  help:"other",deepest:"other",deadliest:"other",richest:"other" };

function renderCommands(c) {
  const isFallback = !(c && c.commands && Object.keys(c.commands).length);
  const src = isFallback ? FALLBACK_CMDS : c;
  const cs = src.commands;
  const order = arr(src.order).filter((k) => cs[k]).concat(Object.keys(cs).filter((k) => !arr(src.order).includes(k)));
  const box = $("cmdList");
  box.replaceChildren();
  // Intro line
  const introEl = $("cmdIntro");
  if (introEl) introEl.textContent = CMD_TEXT.intro || "";
  // Search setup
  const searchEl = $("cmdSearch");
  if (searchEl) {
    searchEl.placeholder = CMD_TEXT.search_hint || CMD_TEXT.search_label || "Find a command";
    searchEl.setAttribute("aria-label", CMD_TEXT.search_label || "Find a command");
    if (isFallback) { searchEl.hidden = true; } else { searchEl.hidden = false; }
  }
  // Count
  const count = order.length;
  { const nb = $("nCmds"); if (nb) nb.textContent = count ? count : ""; }
  const hdr = $("cmdHdr");
  if (hdr) hdr.textContent = count === 1 ? (CMD_TEXT.count_one || "1 command") : (CMD_TEXT.count_n || "{n} commands").replace("{n}", String(count));
  // "No results" element
  const noneEl = $("cmdNone");
  if (noneEl) { noneEl.hidden = true; noneEl.textContent = CMD_TEXT.search_none || "No command matches that."; }
  // Fallback note
  if (isFallback && CMD_TEXT.fallback_note) {
    box.append(el("div", "cmd-note", CMD_TEXT.fallback_note));
  }
  // "New here?" tip
  if (!isFallback && CMD_TEXT.new_title) {
    const tip = el("div", "cmd-tip");
    tip.append(el("strong", null, CMD_TEXT.new_title));
    if (CMD_TEXT.new_line) tip.append(document.createTextNode(" " + CMD_TEXT.new_line));
    box.append(tip);
  }
  // Build grouped command list
  const groupOrder = ["hero","party","quests","gear","town","gold","other"];
  const groupLabels = { hero: CMD_TEXT.group_hero || "Hero", party: CMD_TEXT.group_party || "Party",
    quests: CMD_TEXT.group_quests || "Quests", gear: CMD_TEXT.group_gear || "Gear and shop",
    town: CMD_TEXT.group_town || "Town", gold: CMD_TEXT.group_gold || "Gold and bank",
    other: CMD_TEXT.group_other || "Other" };
  const useGroups = !isFallback && count > 6;
  const grouped = {};
  for (const g of groupOrder) grouped[g] = [];
  for (const k of order) { const gk = (cs[k] && cs[k].group) || CMD_GROUPS[k] || "other"; grouped[gk] ? grouped[gk].push(k) : (grouped.other.push(k)); }
  for (const g of groupOrder) {
    if (!grouped[g].length) continue;
    if (useGroups) box.append(el("h3", "cmd-group", groupLabels[g] || g));
    for (const k of grouped[g]) {
      const d = cs[k] || {};
      const det = el("details", "cmd");
      det.setAttribute("data-cmd", k);
      const ariaLabel = (CMD_TEXT.aria_cmd || "{cmd}").replace("{cmd}", "!" + k);
      det.setAttribute("aria-label", ariaLabel);
      const sum = el("summary");
      sum.append(el("span", "cname", "!" + k));
      if (d.args) sum.append(el("span", "cargs", d.args));
      sum.append(el("span", "cshort", d.short || d.what || ""));
      det.append(sum);
      const body = el("div", "cbody2");
      if (d.what && d.what !== d.short) body.append(el("div", null, d.what));
      if (d.cost) { const r = el("div"); r.append(el("b", null, "Cost: "), document.createTextNode(String(d.cost))); body.append(r); }
      if (d.needs_hero) body.append(el("div", "cmd-dim", CMD_TEXT.need_hero || "Needs a living hero."));
      if (arr(d.aliases).length) {
        const al = el("div", null, "Also: ");
        d.aliases.forEach((a, i) => { if (i) al.append(document.createTextNode(" ")); al.append(el("code", null, "!" + a)); });
        body.append(al);
      }
      if (d.example) {
        const r = el("div", "cmd-ex");
        r.append(document.createTextNode((CMD_TEXT.example_label || "Try") + ": "), el("code", null, d.example));
        const cb = el("button", "cmd-copy", CMD_TEXT.copy || "Copy");
        cb.type = "button";
        cb.addEventListener("click", function() {
          if (navigator.clipboard && navigator.clipboard.writeText) {
            navigator.clipboard.writeText(d.example).then(function() {
              cb.textContent = CMD_TEXT.copied || "Copied.";
              setTimeout(function() { cb.textContent = CMD_TEXT.copy || "Copy"; }, 1400);
            }, function() { cb.textContent = CMD_TEXT.copy_failed || "Could not copy."; setTimeout(function() { cb.textContent = CMD_TEXT.copy || "Copy"; }, 2000); });
          }
        });
        r.append(cb);
        body.append(r);
      }
      det.append(body);
      box.append(det);
    }
  }
  // Search handler (attach once)
  if (searchEl && !searchEl._cmdBound) {
    searchEl._cmdBound = true;
    searchEl.addEventListener("input", function() {
      const q = searchEl.value.trim().toLowerCase();
      let vis = 0;
      box.querySelectorAll(".cmd").forEach(function(d) {
        const show = !q || (d.getAttribute("data-cmd") || "").includes(q) || (d.textContent || "").toLowerCase().includes(q);
        d.hidden = !show;
        if (show) vis++;
      });
      if (hdr) hdr.textContent = vis === 1 ? (CMD_TEXT.count_one || "1 command") : (CMD_TEXT.count_n || "{n} commands").replace("{n}", String(vis));
      if (noneEl) noneEl.hidden = vis > 0;
      box.querySelectorAll(".cmd-group").forEach(function(gh) {
        let next = gh.nextElementSibling, anyVis = false;
        while (next && !next.classList.contains("cmd-group")) {
          if (next.classList.contains("cmd") && !next.hidden) anyVis = true;
          next = next.nextElementSibling;
        }
        gh.hidden = !anyVis;
      });
    });
  }
  // Re-apply filter if search has text
  if (searchEl && searchEl.value.trim()) { searchEl.dispatchEvent(new Event("input")); }
}
// ============================================================ THE DIE
// A true CSS 3D icosahedron. The value is chosen first (crypto.getRandomValues
// with rejection sampling so all twenty faces are equally likely), then the die
// is thrown, tumbles, and settles with the rolled face square to the camera -
// it lands on the number the page reports, never near it. No network, no tie to
// the game's dice. Honours prefers-reduced-motion. Research: web/NOTES.md.

// The face geometry is generated by web/tools/gen_d20.py (committed) so it can be
// rebuilt and checked rather than trusted. D20_FACES: [value, the 16-value
// matrix3d that turns that face to the camera].
// ---- BEGIN generated by web/tools/gen_d20.py - do not hand-edit ----
const D20_FACES = [

  [1, [0.0,-0.35682,-0.93417,0,0.0,0.93417,-0.35682,0,1.0,0.0,0.0,0,0,0,0,1]],
  [2, [0.0,0.35682,-0.93417,0,0.0,0.93417,0.35682,0,1.0,-0.0,0.0,0,0,0,0,1]],
  [3, [0.30902,-0.75576,-0.57735,0,-0.80902,0.11026,-0.57735,0,0.5,0.6455,-0.57735,0,0,0,0,1]],
  [4, [0.30902,0.75576,-0.57735,0,0.80902,0.11026,0.57735,0,0.5,-0.6455,-0.57735,0,0,0,0,1]],
  [5, [0.80902,-0.46709,-0.35682,0,-0.5,-0.86603,0.0,0,-0.30902,0.17841,-0.93417,0,0,0,0,1]],
  [6, [0.30902,0.75576,-0.57735,0,-0.80902,-0.11026,-0.57735,0,-0.5,0.6455,0.57735,0,0,0,0,1]],
  [7, [0.30902,-0.75576,-0.57735,0,0.80902,-0.11026,0.57735,0,-0.5,-0.6455,0.57735,0,0,0,0,1]],
  [8, [0.80902,0.46709,-0.35682,0,-0.5,0.86603,0.0,0,0.30902,0.17841,0.93417,0,0,0,0,1]],
  [9, [0.5,0.86603,0.0,0,0.30902,-0.17841,-0.93417,0,-0.80902,0.46709,-0.35682,0,0,0,0,1]],
  [10, [0.5,-0.86603,0.0,0,0.30902,0.17841,-0.93417,0,0.80902,0.46709,0.35682,0,0,0,0,1]],
  [11, [0.5,-0.86603,0.0,0,-0.30902,-0.17841,0.93417,0,-0.80902,-0.46709,-0.35682,0,0,0,0,1]],
  [12, [0.5,0.86603,0.0,0,-0.30902,0.17841,0.93417,0,0.80902,-0.46709,0.35682,0,0,0,0,1]],
  [13, [0.0,0.93417,0.35682,0,1.0,-0.0,0.0,0,0.0,0.35682,-0.93417,0,0,0,0,1]],
  [14, [0.5,-0.6455,0.57735,0,-0.30902,-0.75576,-0.57735,0,0.80902,0.11026,-0.57735,0,0,0,0,1]],
  [16, [0.0,-0.93417,0.35682,0,1.0,0.0,0.0,0,0.0,0.35682,0.93417,0,0,0,0,1]],
  [17, [0.5,0.6455,0.57735,0,-0.30902,0.75576,-0.57735,0,-0.80902,0.11026,0.57735,0,0,0,0,1]],
  [15, [0.5,0.6455,0.57735,0,0.30902,-0.75576,0.57735,0,0.80902,-0.11026,-0.57735,0,0,0,0,1]],
  [18, [0.5,-0.6455,0.57735,0,0.30902,0.75576,0.57735,0,-0.80902,-0.11026,0.57735,0,0,0,0,1]],
  [19, [0.30902,0.17841,0.93417,0,0.80902,0.46709,-0.35682,0,-0.5,0.86603,0.0,0,0,0,0,1]],
  [20, [0.30902,-0.17841,0.93417,0,-0.80902,0.46709,0.35682,0,-0.5,-0.86603,0.0,0,0,0,0,1]],
];
// ---- END generated ----

function rollD20() {
  const b = new Uint8Array(1);
  for (let i = 0; i < 64; i++) {
    crypto.getRandomValues(b);
    if (b[0] < 240) return (b[0] % 20) + 1;      // 240 = 12 x 20, so 1..20 are equally likely
  }
  crypto.getRandomValues(b);
  return (b[0] % 20) + 1;
}

// build the twenty triangular faces once, each carrying its number
function buildDie() {
  const cage = $("d20cage");
  if (!cage || cage.childElementCount) return;
  // each face's placement is carried by its .fN class in style.css (generated by
  // the same tool); here we only attach its number. No inline transform needed.
  D20_FACES.forEach(([value], idx) => {
    const face = el("span", "d20face f" + idx);
    face.append(el("span", "pip", value));
    cage.append(face);
  });
}

// the resting rotation that brings a given value's face to the camera
function restFor(value) {
  const found = D20_FACES.find(([v]) => v === value);
  return found ? found[1] : D20_FACES[0][1];
}

const D20_HIST = 10;
let d20hist = [];
let d20busy = false;
let d20spins = 0;

function d20Verdict(v) {
  if (v === 20) return "A natural twenty. The hall roars.";
  if (v === 1) return "A one. The hall goes quiet.";
  if (v >= 15) return "A strong roll.";
  if (v >= 8) return "A fair roll.";
  return "A poor roll.";
}

function paintHist() {
  const box = $("d20hist");
  box.replaceChildren();
  if (!d20hist.length) { box.append(el("li", "empty", "Nothing rolled yet.")); return; }
  for (const v of d20hist) box.append(el("li", "hroll" + (v === 20 ? " crit" : v === 1 ? " crat" : ""), v));
}


function setUpDie() {
  const btn = $("d20"), cage = $("d20cage"), say = $("d20result");
  if (!btn || !cage) return;
  buildDie();
  const calm = matchMedia("(prefers-reduced-motion: reduce)").matches;

  // settle on 20 at rest, before the first roll, so the die reads as a die
  cage.style.transform = "matrix3d(" + restFor(20).join(",") + ")";
  paintHist();

  btn.addEventListener("click", () => {
    if (d20busy) return;
    d20busy = true;
    const value = rollD20();
    btn.classList.remove("crit", "crat", "land");
    say.textContent = "Rolling…";

    const settle = () => {
      d20spins += 2;
      const base = "matrix3d(" + restFor(value).join(",") + ")";
      cage.style.transform = calm ? base
        : `rotateX(${d20spins * 360}deg) rotateY(${d20spins * 360}deg) ${base}`;
    };

    if (calm) {
      settle();
      finish();
    } else {
      btn.classList.add("rolling");
      // let the tumble run, then settle onto the face and flourish
      setTimeout(() => {
        btn.classList.remove("rolling");
        settle();
        setTimeout(finish, 650);                   // matches the settle transition
      }, 520);
    }

    function finish() {
      btn.classList.add("land");
      btn.classList.toggle("crit", value === 20);
      btn.classList.toggle("crat", value === 1);
      say.textContent = value + " · " + d20Verdict(value);
      d20hist.unshift(value);
      if (d20hist.length > D20_HIST) d20hist.length = D20_HIST;
      paintHist();
      d20busy = false;
    }
  });
}
setUpDie();

// ---------------------------------------------------------------- the town's rolls (H9)
// The d20 is resolved IN THE GAME: a viewer spends channel points or bits, the game
// rolls and applies the outcome (T5). The result rides the 60 s snapshot as p.rolls
// (newest first) and shows here. This page only DISPLAYS it - it never initiates or
// submits a roll, so the hub stays read-only (docs/HUB_SECURITY.md). Forward-
// compatible, exactly like the hero HP/XP bars: the section lights up the day the
// publisher sends the field and shows an honest empty state until then. It invents
// no roll and never derives an outcome from the number.
//
// CONTRACT (also in web/NOTES.md). Each entry is an object; every field optional and
// defended. Canonical key, then accepted aliases:
//   n      1..20, the face rolled     (roll, d20, face, value)
//   by     the roller's display name  (who, name, viewer)      - viewer text
//   what   what was attempted         (title, proposition, action) - viewer text
//   tier   outcome band: crit|good|mixed|bad|fumble (aliases in TIER_ALIAS)
//   result the plain-language outcome (s, text, line)          - viewer text
//   cost   what was spent, e.g. "500 channel points" (spent)
//   at     ISO timestamp              (time)
// Every string reaches the DOM only through el()/textContent; `tier` only ever picks
// a whitelisted CSS class; no field is ever used as a URL/src/href/style.
const ROLL_FEED_MAX = 30;
const TIER = {
  crit:   { label: "Triumph" },
  good:   { label: "It goes well" },
  mixed:  { label: "A mixed result" },
  bad:    { label: "It goes badly" },
  fumble: { label: "A fumble" },
};
const TIER_ALIAS = {
  crit: "crit", critical: "crit", triumph: "crit", nat20: "crit",
  good: "good", success: "good", great: "good", pass: "good", win: "good",
  mixed: "mixed", partial: "mixed", neutral: "mixed",
  bad: "bad", fail: "bad", failure: "bad", backfire: "bad", loss: "bad",
  fumble: "fumble", botch: "fumble", disaster: "fumble", nat1: "fumble",
};
function rollFaceOf(r) {
  const v = pickNum(r.n, r.roll, r.d20, r.face, r.value);
  return (v != null && v >= 1 && v <= 20) ? Math.round(v) : null;
}
function rollTierOf(r) {
  const raw = String(r.tier ?? r.band ?? r.result_tier ?? "").toLowerCase().trim();
  return TIER_ALIAS[raw] || null;          // unknown or absent -> no tier claimed
}
function firstStr(...vals) { for (const v of vals) if (v != null && String(v).trim() !== "") return String(v); return ""; }

function normalizeRolls(raw, cap) {
  return arr(raw)
    .filter((r) => r && typeof r === "object")
    .map((r) => ({
      face: rollFaceOf(r),
      by: firstStr(r.by, r.who, r.name, r.viewer).slice(0, 40),
      what: firstStr(r.what, r.title, r.proposition, r.action).slice(0, 180),
      result: firstStr(r.result, r.s, r.text, r.line).slice(0, 400),
      cost: firstStr(r.cost, r.spent).slice(0, 60),
      tier: rollTierOf(r),
      at: typeof r.at === "string" ? r.at : (typeof r.time === "string" ? r.time : ""),
    }))
    .filter((r) => r.face != null || r.result || r.what)   // drop entries with nothing to show
    .slice(0, cap || ROLL_FEED_MAX);   // cap AFTER dropping empties, so a padded publisher array still fills the feed
}

// throw the die to a KNOWN value and settle on that face. Used by the town-roll
// display (H9); it never chooses the value and never contacts anything. A standalone
// twin of the viewer-tap animation, sharing the d20busy guard so the two never fight.
function throwDie(value, done) {
  const btn = $("d20"), cage = $("d20cage");
  if (!btn || !cage) { if (done) done(); return; }
  d20busy = true;
  btn.classList.remove("crit", "crat", "land");
  const calm = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const settle = () => {
    d20spins += 2;
    const base = "matrix3d(" + restFor(value).join(",") + ")";
    cage.style.transform = calm ? base
      : `rotateX(${d20spins * 360}deg) rotateY(${d20spins * 360}deg) ${base}`;
  };
  const finish = () => {
    btn.classList.add("land");
    btn.classList.toggle("crit", value === 20);
    btn.classList.toggle("crat", value === 1);
    d20busy = false;
    if (done) done();
  };
  if (calm) { settle(); finish(); }
  else {
    btn.classList.add("rolling");
    setTimeout(() => { btn.classList.remove("rolling"); settle(); setTimeout(finish, 650); }, 520);
  }
}

let lastRollKey = null;      // internal only (never written to the DOM): detects a new top roll
function rollKey(r) { return JSON.stringify([r.at, r.by, r.face, r.result]); }

// one entry in the rolls feed. Mirrors a chronicle row: a die-face badge, a head
// (who / what / tier / when) and the plain-language outcome line.
function rollEntry(r) {
  const kind = rollKind(r);
  const li = el("li", "rentry" + (r.tier ? " tier-" + r.tier : "")
    + (kind === "crit" ? " crit" : kind === "fumble" ? " crat" : ""));
  const face = el("span", "rface");
  face.setAttribute("aria-hidden", "true");
  face.append(el("span", "rfacen", r.face != null ? r.face : "\u00b7"));
  li.append(face);
  const body = el("div", "rbody");
  const head = el("div", "rhead");
  head.append(el("span", "rby", r.by || "A viewer"));          // viewer text: textContent
  if (r.what) head.append(el("span", "rwhat", r.what));
  if (r.tier) head.append(el("span", "rtier rt-" + r.tier, TIER[r.tier].label));  // whitelisted class
  const a = ago(r.at);
  if (a) { const time = el("time", "rwhen", a.text); time.dateTime = r.at; time.title = when(r.at); head.append(time); }
  body.append(head);
  if (r.cost) body.append(el("span", "rcost", r.cost));
  if (r.result) body.append(el("p", "rline", r.result));
  li.append(body);
  return li;
}

// announce the latest town roll on the shared die. On first sight, a busy die, or
// reduced motion, it just settles to the face; a genuinely new roll tumbles to it.
function announceTownRoll(r, first) {
  const say = $("d20result"), cage = $("d20cage"), btn = $("d20");
  const calm = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const setText = () => {
    if (!say) return;
    say.replaceChildren();
    say.append(el("b", null, String(r.face)));
    say.append(document.createTextNode(" \u00b7 " + (r.by ? r.by + "\u2019s roll for the town" : "the town\u2019s roll")));
    if (r.tier) { say.append(document.createTextNode(" \u2014 ")); say.append(el("span", "rt rt-" + r.tier, TIER[r.tier].label)); }
  };
  if (first || d20busy || calm) {
    if (cage && !d20busy) cage.style.transform = "matrix3d(" + restFor(r.face).join(",") + ")";
    if (btn && !d20busy) { btn.classList.remove("rolling"); btn.classList.toggle("crit", r.face === 20); btn.classList.toggle("crat", r.face === 1); }
    setText();
  } else {
    if (say) say.textContent = "The town rolls\u2026";
    throwDie(r.face, setText);
  }
}

// ---- H27: Tales of the Die. The night's rolls are kept the way H14 keeps the Chronicle:
// per-browser, newest first, capped, day-divided. localStorage key `bellmire.rolls.v1`.
// Stored rows are re-validated on every read (storage is attacker-reachable text that has
// been through one round trip) and reach the DOM only through rollEntry() -> el()/textContent.
// A crit is the 20 (or, face unknown, tier "crit"); a fumble is the 1 (or tier "fumble").
// Nothing here writes to a network, a URL or a selector.
const ROLL_HIST_KEY = "bellmire.rolls.v1";
const ROLL_HIST_MAX = 100, ROLL_HIST_MS = 48 * 3600000, ROLL_HIST_BYTES = 60000;
let rollMem = [], rollMemLoaded = false;
function rollKind(r) {
  if (r.face === 20 || (r.face == null && r.tier === "crit")) return "crit";
  if (r.face === 1 || (r.face == null && r.tier === "fumble")) return "fumble";
  return "";
}
const rollTs = (r) => { const a = Date.parse(r.at); return isFinite(a) ? a : (r.k || 0); };
function rollsClean(a) {
  const out = [];
  for (const r of arr(a).slice(0, ROLL_HIST_MAX * 2)) {
    if (!r || typeof r !== "object") continue;
    const n = normalizeRolls([r], 1)[0];
    if (!n) continue;
    n.by = ctrlStrip(n.by); n.what = ctrlStrip(n.what); n.result = ctrlStrip(n.result); n.cost = ctrlStrip(n.cost);
    n.at = typeof n.at === "string" && n.at.length <= 40 && CHRON_AT_OK.test(n.at) ? n.at : "";
    n.k = typeof r.k === "number" && isFinite(r.k) && r.k > 0 && r.k <= Date.now() + 60000 ? r.k : Date.now();
    out.push(n);
  }
  return out;
}
function rollMemEnsure() {
  if (rollMemLoaded) return;
  rollMemLoaded = true;
  try {
    const raw = localStorage.getItem(ROLL_HIST_KEY);
    rollMem = raw && raw.length <= ROLL_HIST_BYTES * 2 ? rollsClean(JSON.parse(raw)) : [];
  } catch (e) { rollMem = []; }
}
// fold the live rolls into the history; prune by age, count and bytes; persist. Returns the rows.
function rollsRemember(live) {
  rollMemEnsure();
  const now = Date.now(), old = new Map();
  for (const r of rollMem) if (!old.has(rollKey(r))) old.set(rollKey(r), r);
  const seen = new Set(), fresh = [];
  for (const r0 of rollsClean(live)) {
    const key = rollKey(r0);
    if (seen.has(key)) continue;
    seen.add(key);
    const prev = old.get(key);
    fresh.push(prev ? Object.assign(r0, { k: prev.k }) : Object.assign(r0, { k: now }));
  }
  const rest = rollMem.filter((r) => !seen.has(rollKey(r)));
  let rows = fresh.concat(rest).filter((r) => rollTs(r) >= now - ROLL_HIST_MS)
    .sort((a, b) => rollTs(b) - rollTs(a)).slice(0, ROLL_HIST_MAX);
  let json = "";
  try {
    json = JSON.stringify(rows);
    while (json.length > ROLL_HIST_BYTES && rows.length) { rows.pop(); json = JSON.stringify(rows); }
  } catch (e) { rows = []; }
  rollMem = rows;
  try { localStorage.setItem(ROLL_HIST_KEY, json || "[]"); } catch (e) { /* full or blocked: carry on in memory */ }
  return rows;
}

function renderRolls(raw) {
  const feed = $("rollFeed"), note = $("rollNote"), tally = $("rollTally");
  if (!feed || !note) return;
  const live = normalizeRolls(raw);
  let rows = [];
  try { rows = rollsRemember(raw); } catch (e) { rows = live; }   // storage trouble never costs the live feed
  if (!rows.length && live.length) rows = live;
  feed.replaceChildren();
  if (tally) tally.replaceChildren();
  if (!rows.length) {
    lastRollKey = null;     // so the next real roll animates fresh
    note.className = "note quiet";
    note.textContent = "No rolls yet tonight. When a viewer spends channel points or bits to roll the die for the town — to pass a law, set off an event or raise a building — the roll and how it turns out will be kept here.";
    return;
  }
  let crits = 0, fumbles = 0, day = null;
  for (const r of rows) {
    const k = rollKind(r);
    if (k === "crit") crits++; else if (k === "fumble") fumbles++;
    const ts = rollTs(r), d = new Date(ts); d.setHours(0, 0, 0, 0);
    if (day !== d.getTime()) { day = d.getTime(); feed.append(el("li", "rdiv", dayVoice(ts))); }
    feed.append(rollEntry(r));
  }
  if (tally) {
    const chip = (cls, n, label) => { const c = el("span", "rtally " + cls); c.append(el("b", null, String(n)), document.createTextNode(" " + label)); return c; };
    tally.append(chip("rtally-crit", crits, crits === 1 ? "crit" : "crits"), chip("rtally-fumble", fumbles, fumbles === 1 ? "fumble" : "fumbles"));
  }
  note.className = "note";
  const liveBit = live.length ? " The die above shows the latest." : " The town has sent no rolls just now; these are the ones this browser remembers.";
  note.textContent = rows.length + (rows.length === 1 ? " roll" : " rolls") + " kept, newest first." + liveBit;
  const top = live[0];
  if (top) {
    const key = rollKey(top);
    if (key !== lastRollKey) {
      const first = lastRollKey === null;
      lastRollKey = key;
      if (top.face != null) announceTownRoll(top, first);
    }
  } else lastRollKey = null;
}

// ---------------------------------------------------------------- problem state
function showProblem(msg) {
  const box = $("nothing");
  if (box) {
    box.classList.remove("hide");
    box.replaceChildren();
    box.append(el("h2", null, "This page needs an update"), el("p", null, msg));
  }
  for (const id of SECTIONS.concat(["commands"])) { const e = $(id); if (e && id !== "dice") e.classList.add("hide"); }
  const st = $("status");
  if (st) { st.className = "status bad"; st.textContent = "Showing nothing rather than guessing."; }
}

// ---------------------------------------------------------------- Guild chat (H8)
// Twitch chat, NATIVELY - no iframe. The old embed (H5) was broken for any viewer
// whose browser blocks third-party cookies (Brave, Safari, strict Chrome - most of
// them now): Twitch's page inside the frame could never keep its login, so the
// input stayed dead. Mr. E hit this live on Brave, Nov 12. So the hub now speaks
// Twitch's own chat protocol (IRC over WebSocket) itself:
//   READ - anonymously, for everyone, no login and no cookies at all.
//   SEND - with the viewer's own sign-in token (H6), whose grant now carries the
//          two chat scopes. The message goes to Twitch; still nothing to OUR backend.
// Opt-in is kept: nothing contacts Twitch until the viewer opens the chat.
// SECURITY (docs/HUB_SECURITY.md, H8): every incoming line is attacker-controlled
// viewer text and reaches the DOM only through el()/textContent. No wire value is
// ever used as a URL, style, selector or markup; name colours are a fixed page
// palette chosen by hash. Outgoing text strips CR/LF and control characters so a
// message can never smuggle an IRC command. The socket host is a hard-coded
// constant. Messages render as plain text - no emote images, by design.
const TWITCH_CHANNEL = "jestsayin96";          // Mr. E's channel - a constant, never a runtime value
const TW_IRC = "wss://irc-ws.chat.twitch.tv:443";   // constant; never from any runtime value
const CHAT_MAX = 150;                               // lines kept on screen
let chatWS = null, chatTries = 0, chatTimer = null, chatOpened = false, chatLastSend = 0;

function ctrlStrip(s) { return String(s ?? "").replace(/[\u0000-\u001f\u007f]/g, " ").trim(); }
function chatStatus(text, cls) {
  const st = $("chatStatus"); if (!st) return;
  st.className = "chatstatus" + (cls ? " " + cls : "");
  st.textContent = text;                            // page-authored or stripped wire text; textContent regardless
}
function chatColor(name) {                          // fixed palette by hash - never a wire colour value
  let h = 0; for (const c of String(name)) h = (h * 31 + c.codePointAt(0)) >>> 0;
  return "cc" + (h % 6);
}
function chatLine(name, text, cls, mid, user) {
  const list = $("chatList"); if (!list) return;
  const li = el("li", "cl" + (cls ? " " + cls : ""));
  // data-* values are inert attribute text (never parsed as markup); lookups below
  // iterate and compare strings - no selector is ever built from wire data.
  if (mid) li.dataset.mid = mid;
  // moderation (CLEARCHAT) names the LOGIN, so that - not the display-name - is the match key
  if (user) li.dataset.user = String(user).toLowerCase();
  if (name) li.append(el("b", "cn " + chatColor(name), name));
  li.append(el("span", "ct", text));
  const pinned = list.scrollHeight - list.scrollTop - list.clientHeight < 48;
  list.append(li);
  while (list.childElementCount > CHAT_MAX) list.firstElementChild.remove();
  if (pinned) list.scrollTop = list.scrollHeight;
}
function parseIrcTags(s) {
  const out = {};
  for (const kv of s.split(";")) {
    const eq = kv.indexOf("="); if (eq === -1) { out[kv] = ""; continue; }
    out[kv.slice(0, eq)] = kv.slice(eq + 1).replace(/\\(.)/g, (_, c) =>
      c === "s" ? " " : c === "n" ? "\n" : c === "r" ? "\r" : c === ":" ? ";" : c);
  }
  return out;
}
function chatHandle(raw) {
  if (raw.startsWith("PING")) { if (chatWS && chatWS.readyState === 1) chatWS.send("PONG :tmi.twitch.tv"); return; }
  let rest = raw, tags = {};
  if (rest.startsWith("@")) { const sp = rest.indexOf(" "); if (sp === -1) return; tags = parseIrcTags(rest.slice(1, sp)); rest = rest.slice(sp + 1); }
  let prefix = "";
  if (rest.startsWith(":")) { const sp = rest.indexOf(" "); if (sp === -1) return; prefix = rest.slice(1, sp); rest = rest.slice(sp + 1); }
  const sp = rest.indexOf(" ");
  const cmd = sp === -1 ? rest : rest.slice(0, sp);
  const paramsRaw = sp === -1 ? "" : rest.slice(sp + 1);
  let trailing = "";
  if (paramsRaw.startsWith(":")) trailing = paramsRaw.slice(1);
  else { const c = paramsRaw.indexOf(" :"); if (c !== -1) trailing = paramsRaw.slice(c + 2); }
  const nick = prefix.split("!")[0];
  if (cmd === "PRIVMSG") {
    const action = /^\u0001ACTION (.*)\u0001$/.exec(trailing);     // "/me does a thing"
    const text = ctrlStrip(action ? action[1] : trailing);
    const name = ctrlStrip(tags["display-name"] || nick) || "someone";
    if (text) chatLine(name, text, action ? "sys" : "", ctrlStrip(tags.id || ""), nick);
  } else if (cmd === "NOTICE") {
    const t = ctrlStrip(trailing); if (t) chatLine("", t, "sys");   // e.g. "You are sending messages too quickly"
  } else if (cmd === "USERNOTICE") {
    const sm = ctrlStrip(tags["system-msg"] || ""); if (sm) chatLine("", sm, "sys");
  } else if (cmd === "CLEARCHAT") {
    const list = $("chatList"); if (!list) return;
    const who = ctrlStrip(trailing).toLowerCase();
    if (who) { for (const li of [...list.children]) if (li.dataset.user === who) li.remove(); }
    else list.replaceChildren();
  } else if (cmd === "CLEARMSG") {
    const id = ctrlStrip(tags["target-msg-id"] || ""); const list = $("chatList");
    if (id && list) for (const li of [...list.children]) if (li.dataset.mid === id) li.remove();
  } else if (cmd === "RECONNECT") { chatConnect(); }
}
function chatInputState() {
  const inp = $("chatInput"), btn = $("chatSend"); if (!inp || !btn) return;
  const authed = !!(twToken && twLogin);
  const up = chatWS && chatWS.readyState === 1;
  inp.disabled = btn.disabled = !(authed && up);
  inp.placeholder = authed ? (up ? "Say something to the town…" : "Connecting…")
                           : "Sign in with Twitch (under Heroes) to talk — reading needs nothing.";
}
function chatConnect() {
  if (MOCK === "chat") return;                       // the mock feeds chatHandle directly
  if (chatWS) { try { chatWS.onclose = null; chatWS.close(); } catch (e) {} chatWS = null; }
  const authed = !!(twToken && twLogin);
  let ws;
  try { ws = new WebSocket(TW_IRC); } catch (e) { chatRetry(); return; }
  chatWS = ws;
  chatStatus("Reaching the guild hall…");
  ws.onopen = () => {
    chatTries = 0;
    ws.send("CAP REQ :twitch.tv/tags twitch.tv/commands");
    if (authed) { ws.send("PASS oauth:" + twToken); ws.send("NICK " + twLogin); }
    else ws.send("NICK justinfan" + (10000 + Math.floor(Math.random() * 80000)));
    ws.send("JOIN #" + TWITCH_CHANNEL);
    chatStatus(authed ? "In the hall as " + twLogin + "." : "Reading the channel's chat. Sign in under Heroes to talk.", authed ? "ok" : "");
    chatInputState();
  };
  ws.onmessage = (ev) => { for (const line of String(ev.data).split("\r\n")) if (line) chatHandle(line); };
  ws.onclose = () => { chatWS = null; chatInputState(); chatRetry(); };
}
function chatRetry() {
  if (!chatOpened) return;
  clearTimeout(chatTimer);
  const wait = Math.min(30000, 2000 * Math.pow(2, Math.min(chatTries++, 4)));
  chatStatus("Chat lost its footing — trying again shortly.", "bad");
  chatTimer = setTimeout(chatConnect, wait);
}
function chatSend() {
  const inp = $("chatInput"); if (!inp) return;
  const text = ctrlStrip(inp.value).slice(0, 450);   // CR/LF stripped: no IRC command smuggling
  if (!text) return;
  if (!(twToken && twLogin)) { chatStatus("Sign in with Twitch (under Heroes) to talk here.", "warn"); return; }
  if (!chatWS || chatWS.readyState !== 1) { chatStatus("Not connected just now — one moment.", "warn"); return; }
  const now = Date.now();
  if (now - chatLastSend < 1200) { chatStatus("Easy — one message a breath.", "warn"); return; }
  chatLastSend = now;
  chatWS.send("PRIVMSG #" + TWITCH_CHANNEL + " :" + text);
  chatLine(twLogin, text, "me", "", twLogin);        // Twitch does not echo your own line back
  inp.value = "";
}
function openGuildChat() {
  if (chatOpened) return;
  chatOpened = true;
  const btn = $("chatLoad"); if (btn) btn.classList.add("hide");
  const panel = $("chatPanel"); if (panel) panel.classList.remove("hide");
  if (MOCK === "chat") {                             // local check: the hostile name must render as text
    const H = "<img src=x onerror=alert(1)>";
    const Htag = H.replace(/ /g, "\\s");          // IRCv3 tag escaping, as the real wire would carry it
    chatHandle("@id=m1;display-name=Brum :brum!brum@brum.tmi.twitch.tv PRIVMSG #" + TWITCH_CHANNEL + " :A health to the guild!");
    chatHandle("@id=m2;display-name=" + Htag + " :evil!evil@evil.tmi.twitch.tv PRIVMSG #" + TWITCH_CHANNEL + " :" + H);
    chatHandle(":tmi.twitch.tv NOTICE #" + TWITCH_CHANNEL + " :A notice from the hall, rendered as text.");
    chatStatus("Mock chat — nothing is connected.", "");
    chatInputState();
    return;
  }
  chatConnect();
}
(function () {
  const btn = $("chatLoad"); if (btn) btn.addEventListener("click", openGuildChat);
  const send = $("chatSend"); if (send) send.addEventListener("click", chatSend);
  const inp = $("chatInput");
  if (inp) inp.addEventListener("keydown", (e) => { if (e.key === "Enter") { e.preventDefault(); chatSend(); } });
})();

// ---------------------------------------------------------------- Twitch sign-in (H6)
// Device-code OAuth. A viewer signs in so the page can spotlight THEIR hero and, if
// they choose, talk in the guild chat (H8) as themselves. The token is the viewer's
// own, held in memory only (never localStorage), never sent to our backend, and used
// for exactly two things: reading their own Twitch login, and sending THEIR chat
// lines to Twitch when THEY press send. No write to our backend, ever.
//
// LIVE: TWITCH_CLIENT_ID is Mr. E's registered public client id (Bellmire Hub Login),
// baked in as a const and not overridable at runtime. Clicking the button runs the
// device grant below (per the Twitch docs); nothing contacts Twitch before the click.
// The empty-id branch in twitchSignIn() is kept as a defensive fallback only.
const TWITCH_CLIENT_ID = "vycakn50ijzi1qrcbzqo0xc9kh1h8h";  // Bellmire Guild Chat: PUBLIC client, device-code grant, chat scopes only. Not overridable at runtime.
const TW_DEVICE = "https://id.twitch.tv/oauth2/device";
const TW_TOKEN = "https://id.twitch.tv/oauth2/token";
const TW_USERS = "https://api.twitch.tv/helix/users";
const TW_SCOPES = "chat:read chat:edit";         // the guild chat (H8) and nothing more; was "" before H8
let twToken = null;                              // in memory only, this session only
let twLogin = null;                              // the signed-in viewer's own login, memory only
let twPolling = false;

function signinSay(html, cls) {
  const box = $("signinState");
  if (!box) return;
  box.className = "signinstate" + (cls ? " " + cls : "");
  box.replaceChildren();
  if (typeof html === "string") { box.append(document.createTextNode(html)); return; }
  for (const n of html) box.append(n);
}

async function twitchSignIn() {
  // If the viewer has both spotlight AND a chat token, nothing more to do.
  // If they only have the spotlight (from the Supabase bridge) but no token, run Device Code
  // so they can also type in the guild chat.
  if (twLogin && twToken) { highlightMyHero(twLogin); return; }
  if (twPolling) return;
  if (!TWITCH_CLIENT_ID) {
    signinSay("Twitch sign-in isn't set up yet — it needs Mr. E to register the app and add its client id. Until then, type your hero's name in the box below.", "gated");
    return;
  }
  try {
    signinSay("Asking Twitch for a code…");
    const body = "client_id=" + encodeURIComponent(TWITCH_CLIENT_ID) + "&scopes=" + encodeURIComponent(TW_SCOPES);
    const res = await fetch(TW_DEVICE, { method: "POST", headers: { "Content-Type": "application/x-www-form-urlencoded" }, body });
    if (!res.ok) throw new Error("Twitch said " + res.status);
    const d = await res.json();
    const strong = el("b", null, String(d.user_code || "").toUpperCase());
    const uri = String(d.verification_uri || "https://www.twitch.tv/activate");
    const link = el("a", "signinlink", uri.replace(/^https?:\/\//, ""));
    if (/^https:\/\/(www\.)?twitch\.tv\//.test(uri)) { link.href = uri; link.target = "_blank"; link.rel = "noopener noreferrer"; }
    signinSay([document.createTextNode("Go to "), link, document.createTextNode(" and enter the code "), strong], "code");
    pollForToken(String(d.device_code || ""), Math.max(5, n0(d.interval) || 5), Date.now() + (n0(d.expires_in) || 600) * 1000);
  } catch (e) {
    signinSay("Couldn't reach Twitch sign-in just now. Try again in a moment.", "bad");
  }
}

async function pollForToken(deviceCode, intervalS, deadline) {
  twPolling = true;
  while (Date.now() < deadline) {
    await new Promise((r) => setTimeout(r, intervalS * 1000));
    let res;
    try {
      const body = "client_id=" + encodeURIComponent(TWITCH_CLIENT_ID) +
        "&scopes=" + encodeURIComponent(TW_SCOPES) +
        "&device_code=" + encodeURIComponent(deviceCode) +
        "&grant_type=urn:ietf:params:oauth:grant-type:device_code";
      res = await fetch(TW_TOKEN, { method: "POST", headers: { "Content-Type": "application/x-www-form-urlencoded" }, body });
    } catch (e) { continue; }
    if (res.ok) {
      const t = await res.json();
      twToken = String(t.access_token || "");    // memory only
      twPolling = false;
      await spotlightMe();
      return;
    }
    // 400 authorization_pending / slow_down: keep waiting until the deadline
  }
  twPolling = false;
  signinSay("That code expired before sign-in finished. Tap to try again.", "bad");
}

async function spotlightMe() {
  try {
    signinSay("Signed in — finding your hero…");
    const res = await fetch(TW_USERS, { headers: { "Client-Id": TWITCH_CLIENT_ID, Authorization: "Bearer " + twToken } });
    if (!res.ok) throw new Error("users " + res.status);
    const j = await res.json();
    const login = String((j.data && j.data[0] && j.data[0].login) || "").toLowerCase();
    twLogin = login || null;
    highlightMyHero(login);
    try { if (lastShopP) renderShops(lastShopP); } catch (e) {}
    try { if (lastSatP) renderSatchel(lastSatP); } catch (e) {}
    if (chatOpened) chatConnect();                 // reconnect the guild chat with their own voice
  } catch (e) {
    signinSay("Signed in, but couldn't read your Twitch name just now.", "bad");
  }
}

// match the viewer's Twitch login to a hero and spotlight it. Read-only, DOM only.
function highlightMyHero(login) {
  const p = last ? (MOCK ? withMock(last.payload) : last.payload) : null;
  const heroes = p ? arr(p.heroes) : [];
  const mine = heroes.find((h) => String(h.name || "").toLowerCase() === login);
  if (!mine) {
    signinSay("You're signed in as " + login + ", but no living hero carries that name yet. Type !enlist in chat to raise one.", "ok");
    return;
  }
  storeMyHero(mine.name);               // H11: remember the signed-in viewer's own hero
  heroFilter = login; heroShown = HERO_PAGE;
  renderHeroes(heroes);
  const card = [...$("heroList").querySelectorAll("details.hero")]
    .find((d) => (d.querySelector(".hname") || {}).textContent === String(mine.name));
  if (card) { card.open = true; card.classList.add("mine"); card.scrollIntoView({ block: "center", behavior: "smooth" }); }
  signinSay("Spotlighting your hero, " + String(mine.name) + ".", "ok");
}

(function () {
  const btn = $("signinBtn");
  if (btn) btn.addEventListener("click", twitchSignIn);
})();

// ============================================================ LORE (H12)
// A FROZEN copy of data/lore_lines.json from the main branch, bundled so the page
// needs no new fetch and no CSP change. The content is Twitch-era text and may
// still carry hostile markup; it reaches the DOM ONLY through el()/textContent,
// and every icon is a whitelisted ICON_SET glyph. See docs/HUB_SECURITY.md (H12).
const LORE_SRC_SHA  = "h94_action_text_wiring";
const LORE_SRC_DATE = "2026-12-02";
const LORE_FROZEN = {"town_life": {"crier": ["Grain measured, flasks counted, door kept - Bellmire stands another day!", "Fresh off the river: trout, and a tale with every one.", "The guild takes names at the post. Bring your own courage.", "Lamps lit, walls walked, all's well - or well enough.", "Another delver down the scar. Put a copper on them coming back up.", "Walls walked, gates kept, and the bell has nothing to say!", "Caravan on the road - bring coin or bring your back!", "New names on the guild post. Read them while they are fresh.", "The apothecary has flasks and the guild has holes to put them in!", "Taxes measured, not guessed - the Hall says so.", "Rain by evening. The crier is never wrong twice running.", "Measure the grain, count the flasks, keep the door - and the crier keeps his voice!", "Two up from the scar this morning, and both of them walking!", "The bell has no clapper and even less to say. All's well!", "Market day! Bring coin, bring elbows!", "The Watch walked the wall twice and found nothing worth a second turn.", "Flasks on the shelf, grain in the measure - Bellmire keeps its own accounts!", "A lord came up out of the scar and went back down in pieces - hear it twice for a copper!", "E3PO stood the night gate himself. Sleep easy, Bellmire.", "Three down the scar before breakfast. The guild post is open and the ink is wet!", "Stone on the road, masons on the wall - look lively or be built into it!", "The Ford is running high. Cross at the ferry or cross at your own funeral!", "Lost: one goat, answers to nothing. Found: one goat, answers to nobody!", "The Hall sits at noon. Bring your grievance and bring it short!", "Bandits on the west road, says the carter. Says it every week, mind.", "Flasks counted twice today, on account of yesterday!", "A caravan winters here, and the lanes are tight. Mind your elbows and your purse!", "The night was quiet, the gate held, and the crier slept like an honest man!", "New law posted at the Hall. Read it, or have it read to you at the gallows!", "'Hear it, pay it, pass it on! Bellmire, your news!'", "'Second bell! Any body with hands and a name, the drill yard calls!'", "'Lost: one grey cat by the ford. Found: three. Come and argue!'", "'Prices on the board, honest or you'll hear about it!'", "'Third bell! Reeve wants a word at the Hall!'", "'New rate on the toll - read it before you cross it!'", "'Lost: a grey mare. Found: a grey mare. Not the same mare!'", "'Bellmire sleeps well tonight, and E3PO sleeps better!'", "Eight bells and all well! The ford is low, the gate is high, the guard is cross!", "New names on the guild post! Come read them, and come add your own!", "Lost: one goat, brown, answers to nothing. Found: the goat. Reward withdrawn.", "The smith asks that no one lean on the new anvil. It is not set. It is not yet an anvil.", "Market opens at the second bell! Count your coppers twice and your fingers three times!", "The Commander says the wall is sound! The Commander says everything is sound! The Commander is correct!", "Heard at the well: the scar was loud last night. Heard at the gate: it is always loud.", "Bring your own bucket to the new well, and your own opinions to the old!", "Ferry at the ford till dusk! The boatman is sober; the river is not!", "A feast is promised and a fool is wanted for the middle of it! Apply at the chapel!", "Every hero in Bellmire has a name here! Give yours at the post and be remembered!", "Dark by the sixth bell and the lamps are lit! Walk in pairs, and let the lamps be yours!", "Wall-work resumes at first light. Bring a trowel or bring a cart.", "The mill turned a full day, and the flour was weighed honest.", "A hero came home last night with all ten fingers. Bellmire counts that a good night.", "Lamps lit at dusk along the whole market row, and nobody asked who paid.", "Roof-tile and rope at the quay, the long barge in. Fair price for fair coin.", "The bell rang for a wedding. Only the one this week, and it was a loud one.", "Hearths banked, doors barred, children counted. Bellmire sleeps.", "The well-wardens report the water sweet. Drink freely.", "A fortnight without a funeral. Do not say it too loudly.", "The guild post is open late. Bring a name, and bring a lantern.", "The lamplighters ask for a spare ladder. Return the ladder.", "Two barges at the quay and a third in sight. Mind your carts.", "The wall-wardens will mend the east stair tomorrow. Use the west.", "Rain by evening, say the ferrymen. Shutters, then.", "A lost dog, brown, answers to nothing. Last seen at the bakery.", "The tithe-clerk sits till dusk. He does not sit after dusk.", "Fish at the ford and grain at the granary. Queue where the queue is.", "The guild has paid out in full this week. Say thank you to the living.", "The Hall has a new roof. The old one is now a woodshed roof.", "Two bakers on the high street now. They are not speaking.", "The tithe-clerk has a clerk. The clerk has a stool.", "Cobbles on the market road, all the way to the well. Mind the gap by the chandler.", "Stone houses, east side. Thatch on the west, for now.", "The ferry runs on the hour. The ferryman does not.", "The inn has a sign again. It says INN, in case anyone was unsure.", "Wall-wardens in matching cloaks. Grey. Do not ask what the old ones were.", "The bell tower has a second bell. Hear the difference, and be glad of it.", "A tanner has taken the lease by the river. Walk upwind.", "Lamps on every corner of the high street. The lamplighter wants a raise.", "Bellmire has a mason's guild now. Three masons. One apprentice. A guild.", "Bread is a copper the loaf and the loaf is the size it should be.", "Visitors at the gate today, from three towns. They asked for the inn by name.", "The wall has a walkway wide enough to pass a friend on. Do not push.", "A new roof on the guild post today. The old one leaked on the ledger.", "Two carts at the gate before dawn. Both were expected. That is new.", "Water is drawn at the first bell. After that, wait your turn.", "The patrol came home with all its boots. Mark the day.", "Lamp-oil is a copper the pint. Light your own step.", "Bellmire has more chimneys than last season. Count them if you doubt it."], "market": ["Two coppers the carp, and the carp is grinning.", "Dye by the ounce - name a colour, Bellmire keeps it now.", "Scarglass! Cheap, and only slightly cursed!", "Boots that have walked further than you have, half off.", "Ale by the jug, and the jug is honest.", "Nails, hooks, and a hammer that has seen things!", "Salt off the coast road - you will taste the journey.", "Wool off the hill, and it still smells of the hill.", "Bread this morning; bread-shaped by this afternoon.", "Lamp oil! Burns slow, and you will want the slow sort.", "Rope by the fathom, and it has held a man before!", "Scarstone, polished - it only looks at you a little!", "Candles! Burn one for the delvers, buy two for yourself!", "Hooks, lines, and a river that owes you nothing!", "Cheese with a crust you could roof a barn with!", "Fresh ink and honest parchment - write home while you still can!", "A hat that has never once been rained on. Not once!", "Secondhand steel - all of it came back up. Most of it alone.", "Wax and wick! Burn one for the ones still down there!", "Charcoal by the sack, and the sack is nearly full!", "Thread, needles, and a patch for whatever the scar did to you!", "Smoked river fish - it has been through worse than you have!", "Horn cups, horn combs, horn everything - we had a good year for horns!", "Pickles! Older than some of my customers!", "Blankets off the hill flocks, thick enough to stand up on their own!", "Boots resoled while you wait, and you will wait!", "Honey when the hives are ours to take it from. Today they are!", "Lanterns, hooks and a long pole - everything a man needs to not go in after it!", "The baker's boy is undercutting his father two stalls down.", "A fishwife has a crow in a cage. She is not selling it; she wants it on record.", "The salt stall weighs twice and smiles once.", "The potter will take a chipped cup in trade and knock a copper off.", "The chandler has a second row of lanterns - the first is spoken for.", "The miller's boy throws the weight twice, out of kindness.", "A new stall - saltpans by the ford, and the salt knows it.", "The dyer has a run of carrion that nobody will admit to buying.", "Pickled eel, three coppers, and the eel has seen things.", "Iron nails by the fistful, and every nail sworn to hold.", "Wool, washed, and the sheep has been told to look surprised.", "Candles! Tallow, wax, and one that burns blue and is not for sale.", "Come buy a flask! It is full, it is red, and it is a great deal better than it looks.", "Honest scales here. Ask any man who has been wrong about it.", "Smoked fish! Smoked cheese! Smoked, I say, and the smoke was well spent!", "Dyer's corner: any colour in the world, and several that are not.", "Rope, hemp, forty feet, and a knot the guild swears by.", "Fresh bread, warm, and I will not discuss the price until you have had a bite.", "Charms against the scar, two coppers. They do nothing. They comfort a great deal.", "Hats, hoods, and a fine plain cap. Be visible, be remembered, be dry.", "Cheese from the high farms, still sharp. Ask for the rind.", "Honest weights, honest scales. The scales are the town's, so check them yourself.", "Linen by the yard, dyed in the new guild blue. Sells slow, wears long.", "Hot pies at the corner, and the corner is crowded.", "Rope, nails and good iron. The smith is in and the smith is short-tempered.", "Fresh bread, and day-old bread at half. The day-old is the better bread.", "Tallow, wicks, and a lamp-oil that does not stink.", "Wool by the fleece, spun by the skein, and the spinner will tell you the price twice.", "Apples from the east terrace. The last of the season, so take the lot.", "Silver wire and plain rings, no scarglass. Honest work for the weddings.", "Salt by the scoop, and pepper by the pinch. Pinch is a coin.", "Candle-ends cheap, for reading late.", "Barley loaves, rye loaves, and a seed loaf the baker is proud of.", "Cheese from the high pasture. Sharp, and sold by the wedge.", "Leather straps, new and mended, and the cobbler's boy asleep behind them.", "Smoked eel on a string, a copper the length of your hand.", "Honey in clay pots. Bring the pot back, get a copper.", "Ironmonger's seconds: good nails, bent heads, half price.", "Candles by the dozen, tallow and wax. Wax is for the Hall.", "Wool from the high farms, carded and clean. Feel it.", "Hinges, latches and a good lock, made on the spot by the ironmonger's son.", "Salt fish, pickled eel, and a jar of something the fishwife won't name.", "Whetstones. A sharp blade is a short fight.", "Rope, hemp, three lengths. Measured by the arm and honest about it.", "Apples from the south slope. Crisp. One bad, put it back.", "Glazed pots from the new kiln. Ring one. Hear that? That's no crack.", "Dyed cloth, madder red and woad blue. The colours hold in the rain.", "Pepper, by the pinch, from the caravan. Do not sneeze on the scales.", "Good leather belts, stamped with the bell. Made here, worn here.", "Spiced cider, hot, a copper the cup. Bring your own cup or buy ours.", "Horseshoes fitted while you wait. Bring the horse.", "A bolt of linen, undyed, from the weaver by the ford. Fair price, fair cloth.", "Seed-cakes, honeyed. The baker's wife says there's no secret. There is a secret.", "Lamp-oil, clear, by the pint. The chandler will fill your own flask.", "Smoked eel on a string. It keeps. It does not smell as if it keeps.", "Whetstones, three grits. The smith says use the middle one.", "Wool dyed with madder, the red of a good cheek. Hold it to the light.", "Barley by the sack and the half-sack. Ask the weigher, not the seller.", "Candles of tallow and of wax. The wax costs more and lasts the night."], "growth": ["The masons raised a new course on the wall today.", "A second well dug, and the queue at the first one shorter.", "They are building where the fields used to stop.", "The guild post has two doors now. Both kept.", "The smith has an apprentice, and the apprentice has eyebrows. For now.", "A proper gate, hung and swinging true.", "The road out is cobbled as far as the ford.", "They are putting glass in the chapel windows.", "A second row of stalls, and a queue for them.", "The barracks took on ten more. E3PO looked almost pleased.", "The ditch is dug, the stakes are in, and the masons are measuring stone.", "A new row of chimneys on the east side, all of them smoking.", "They have hung a lamp at the ford. It burns all night now.", "The guild post took on a clerk, and the clerk took on a queue.", "A tannery, downwind - and the town voted on which wind.", "The market square has flagstones where the mud was.", "A second smith, and the two of them already disagree.", "They are cutting a road where the fields used to stop.", "They have roofed the old well, and the water tastes of less sky.", "A stone granary going up by the Hall, and the masons will not say how much.", "Drains under the high street. The town smells of digging instead of worse.", "The chapel has a clapper on order, and opinions arriving free.", "A second gate cut in the north wall, because the first one had a queue.", "The guild post painted its door. The door is still kept.", "A bath house, of all things, and a line outside it already.", "They are laying a wharf at the Ford, long enough for two boats to argue over.", "The yard has a practice dummy that E3PO himself broke in half. They built a stronger one.", "Lamps the whole length of the high street now. The dark stops at the wall.", "Another roof goes up; another kettle gets hung.", "The ward lists a new name. Nobody argues it.", "A second well is being dug, and a first argument is being had over it.", "Market Day has outgrown its square. The square is being argued with.", "The crier is paid a second copper for the second bell.", "A third guild post opens, and already the clerk is tired.", "The wall ward lists two new names, and argues about a third.", "Lanterns the length of the ford now. The low field can see its own grain.", "A roof went up on Cobbler's Lane in a day, and the day was well spent.", "The ferry has a second boat, and the first boat is looking at it nervously.", "They are paving the square. The old mud will be missed by nobody but the pigs.", "New smoke over the east side - three chimneys where there was one.", "The guild post has a new shutter. It closes. It is considered a luxury.", "Another baker has opened, and the first baker is being very polite about it.", "The ditch by the wall has been dug deeper, to the guard's great satisfaction.", "A second lantern at the gate, and the dark is a little thinner for it.", "The chapel bell was rehung, and for the first time it rings on the hour.", "Carts roll in from the west road with more timber, more nails, and more rumour.", "Someone planted flowers at the guild post. They survived. This is a good sign.", "A new family came down the road and took the empty house. It is no longer empty.", "New thatch on the east row, and the old thatch carted off for the cattle.", "The mason's boy has his own chisel now, and his own corner.", "A second market day has been added, and the stalls have filled it already.", "They paved the lane to the guild post. The mud has to go somewhere else.", "Another smithy has opened by the ford. The first smithy is not pleased.", "A bell has been hung where the old wall stood. The wall moved out a bowshot.", "Stone houses along the river now, where there were reed huts last year.", "The ferry has a roof, and the ferryman a bench.", "The granary has a lock, and the lock has a second key.", "A school on the green. It has two benches and an excellent door.", "The mill has a second wheel, and the miller a second apprentice.", "Cobbles reached the tanners' lane this month. The tanners have opinions.", "A fountain on the green. It runs. People stand and watch it run.", "The wall-wardens have a proper hut now, with a stove.", "The ford has a bridge, and the ferryman a grudge.", "Lamp-posts on the high street, one to a house. The lamplighter is delighted.", "The inn has added a second floor and a second chimney. Both draw.", "A new bell for the quay, so the barges are counted in.", "A second storey on the Moot Hall, and a stair that does not creak.", "The market road is cobbled. The carters complain of the noise and use it anyway.", "A stone wall where the palisade stood. The old posts went for firewood.", "New houses on the west lane, plastered white. The rain will tell.", "The windmill has new sails. They turn on a wind the old ones missed.", "A proper stable at the inn, with a loft. The horses are not grateful.", "A walled yard for the barracks. The recruits are no longer drilled in the road.", "The chapel has a glazed window. One. It is very blue.", "A second market day, and a second row of stalls to hold it.", "The workshop has a chimney that draws and a forge that does not smoke the street.", "Paving on the square, laid in a pattern. Someone will say it is a bell.", "A watch-tower at the east gate, with a bell of its own and a man to ring it.", "The wells are lined in stone now. The water tastes of water.", "The inn has a hearth the length of a cart. Folk travel to sit at it.", "A cloth-hall by the river, and weavers in it. Bellmire sells cloth now, not just buys it.", "The first huts have new thatch, and the old thatch went to the pigs.", "Another well-sweep up by the ford. Fewer arguments over buckets.", "A lamp-post at the crossroads. Somebody has to fill it each dusk.", "The cart-track has ruts worth mending, so they are mending them.", "A second pen for the goats, and a gate that shuts on its own weight.", "The masons marked out a yard behind the chapel. The graves will not be crowded.", "Slate roofs on three houses now. The rest are saving.", "The brewer has a cellar. The cellar has a door. The door has a lock.", "Cobbles laid from the well to the market. Mud stays on the edges.", "A bridge where the ford was. The ford is kept for those who like wet feet.", "New shutters on the guild post, painted. Nobody will say who paid.", "The wall has a gate-house and a gatekeeper who writes names down."]}, "growth_tiers": {"tiers": [{"name": "Crossing", "crier": "A handful of huts at a river crossing. Somebody calls it Bellmire.", "see": "Three or four huts, a cart, a cookfire."}, {"name": "Hamlet", "crier": "Bellmire is a hamlet now - a well dug, and a reason to stay.", "see": "A well, a few more homes, a fenced garden or two."}, {"name": "The Guild Post", "crier": "The guild plants a post at Bellmire. The post has a door, and the door is kept.", "see": "The guild post building, and the town's first lamp."}, {"name": "Village", "crier": "Bellmire is a village. The scar has a name, and so do we.", "see": "Homes clustered along a cart-track, chickens, a shared pen."}, {"name": "Market Day", "crier": "Market day comes to Bellmire. Measure the grain.", "see": "A market square with a few stalls, and the first outside traders."}, {"name": "The Chapel", "crier": "A chapel and a bell-tower rise. The bell has no clapper, and rings anyway.", "see": "The temple and its tower, and a small graveyard behind it."}, {"name": "Craft Row", "crier": "The smiths and masons raise Craft Row. Count the flasks.", "see": "Workshops trailing smoke, a forge-glow, the mill wheel turning."}, {"name": "The Garrison", "crier": "Bellmire raises a garrison. The guard has a yard now - and a Commander.", "see": "Barracks and a training yard, guards on patrol, E3PO up on the wall."}, {"name": "Market Town", "crier": "Bellmire stands as a proper market town. The caravans know the road.", "see": "A paved square, more districts, a busy Ford with its Ferryman."}, {"name": "The First Wall", "crier": "Stone goes up where the fields used to stop. Keep the door.", "see": "A low wall around the town's heart, and a gatehouse over the road."}, {"name": "Walled Town", "crier": "Bellmire is a walled town now. Let them come.", "see": "A full curtain wall, corner towers, a district banner on each quarter."}, {"name": "City in all but Charter", "crier": "Bellmire is a city in all but the charter - and the scar is deeper than it has ever been.", "see": "Dense districts, a second ring of homes outside the wall, traffic at every gate."}], "card": ["Four huts, a cart, a cookfire. Nobody has left.", "A well, a few roofs, and a reason to stay.", "The guild post has a door, and a lamp over it.", "Chickens in the lane. Smoke from every chimney.", "Stalls on the square. Strangers with coin.", "A bell with no clapper, and somebody to ring it.", "Forge-glow after dark. The mill wheel turns.", "A guard on the yard, a Commander on the wall.", "Paved square, full stalls. Caravans know the road.", "Fresh stone where the fields stopped. Gate kept.", "Walls walked, towers manned. Banners up.", "Dense streets, homes past the wall, busy gates."], "card_short": ["Four huts and a fire.", "A well, a few roofs.", "A guild post, a lamp.", "Chickens in the lane.", "Stalls on the square.", "A bell, and a ringer.", "Forge lit. Mill turns.", "A guard on the yard.", "Paved. Caravans come.", "Stone laid. Gate kept.", "Walls walked. Banners.", "Dense, walled, busy."]}, "e3po": {"intro": ["E3PO takes the wall. The whole guard stands straighter.", "The Commander is on the field. Nobody tells him to be careful.", "The gate opens, and it is only E3PO coming out to meet them.", "E3PO arrives at a walk. Running would suggest doubt.", "The Commander's voice reaches the back of the square before he does.", "E3PO comes up the stair to the wall at the same pace he always does.", "The Commander takes his place at the gate and the guard stop checking the horizon.", "E3PO arrives already giving orders, which saves everyone a moment.", "The Commander steps onto the wall. The night gets smaller.", "E3PO arrives with his helm under his arm and his opinion ready.", "Boots on stone, slow and even. That will be the Commander.", "E3PO comes out of the gatehouse already unimpressed.", "The Commander takes the step nobody else wants and stands on it.", "E3PO is here. Whatever this is, it is his problem now, and he prefers it that way.", "The Commander comes through the crowd and the crowd closes behind him, facing out.", "E3PO reaches the wall without hurrying, and the hurrying stops.", "The Commander arrives, looks at the problem, and names it. That is usually enough.", "E3PO puts his back to the gate. Everything else can be worked out from there.", "The Commander walks past the trembling end of the line and stands at it.", "E3PO steps out of the dark into the lamplight, which is the only warning anyone gets.", "The Commander takes the wall and the whole guard remembers the drill at once.", "E3PO arrives late, on purpose, so the men learn they can hold without him.", "E3PO comes out at a walk. Nothing about today is going to be hurried.", "The Commander is at the gate before the horn has finished.", "Boots on stone, in step, one pair louder than the rest. That is him.", "E3PO takes his post and the whole wall exhales.", "The Commander arrives in full harness on a quiet day, because quiet days end.", "E3PO steps into the gateway and makes it look narrower than it is.", "The guard snaps to without being told. He has not even spoken yet.", "The Commander is where he always is. That is the point of him.", "'E3PO. Commander of the Guards. I have not died yet and I am not going to start.'", "The Commander of the Guards stands in the gate like a hinge that has been there a thousand years.", "'You will know me by the helm and the sigh. Both are standard issue.'", "'I hold the door. That is the whole title. Everything else is paperwork.'", "E3PO inspects you, finds nothing wrong, and is faintly disappointed.", "'The Ford is safe because it is boring to attack. I make it boring.'", "E3PO arrives with the sound of a decision being made.", "The Commander lets the gate swing wide behind him, as if it had been waiting.", "E3PO takes the high ground, which has quietly become his by habit.", "The guard parts in two, and E3PO fills the gap without being asked.", "E3PO checks the rooftops, the road and the sky, in that order. All are his problem.", "The Commander appears at the front, and the front finally feels like one."], "says": ["Hold the line. The line holds because I say so.", "I have died exactly never. Let us keep the record.", "Measure the grain, count the flasks, and leave the gate to me.", "A guard who runs is a guard I must replace, and I hate paperwork.", "They do not pay me to fall. They do not pay me at all - I simply refuse to leave.", "The door stays shut. That is the whole job, and I am very good at it.", "Wounded? I prefer 'briefly inconvenienced'.", "Bellmire sleeps because I do not.", "Shapes, not numbers. That goes for raiders too.", "I do not require a monument. A kept door will do.", "If the gate holds and the grain is counted, the day is a success. The rest is weather.", "Call me Commander. 'Sir' is for men who might retire.", "Shut the door, count the grain, and let me worry about the rest.", "Courage is a habit. Start with standing still.", "I was here before the wall. I will be here after it, if the masons keep this up.", "A quiet night is the best work we ever do, and nobody writes it down.", "The scar can have the deep. It cannot have the doorstep.", "I do not need you brave. I need you where I put you.", "Twenty years and no one has got past me. I would call that a record; I call it Tuesday.", "If you must run, run toward something. Preferably me.", "Grain, flasks, door. Everything else is a rumour.", "I have no plan for losing. I never found the time to write one.", "Hold your ground. Ground is the only thing here that cannot run.", "You want glory. I want Thursday to be boring.", "Fear is fine. Fear that moves its feet is a problem.", "I have buried better men than me. That is the whole reason I stay.", "Do not thank me. Shut the door behind you.", "The deep sends up monsters and we send down volunteers. I do not love the trade.", "There is no trick to it. Stand where you are told, for longer than you want to.", "I am not brave. I am simply still here, which looks the same from a distance.", "I am not the wall. I am what the wall is for.", "Every door in this town shuts. Mine shuts last.", "Do not ask me how old I am. Ask the gate; it remembers more.", "A town is a promise that somebody is awake. I am the somebody.", "You will have braver days than this. Today I want a steady one.", "I do not win fights. I outlast them. Try it, it is cheaper.", "The scar is patient. I have the advantage there.", "Keep your spear where I can see it and your fear where you can.", "I have never once been rescued and I am not starting a fashion.", "Report to me, not about me.", "They call me immortal. I call it a long habit of not leaving.", "Bellmire has buried everyone who built it. That is the job of a town.", "If you want my post, you will have to wait a very long while.", "Stand here. If something comes through, it came through me first, so take your time.", "Keep the door. Everything else is decoration.", "I do not need sleep. I need the wall to still be there in the morning.", "A gate is a promise. I am the one who keeps it.", "You may panic after. I shall tell you when after is.", "Two things never leave this post: the bell and me.", "Courage is a habit. Start it now, you will want it later.", "If the wall falls, step back one pace and be a wall.", "I have no grave to visit. Count yourselves lucky it is mine.", "Hold your ground. The ground has held mine for longer than you think.", "The scar eats spells. It has never once eaten a spear.", "Fear is fine. Moving is not.", "I do not shout to frighten you. I shout so you can find me.", "Drink after the gate is shut. Not one flask before.", "Nobody in this town dies of my carelessness. That is the whole oath.", "When I withdraw, I come back. Learn the second half.", "Stand where I put you and the night is a short one.", "A quiet watch is a watch that worked. Do not sulk.", "I was not built for retreat and I was not built well for stairs.", "Say my name if it helps. It usually does.", "Measure the grain. Count the flasks. I shall keep the door.", "A quiet gate is a loud compliment. Accept it.", "Drill is not punishment. Drill is the price of not needing it.", "The door holds because I hold the door. Help me hold the door.", "Count the loaves out and the loaves back. The missing loaf tells a story.", "Fear is a weather. Stand in it until it stops being news.", "I have been wrong. The gate has not. Learn from the gate.", "Say the watchword before you draw. Half the fights end there.", "If you sleep on the wall, sleep facing out. Habits save lives.", "The scar listens. Say the useful things loud, the stupid things in your head.", "A bad drill is a free lesson. A bad fight is an expensive one.", "If you are tired, rest where I can see you. Rest is not shame.", "The town is behind you. Act like you remember.", "Nobody gets a second first impression on my wall. Make this one count.", "I will know your name by the end of the week. Make it worth learning.", "I have outlived the town's oldest tree. I plan to outlive another.", "The gate does not negotiate. Neither do I, before breakfast.", "'A good wall is just stubbornness stacked in rows.'", "E3PO checks the lock on the gate by hand. The lock is fine. He needed to know.", "'I do not need to be liked. I need to be answered when I call.'", "'The Ford has stood because somebody was too stubborn to move.'", "The Commander glances at the sky, the road, the wall, and the cooks, in order of likely disaster.", "'If you ever wonder why we drill, it is the same reason you wear boots.'", "'Nobody is ever ready. We are merely prepared, and that is better.'", "E3PO sniffs the wind like a hound and writes nothing down.", "'A guard that waits is a guard that wins. Mostly I wait. Loudly.'", "'I cannot fall. It is not arrogance; it is paperwork.'", "'Discipline is just courage with a schedule.'", "'If you are afraid, stand behind me. If you are not, stand beside me and prove it.'", "'Bellmire stands. That is the entire plan. Most plans are longer and fail sooner.'", "'I have been wounded. I have not been defeated. The bed rests are different things.'", "'No retreat. Only repositioning, with enthusiasm.'", "'Look sharp. The town is watching the wall, and the wall is watching me.'"], "town_talk": ["They say E3PO has held the gate since before there was a gate.", "Old-timers swear E3PO has outlived three of his own gravestones.", "The children drill with sticks and name the loudest one E3PO.", "No raider has taken the Keep door while the Commander draws breath - which is to say, never.", "The guild keeps a chair for E3PO at every feast. He never sits; he watches the door.", "The Watch say the Commander's armour has more dents than the gate has nails.", "There is a standing wager at the tavern on what could fell E3PO. Nobody has collected.", "The masons built the new wall a hand taller because he asked twice.", "They tried to carve him a statue. He made them turn it to face the door.", "Every recruit hears the same first words: 'The door stays shut.'", "The Watch say the Commander sleeps standing up, and only to set an example.", "They reckon E3PO has worn out more armourers than armour.", "A child asked the Commander what he is afraid of. He thought about it for a long time and said 'paperwork'.", "The bakers keep him a loaf he never takes, and bake it anyway.", "Two generations of this town have been told off by the same man in the same voice.", "Nobody can name the day E3PO arrived, which is how you know the story is old.", "The Watch measure a hard night by how many times the Commander said nothing.", "They say the first wall was built around wherever E3PO happened to be standing.", "Three innkeepers have retired on bets about the Commander's age.", "He knows every guard's mother's name. Nobody knows how.", "The graveyard has no stone for E3PO. The masons keep offering.", "They say if the bell ever gets a clapper, he will still hear the gate first.", "Recruits are told not to try out-standing him. They try anyway. They stop.", "A caravan master swore he saw E3PO on the wall at dawn and at midnight. Same posture, same dent.", "The Watch say the Commander has never once been seen running, in any emergency, ever.", "They say he has had three suits of armour and only one dent he keeps.", "The gatekeeper's grandfather was told off by E3PO for the same thing, in the same words.", "A tanner swears the Commander remembers his wedding, which was forty years back.", "They say the scar has tried E3PO twice and gone back down both times.", "The Watch keep a tally of nights the Commander slept. It is a short tally.", "The schoolmistress uses E3PO to teach the children what reliable means.", "The guild post keeps his name off the ledgers - he never asked for pay, so there is nothing to write.", "A delver swore the Commander walked her home from the scar's edge without a word.", "They say the architect drew the gate around the Commander's shoulders and got the measurements right.", "No innkeeper in Bellmire will take his coin. He leaves it anyway, under the cup.", "The gravediggers say E3PO knows where every one of them is, by row.", "The children's game is called Hold The Door. Nobody wants to be the raiders.", "They say Bellmire has two bells: the one with no clapper, and the Commander.", "They say the mason who cut E3PO's gravestone gave up and sold it as a doorstep.", "The tally-man gave up counting the Commander's years and wrote 'yes'.", "Mothers tell their children E3PO sleeps. The children have never seen it.", "Bets on the wall: how many winters the Commander has stood. The pot has never paid.", "Half the guard copies his stance. The other half copies his voice and gets caught.", "The alehouse keeps a chair for E3PO. It has never been sat in and never been moved.", "They say the gate was hung around him, not the other way about.", "A trader asked who the statue by the gate was. The statue answered him.", "Every guard captain since has been measured against him and come up short on purpose.", "They say the scar misfires every spell in Bellmire except whatever keeps the Commander standing.", "A priest offered him last rites once, hopefully. He declined, politely, for the ninth time.", "Children dare each other to make the Commander laugh. One claims to have done it.", "The guild post keeps his old spear on the wall. He keeps asking for it back.", "They say if you are lost in the valley, walk until someone shouts at you. That is the road home.", "Nobody remembers hiring him. The ledger simply starts with him in it.", "The town has one true relic and it answers when you call it.", "They say E3PO once held the ford alone for a day and would not say how.", "The children think the Commander does not sleep. The watch knows he does, briefly, upright.", "Three brides have asked E3PO to give them away. He has, each time, like a parade.", "The guild clerk swears the Commander never corrects a ledger. He corrects the clerk.", "They say if you run from E3PO you only make the walk back longer.", "The baker leaves a loaf by the gatehouse every dawn. It is always gone by noon.", "The Commander remembers every name the roll has ever carried. The roll believes him.", "They say he mended the old gate with his hands and the gate thinks it was his idea.", "The brewers' guild named a bitter after him. He has not tried it. They will wait.", "The watch keep a chair warm for him. He has never sat in it.", "They say the Commander once outstared a storm. The storm turned.", "A travelling priest tried to bless E3PO. The priest left blessed.", "They say if the wall ever falls he will be found propping it up with his back.", "The shepherds leave the top gate unlocked on nights he walks. He locks it as he passes.", "They say his book has a page for every soul the gate has let through, and it adds up.", "The chapel mason carved E3PO's face above the door by mistake. Nobody asked him to change it.", "The miller's daughter asked him his age. He said 'enough', and she wrote it down.", "They say he refused a lordship once. The letter is on the gatehouse wall, unread.", "The town's oldest curse is 'may you be inspected by E3PO at supper'. It still works.", "They say when he walks the wall the wall stands straighter for a week.", "'The mill is clacking, the bakers are shouting. Good. Quiet towns are dying towns.'", "E3PO listens to the market with the face of a man doing sums.", "'A fed town does not riot. Remember that when someone asks to cut the bread.'", "The Commander greets a child by name, and the child by title. Both are delighted.", "'Whatever we build, we build it so that the old can sit and the young can run.'", "E3PO tugs a loose shutter back into place on his way past. He did not stop walking.", "'A town is a promise and a roof. Keep both good.'", "'The people talk more than the wall does. Both tell me something.'", "They say E3PO has never once been late, and the sun has noticed.", "A cooper swears E3PO walked through a wall of arrows and straightened his collar afterward.", "Children play 'Commander' and the loser always has to be the raider.", "Old Margit says E3PO taught her mother to curtsey. Nobody asks which of them was nervous.", "The tavern keeper holds a stool for E3PO. He has never sat on it. It is polished anyway.", "Someone carved E3PO's boot-print into the gate flagstone. It is the best-kept stone in town.", "They say the raiders' camp whispers his name and goes quiet.", "The blacksmith claims E3PO's armour dents flatten themselves overnight.", "A merchant asked E3PO the time. He is still not sure whether he was answered or inspected.", "The bell-ringer says E3PO is the only man who can make the morning hour arrive on schedule.", "Travellers ask who commands the guard. The answer is always a long, proud pause.", "They say E3PO once outstared a winter storm. The storm blinked first."], "raid": ["E3PO plants himself in the gateway. 'This far. No further, and I am being generous.'", "The Commander walks the wall at a stroll, which is somehow worse for the raiders.", "'Form up on me! I am the easiest thing on this field to find.'", "E3PO takes a blow meant for a bowman, then tells the bowman off for standing there.", "'They brought ladders. Charming. Fetch the poles.'", "The Commander counts the raiders aloud. The guard find it steadying. The raiders do not.", "'Nobody dies tonight on my watch. I have written it down, so it is official.'", "E3PO shoulders the gate shut with a raider still arguing on the other side.", "The Commander puts himself in the worst gap on the wall and stays there.", "'They want the door. They may have a conversation with me instead.'", "E3PO catches a ladder on his shoulder and walks it back off the wall.", "'Steady. I have done this more times than you have had opinions.'", "'Ladders on the left. I shall be rude to them personally.'", "E3PO steps into the breach and makes it narrower by standing in it.", "'They are counting us. Let them count me twice.'", "The Commander puts his shoulder to the gate bar and holds it while they hammer.", "'If you cannot hold, fall back to me. I do not fall back.'", "E3PO calls every guard by name through the whole assault. Nobody is anonymous on his wall.", "'Archers, breathe. They are not going anywhere but down.'", "The Commander never shouts the order to hold. He simply does not move, which is the order.", "'Shields are not decorative. Mine is, but mine is earned.'", "E3PO calls the ladders down by name, as though he has met them before.", "The Commander is hit, does not fall, and looks personally offended about it.", "'Hold six breaths longer than you think you can. That is the whole war.'", "E3PO sends the youngest guard to the back and makes no speech about it.", "'They put themselves between us and the river. Poor planning. Theirs, not ours.'", "The Commander steps over a fallen man and puts a torch in his hand, not a sword.", "'If I go down I will be up again before you finish worrying. Keep working.'", "'They will try the north corner. They always try the north corner. Meet them there.'", "The Commander walks the line once before it starts and says one word to each man.", "'Keep the lamps lit. Let them see exactly how much door there is.'", "E3PO sets his shield in the gap and tells the guard to build the line off him.", "'Wounded to the back. Arguments to me. Move.'", "The Commander takes the first hit of the night on purpose, to show it can be taken.", "'They have a captain. Point him out and I shall go and be a nuisance.'", "E3PO holds the gate open two breaths longer so the last runner makes it.", "'You have held longer than this at drill, and I was shouting then.'", "The Commander ends the assault by refusing to notice it had started.", "The Commander takes the gateway and the raiders slow down without knowing why.", "'They brought ladders. Charming. Somebody fetch the poles.'", "E3PO counts the enemy aloud, slowly, until the count stops sounding frightening.", "'On my shout. Not before - you will hear me.'", "The Commander catches a thrown axe, looks at it, and keeps it.", "'Second rank, breathe. First rank, you may breathe after.'", "E3PO steps over a fallen guard and plants himself in the gap.", "'Nothing comes through the gate. The gate is not a suggestion.'", "The raiders aim for the loud one. That is the entire plan and it is working.", "'They want the grain. Let them want it.'", "E3PO is bleeding and giving orders about the bleeding of others.", "'Fall back to the well, not past it. I shall be the last thing out here.'", "The Commander's helm is dented inward. He has not noticed and will not.", "'If you must die today, do it behind me. That is an order.'", "The horn sounds retreat. E3PO does not hear horns.", "The raiders break. The Commander is still shouting at the ones who are gone.", "E3PO is at the gate before the watch-horn finishes. He often is.", "'The gate is my job. Everything inside it is yours.'", "The Commander walks the wall counting bows nocked. He does not stop to greet.", "'If you fall back, fall back behind me. I am a good wall.'", "E3PO takes a hit meant for a recruit and marks it in his book as training.", "'Shields up, voices down. They listen for us. Give them silence to miss.'", "The Commander puts a hand on the gate-bar and the gate-bar seems to agree.", "'Count the arrows out and count them back. The ones that stay cost us.'", "E3PO is bleeding under the harness and correcting a bowman's stance between breaths.", "'We hold until the horn, then hold a little longer out of habit.'", "The Commander sings the drill count under his breath. The line finds the beat.", "'They want the gate. Give them the wall.'", "E3PO reads the raiders' banner and remembers whose grandfather carried it.", "'Steady. Steady. Now unsteady, in the direction I point.'", "The Commander takes an axe on the shield and makes a note about the axe.", "'If anybody is going to die here today, it will not be one of mine.'", "E3PO calls each guard by name. The raiders are nameless and it shows.", "The Commander does not blink when the ram hits. The ram does.", "'Hold the line. The line holds the Ford. The Ford holds all of us.'", "E3PO stands where the first arrow would land, which is deliberate.", "'They want the gate. They shall have the gate. From the inside. Closed.'", "The Commander counts the attackers aloud, then says, 'Manageable.' It is a good word.", "'Steady. Steady. Now.' The line moves as one.", "E3PO sets his boots and the whole front rank seems to set with them.", "'Nobody falls back until I say. I shall not say.'", "'The scar has its raiders. We have the Ford. We have also dinner waiting.'", "E3PO takes the first blow on his shield and mentions it was a poor one.", "'Archers on the left, spears on the right, and nobody on my front, please. I have it.'", "The Commander holds the breach with one foot on a fallen ladder and a lecture ready.", "E3PO rolls a barrel across the gate road and calls it strategy. It works.", "'They came for the bell. They may leave with a headache.'", "The Commander counts the raiders aloud, finds the number acceptable, and advances.", "E3PO catches a thrown axe by the haft and returns it with interest.", "'Hold the line! If the line breaks, I am the new line.'", "The Commander wades into the thick of it and the thick of it rearranges itself.", "E3PO shouts the watchword once. The whole wall answers it.", "Torches at the treeline, and E3PO already walking toward them with his helm unlaced.", "'Steel is cheap. Nerve is dear. Spend the nerve.'"], "disaster": ["E3PO has the bucket line running before anyone thinks to ask him.", "'Fire does not negotiate. Neither do I. Pass the buckets.'", "The Commander carries two children out of the smoke and apologises for the noise.", "'A disaster is a raid with worse manners. Work the problem.'", "E3PO stands in the floodwater directing carts, soaked to the breastplate.", "'Grain to the Keep, flasks to the chapel, people first. Move.'", "The Commander does not sleep while the town is burning, drowning or shaking.", "'Count the living twice. Then count them again for me.'", "'Nobody panics on my watch. There is a queue for that and it is closed.'", "The Commander hauls on the rope with the rest and out-pulls two of them.", "'Save the people, then the stores, then the building. In that order. Always.'", "E3PO walks the wreckage all night lifting beams off whoever is under them.", "'Buckets, not opinions.'", "E3PO goes into the collapsed house first and comes out last. Twice.", "'The grain can burn. People cannot. Choose accordingly.'", "The Commander ties a rope round himself and wades out for the ferryman's boy.", "'When the shaking stops, count doors. Someone is behind one.'", "E3PO stands in the smoke directing carts until the smoke gives up.", "'This town has burned before. It is still here. So am I.'", "The Commander hauls water with a broken hand and tells nobody until morning.", "'Count the people. Then count them again. The buildings will keep.'", "E3PO walks the roofline nobody else will, calling out which ones are going.", "'Panic is a luxury. Bellmire cannot afford one and neither can you.'", "The Commander takes the chapel door off its hinges for a stretcher and offers to pay for it.", "'Water first, grain second, arguments never. Move.'", "E3PO takes the night watch himself so the Watch can dig.", "'I have seen this town burn, flood and starve. I have not seen it leave.'", "The Commander is the last one out of the street and the first one back into it.", "'Lamps out, every one. We are not fighting two fires tonight.'", "E3PO empties the barracks into the street, and the barracks does not argue.", "'Stand the old and the carrying at the Keep. Then come back to me.'", "The Commander counts roofs out loud so nobody has to count them alone.", "'The river wants the low street. It may have the street. Not the people.'", "E3PO breaks a shutter rather than wait for the key, and pays the smith at dawn.", "'Sleep in shifts. That is an order, and I shall take the worse shift.'", "The Commander walks the ruin at first light, naming the houses that stood.", "'Nothing here is unfixable. Several things here are urgent. Learn the difference.'", "E3PO carries the grain out last, because the grain can wait and he knows it.", "E3PO is in the water to his chest, passing children up the line.", "'Count the flasks later. Carry them now.'", "The Commander kicks a burning door off its hinges and walks through the gap.", "'The roof is going. Everyone under it is not. Move.'", "E3PO digs with his hands because the shovels are all busy.", "'Save the well, the grain, the children. In the other order.'", "The Commander stands in the ash and reads the tally aloud, so the town hears a number and not a rumour.", "'A town is people. We still have the hard part.'", "E3PO carries out the last sack of seed and then goes back for the dog.", "'Nobody sleeps in a ruin tonight. Find them beds. I shall find them doors.'", "The Commander has not sat down since it started and will not until it is counted.", "'Grieve on the far side of the work.'", "E3PO is handed the list of the lost. He reads every name aloud, badly, and means each one.", "'The scar did this. The scar will not do the next one unprepared.'", "The ground shakes. The Commander keeps giving directions on the beat.", "'Rebuild it wider. We shall want the room.'", "The Commander is first out of the barracks and last back in. He prefers it that way.", "E3PO reads the roll of the lost at dawn and reads it slow enough to hear each one.", "'Water first. Prayers second. I shall know if you reverse it.'", "The Commander hefts a beam two men were struggling with and does not comment.", "E3PO stands in the smoke at the gate directing carts in, carts out, carts in.", "'Count the children twice. Numbers lie once. They do not lie twice.'", "The Commander is the only still thing in a running town, and the running is better for it.", "'We lost roofs. We did not lose Bellmire. Say the difference out loud.'", "E3PO hands a flask to a weeping shepherd, and the shepherd drinks and keeps walking.", "'Shore it, brace it, feed the ones shoring and bracing it.'", "The Commander's harness is grey with ash and he will not sit to be dusted.", "'Grief is a fire that wants air. Give it work instead.'", "E3PO puts the youngest guard on the bell because the bell is the one job he cannot lose.", "'The scar did not do this. The scar watches, which is not the same.'", "The Commander drinks from the bucket line out of turn and apologises to the bucket.", "'We rebuild tomorrow. Tonight we count. Counting is how we start.'", "E3PO walks the ruin at midnight and the ruin has company.", "'The ground gave way. The town did not. Learn the difference.'", "'Whatever has come, we shall meet it with spades and ropes and stubbornness.'", "E3PO is already on the street before the bell has finished.", "'Water, shelter, order. In that order. Then blame, much later.'", "The Commander organises a chain of buckets by looking at people in a particular way.", "'It is only a disaster if we let it be the last thing that happens.'", "E3PO carries a stranger's grandmother on one arm and a ladder on the other.", "'Everyone to the chapel square. Count off. I shall find you the stragglers.'", "'It is not the first. It shall not be the last. It shall not be the worst, if I have my way.'", "E3PO stands waist-deep in the flood, passing sandbags like they owe him money.", "'Lightning is only a loud neighbour. Back to work.'", "The Commander hauls a roof beam clear and sets it down as though it were polite.", "E3PO organises the scattered townsfolk into lines before the dust has settled.", "'No panic in my town. Panic is not on the roster.'", "The Commander walks the smoking street at a measured pace, and doors open behind him.", "E3PO lifts a collapsed cart off a baker and waves off the thanks.", "'The sky is falling in places. Pick a place that is not one of them.'", "The Commander posts guards at every well and turns his back on the fire. He trusts them.", "E3PO carries the chapel bell back up the tower himself, grumbling about the weight of sin.", "'Calamity has a schedule. I have a bigger one.'", "The Commander takes the roll after the storm. Every name answers. He nods once."], "festival": ["E3PO attends the feast in full harness and declines a chair, as always.", "'Dance. Someone has to watch the door while you do.'", "The Commander judges the pie contest and refuses to be bribed, loudly, for an hour.", "E3PO is talked into one dance and performs it like a drill.", "'Festival rules: drink what you like. The gate stays shut.'", "They hand the Commander a flower crown. He wears it over the helm.", "E3PO lifts a cup to the dead, names every one, and goes back to the wall.", "The Commander inspects the bonfire for safety, twice, and is overruled by everyone.", "'Enjoy yourselves. I shall be over there, being responsible, loudly.'", "E3PO toasts the Watch by name, every one, and keeps them standing for it.", "'One cup. I am on duty, and so, spiritually, are you.'", "The Commander loses an arm-wrestle to a miller's daughter and pays up in public.", "E3PO stands at the edge of the bonfire light, where he can see both ways.", "'Sing badly if you must. Sing quietly if you must not.'", "They put a flower behind his ear. It stays there all night and he never touches it.", "The Commander says grace in four words: 'Measure, count, keep, eat.'", "E3PO stands at the gate through the whole feast and insists the view is better.", "'Three cups. The Commander's own limit, not negotiable.' He has had one.", "The Commander is given a wreath. He wears it over the helm, which ruins both.", "'Enjoy it loudly. The town should be heard enjoying itself at least once a season.'", "E3PO ends a wrestling match by lifting both men off the ground and setting them down apart.", "The children try on his gauntlets. He times them, and he keeps the record.", "'Light the bonfire properly or do not light it. I will not watch a half-hearted blaze.'", "The Commander is given the first cup and passes it to the oldest woman present.", "E3PO keeps the children off the wall all evening and loses, gradually, to all of them.", "'Masks are fine. I shall still know every one of you.'", "The Commander watches the dancing with the expression of a man guarding it.", "'A town that can feast is a town worth the door. Carry on.'", "E3PO is persuaded to sing. The Watch never recover.", "'Three cheers for the harvest, then back to work in the morning, and I mean morning.'", "The Commander puts his helm down on the table. For one hour. It is noted.", "E3PO walks each drunk home personally and remembers which house, every time.", "'Enjoy yourselves. Loudly. I want to hear the town working.'", "E3PO is talked into one dance, performs it like a drill, and is applauded anyway.", "The Commander carries a child on his shoulders for the whole procession and complains about none of it.", "'The cask is open. The gate is shut. Both are my doing.'", "E3PO wins the arm-wrestling, insists on a rematch, and loses it badly to a delighted smith.", "'One song. Then I am back on the wall and you are all pretending to be sober.'", "The Commander tries the new brew, says nothing for a long moment, and takes a second cup.", "'Ring the bell. It has no clapper. Ring it anyway.'", "E3PO is crowned with flowers by three conspirators and wears them for an hour out of duty.", "The Commander gives the toast: short, correct, and somehow about doors.", "'Tomorrow we drill. Tonight you have my permission to be a town.'", "E3PO watches the lanterns go up and does not say what he is thinking.", "The Commander attends in full harness and refuses the chair, as every year.", "'Dance. I shall watch. Watching is a kind of dancing, at my age.'", "E3PO is handed a tankard and holds it like evidence.", "The Commander gives the opening toast: short, correct, and startlingly warm.", "'Eat. There will be drills in the morning. I am not a monster.'", "E3PO is led onto the floor by a fisher's daughter and makes it look drilled.", "The Commander tastes the new brew and says 'acceptable', which the brewer puts on the sign.", "'Sing. Badly. I like a honest racket.'", "E3PO lets the children paint his vambraces and does not correct a single colour.", "The Commander tells one joke a year and it lands by scheduling.", "'We earned this one. Spend it properly.'", "E3PO is crowned with barley-plait and wears it until the lanterns die.", "The Commander kisses the top of a sleeping baby's head and moves on quickly.", "'The gate is locked. The wall is manned. Enjoy yourselves responsibly.'", "E3PO claps on the off-beat and the band learns to play around him.", "The Commander is seen to smile. The watch mark it in the book.", "'Open the casks. I shall count them, so nobody has to lie later.'", "E3PO escorts the old steward to a chair and stays nearby until she is settled.", "The Commander dances exactly one measure a year and tonight is the year.", "'Tomorrow we remember what we drank. Tonight we drink.'", "'Dance if you must. Not on the wall. The wall objects.'", "E3PO lifts a cup, notes there is no raid in it, and lets himself enjoy the weight.", "The Commander tastes the soup, approves it, and tells the cook so, which is rare.", "'One night. One night when the gate may be a little open. Do not tell the sergeants.'", "E3PO claps the beat for exactly four bars, then resumes patrol.", "'Sing it loud. The scar listens, and the scar can hear that we are happy.'", "The Commander has a small garland on his helm and has declined to remark on it.", "'The festival is a duty. Drink it responsibly, but drink it.'", "E3PO stands at the edge of the dance floor, tapping his boot a half-beat behind.", "'I am off duty. I am simply on duty somewhere nearby.'", "The Commander carves the roast with a ceremonial sword and sets it down before it gets ideas.", "E3PO accepts a flower crown and wears it through the whole feast without comment.", "'Drink to the guard! I will pour. I will not drink. Someone must stay sharp.'", "The Commander lifts a laughing child to his shoulders and keeps one hand on his sword anyway.", "E3PO judges the archery contest and quietly corrects everyone's stance.", "'A town that cannot celebrate is not worth defending. Pass the bread.'", "The Commander salutes the fiddler. The fiddler nearly drops the fiddle.", "E3PO stays until the last lantern goes out, then walks the streets once more.", "'Merry? I am merry. Do not tell the recruits.'", "The Commander wins the tug-of-war single-handed, then insists on a rematch for fairness."], "night_watch": ["E3PO walks the wall at the dead hour, because the dead hour is when doors open.", "The Commander stands at the gate doing nothing, visibly, for everyone's benefit.", "Somewhere on the wall a guard is being told, quietly, that he is doing well.", "E3PO checks the bar on the gate. He checked it an hour ago. He checks it again.", "The Commander counts the lamps along the wall and relights the one that cheated.", "A quiet night. E3PO calls that a victory and nobody else notices it happened.", "E3PO shares the worst watch with whoever drew it. He calls that coincidence.", "The Commander's shape on the wall is the cheapest lamp the town owns.", "E3PO listens to the river a while and decides it is behaving.", "The Commander walks the wall twice and finds nothing, which takes him just as long.", "The Commander walks the river side at the dead hour because that is the side he likes least.", "E3PO stops at every post and asks the same four questions in the same order.", "'Nothing to report' is the whole conversation, and he still walks it twice.", "The Commander stands where the lamplight ends and looks into the part that is not lit.", "E3PO takes a cold post off a shivering recruit and sends him in for soup.", "Gate bar checked, lamps counted, river listened to. Then again.", "The Commander hears a dog stop barking and goes to find out why.", "E3PO walks past the graveyard on every round. Nobody asks him why.", "'The dead hour is only an hour. Stand in it.'", "The town sleeps. One pair of boots goes round the wall until it does not have to.", "The Commander takes the fourth watch, the cold one, the one nobody wants.", "'Lamps low, eyes up. The dark is not the problem.'", "E3PO finds a guard asleep, wakes him kindly, and stands the rest of it beside him.", "A long whistle from the wall. Just the Commander telling the town he is awake.", "'Nothing tonight. Say it like you earned it.'", "E3PO walks the full circuit twice and counts the same number of doors both times.", "The night is quiet. One man made it that way and will not mention it.", "'If you hear me running, run too. You will not hear me running.'", "E3PO takes the coldest post and calls it a favour to the others.", "'The wall is quiet. Quiet is a thing the wall does when it is thinking.'", "The Commander walks the torches in the dark and straightens each one.", "'Eyes up. Whatever is out there is also looking at us.'", "E3PO drinks nothing on watch. He has never mentioned it. Nobody has noticed. Everybody has.", "'Dawn comes whether or not we are ready. We are, which is the point of dawn.'", "The Commander counts the bells in his head and gets the same number as the bell.", "'If you hear it and you doubt it, wake me. If you see it and you doubt it, wake everyone.'"], "recruit": ["'Name. Good. I shall use it. Learn mine, you will hear it often.'", "E3PO hands you a spear. 'Point it away from the town. We can build on that.'", "'The job is standing still while you want to be elsewhere. The rest is detail.'", "'You will be frightened. You will stay. Those two go together here.'", "The Commander looks you over once. 'You will do. Everyone does, eventually.'", "'Welcome to the Watch. Nobody claps. We shut the door and go to bed.'", "'Three rules. Measure the grain. Count the flasks. Keep the door. The third is yours tonight.'", "E3PO writes your name in his book and does not look up. That is the ceremony.", "'You will not like me. You will like the door being shut.'", "E3PO hands you a lamp before a weapon. 'Learn what you are guarding first.'", "'If you run, run once, and come back. I have taken people back.'", "'I do not need heroes. I need a man at that post at the third hour.'", "The Commander asks who is at home waiting for you, and writes that down too.", "'Your post is yours. Nobody else's. That is the whole of the honour.'", "'Wear the helm. I have met every argument against it, at funerals.'", "E3PO shows you the gate bar and makes you lift it yourself, once, so you know.", "'Bellmire does not ask you to die for it. It asks you to be awake.'", "The Commander salutes a brand-new recruit, properly. It is the last one they get for a year.", "'You will stand in the cold and nothing will happen. That is the job done well.'", "E3PO corrects your grip once. He will not correct it twice.", "'There are three rules. Keep the door. Keep the door. Keep the door.'", "The Commander asks where you are from, remembers it, and uses it a year later.", "'Do not be brave at me. Be on time at me.'", "E3PO puts the newest recruit beside the oldest and walks away satisfied.", "'If you run, I shall not chase you. The town will simply be shorter a man.'", "The Commander signs the roll and pronounces your name as though it already belongs on a wall.", "'Name, hands, nerve. I shall teach the rest. The nerve I cannot.'", "E3PO looks the new face up and down. 'You will do. You will do better after a week.'", "'Welcome to the Garrison. The food is bad and the people are worth it.'", "The Commander issues a spare helmet and a lecture, in that order.", "'No glory in the first month. A great deal of blisters. Stay anyway.'", "E3PO shows the recruit the wall, the gate, and the privy, in order of importance, which he will not say.", "'You are one more spear on the wall. That is all anyone ever is, and it is everything.'", "'Stand there. No, there. Excellent. You have already done more than most.'", "'Welcome to the watch. The pay is poor. The posture is excellent.'", "E3PO measures you with his eyes and finds room for improvement, and for hope.", "'You will be tired. You will be wet. You will be useful.'", "The Commander issues a tabard two sizes large. 'You will grow into it, or the war will.'", "'Rule one: be there. Rules two to nine are details.'", "E3PO walks the new recruit round the wall once, naming every stone that matters.", "'Fear is allowed. Running is not. Choose your own limits.'", "The Commander writes your name in the roll and looks at it for a long time.", "'Whoever you were, the watch is cheaper than a funeral.'", "E3PO shakes your hand with the grip of a man who has held a gate for years.", "'Stand there. No, there. Exactly there. That is your life now.'", "The Commander hands you a lamp. 'The dark is not yours yet. Keep it so.'", "'You volunteered. I shall not mention it again for a week.'", "E3PO assigns the recruit a bunk, a spoon, and a purpose."], "delve_dispatch": ["The Commander sees the party to the stairhead and counts them, twice.", "'Down you go. Come back up. Those are the two parts.'", "E3PO checks every flask on every belt and pretends it is a formality.", "'The dark down there is older than the town. Be rude to it anyway.'", "The Commander hands over a lamp he has clearly been saving.", "'If it has a name, do not fight it on the first day you hear it.'", "E3PO stands at the stair until the last light of them is gone.", "'I cannot follow you down. I dislike it enormously. Go.'", "'Measure the grain, count the flasks, keep each other. Off with you.'", "The Commander tells the newest delver one small true thing and sends them on.", "'Nothing down there is owed anything by you. Remember it.'", "E3PO writes the party into his book before they are out of sight.", "'Four went down. I shall be wanting four.'", "The Commander does not say good luck. He says the stair is kept clear, and means it as the same thing.", "'Leave the heroics for the way out. It is a longer walk than you think.'", "E3PO salutes the stair itself, which is either habit or manners.", "'When you are tired, climb. Tired men fight badly and climb fine.'", "The Commander waits at the stairhead a while after they have gone. He calls it paperwork.", "'Light, rope, water, nerve. In that order, and then the order reverses.'", "The Commander counts the party twice. Counting them back up is the part that matters.", "'The scar eats the careless. Be dull and be fed.'", "E3PO tightens a stranger's strap, wordlessly, and sends them on.", "'Come back. That is not an order. It is a request, from me, which is rarer.'", "The Commander watches the lantern shrink until there is only the dark, then a little longer.", "'Do not be brave in the first room. Save it. You will want it later.'", "E3PO nods at each of them in turn, like a man putting stamps on a letter.", "'Lamps lit, ropes checked, wills written. Off you go.'", "E3PO salutes the party down the stair and keeps saluting until the dark takes the last lantern.", "'Stay together. The dark picks off the ones who wander.'", "The Commander counts heads at the stairhead and commits the number to memory.", "'You carry the town's hope. Do not drop it, it is heavy.'", "E3PO re-ties a stranger's bootlace and calls it a final inspection.", "'Eat before you go. Hungry heroes make poor stories.'", "The Commander posts a watcher at the stair and tells him to stay awake out of sheer spite.", "'Bring back loot. Bring back yourselves first.'", "E3PO taps each shield once, like a priest blessing a loaf.", "'I would go with you. Someone has to hold the wall.'", "The Commander watches the stair for a long minute after the party is gone.", "'Retreat is not shame. Retreat is arithmetic.'", "E3PO hands each hero a spare candle stub. 'For when the lamp gets ideas.'"], "trader_arrives": ["'Open the gate. Count the carts. Count them again when they leave.'", "The Commander greets the caravan master by name and asks after a child he has never met.", "'Trade is a wall you cannot see. Be courteous to it.'", "E3PO looks over the cargo, finds nothing wrong, and says so where the trader can hear.", "'Weigh it honestly in front of me and we shall have no trouble at all.'", "The Commander walks the carts in himself, which the traders take as the compliment it is.", "'They came over the scar road. Give them water before you give them prices.'", "E3PO declines a gift twice and accepts a cup of tea on the third attempt.", "'No weapons sold inside the wall after the bell. I do not care what it fetches.'", "The Commander asks the road news first and the price list second.", "'Bellmire pays. Bellmire also remembers. Keep both in mind.'", "E3PO posts a guard on the caravan all night and calls it hospitality.", "'If they are short-weighting us, they will do it where it is dark. Light the market.'", "The Commander buys nothing and inspects everything.", "'Carts out at dawn. I want the gate my own again by breakfast.'", "E3PO sees the caravan a mile down the road, because the first mile is the dangerous one.", "'Count the wheels. Count the men. Then count the wheels again.'", "The Commander meets the lead cart at the gate and asks its price for passage. Politely. Twice.", "E3PO eyes the stranger's boots first. 'Boots say where a man has really been.'", "'Welcome, merchant. Weapons in the cart, where I can admire them from here.'", "The Commander waves the caravan in and does not take his eyes off the last wagon.", "'Trade is the second-oldest defence the Ford has. Treat it kindly.'", "E3PO assigns two guards to the horses and one to the man who is too friendly.", "'Fair prices, fair weights, and a fair look at that crate.'", "'Weigh the salt, taste the salt, then thank the salt.'", "E3PO lets the first cart through and stands in front of the second, purely to make a point.", "'Every wheel is a promise. Check that it is a true one.'", "The Commander inspects the drovers' boots. 'You have walked far. Good. Liars ride.'", "'Smile at the merchant. Count his fingers afterwards.'", "E3PO greets the caravan with the same bow he gives a lord and a dog. Both are checked for fleas.", "'Goods in, coin out, nobody stabbed. A fine day.'", "The Commander counts the guards on the caravan, then the guards on the guards.", "'Bellmire does not trade with strangers. Bellmire trades with strangers it has measured.'", "E3PO waves the lamp oil through first. 'Dark is the enemy. Prices are only a rival.'", "'Open the gate slowly. Eager gates get robbed.'", "The Commander tastes the grain from the lead cart and says nothing, which is the verdict.", "'A caravan is the road shaking hands. Shake back, and mind the rings.'", "E3PO walks the length of the line with a chalk stub and a very still face."], "drill": ["'Again. The enemy will also ask you to do it again.'", "The Commander drills the watch in the rain, because the rain will not wait for a dry day.", "'Slower. Correct, then quick. Never quick, then wrong.'", "E3PO takes the practice spear and lets three recruits try him at once, for the lesson.", "'A shield wall is a conversation. Stop shouting over each other.'", "The Commander walks the line and moves four men an inch each. The line looks entirely different.", "'You will fight how you drilled, so drill as though you are frightened.'", "E3PO counts the beat aloud until the whole yard is on it.", "'Hold. Hold. Hold. Good - that was the whole battle.'", "The Commander demonstrates a parry, then the mistake, then the parry again, patiently.", "'Your arm hurts because it is learning. Mine hurt for a century.'", "E3PO never drills the same hour two days running. Habits get doors opened at the wrong hour.", "'Water. Then once more. Then water.'", "The Commander puts the worst recruit beside himself and says nothing about it.", "'If you can do it tired, you can do it at night. If you can do it at night, you can do it.'", "E3PO ends the drill early and nobody believes it until he has gone.", "'Good. Now forget it, so your hands can remember it instead.'", "The Commander drills the bucket line as hard as the shield line. He has seen which one gets used.", "'Again. And again. The third time is the one that survives the first blow.'", "E3PO walks the ranks and moves a boot an inch. The inch matters.", "'Shields up. Feet planted. The scar is not impressed by enthusiasm.'", "The Commander runs the drill in the rain on purpose. 'The enemy will not wait for the weather.'", "'Whoever is humming, stop. Whoever is humming the right marching beat, continue.'", "E3PO drills the cooks on the front line, in case the cooks are all that is left.", "'Slow is smooth. Smooth is fast. Fast is how we all go home.'", "The Commander counts the cadence aloud and is, by a hair, always right.", "'Shields up. Higher. I said higher. There.'", "E3PO runs the guard through the gate drill until the gate itself seems bored.", "'Fear is a fine sergeant. Do not let it give the orders.'", "The Commander marches the watch round the well, because the well never complained.", "'Your spear is not a walking stick. I have seen it used as both.'", "E3PO corrects one recruit's stance, then the whole rank's, then the weather's.", "'Again, but this time with hands that remember.'", "The Commander shouts the cadence himself and, to everyone's surprise, it rhymes.", "'Eyes up. The enemy does not announce himself.'", "E3PO makes the watch practise lowering the portcullis in the dark.", "'Sweat now, bleed less later. This is the exchange rate.'", "The Commander halts the drill to adjust a single buckle, and the buckle behaves from then on.", "'Hold. Hold. Hold. Good. Now you know what holding is.'", "E3PO ends the drill with a speech of four words. Everyone still remembers it."], "dispute": ["The Commander hears both sides at the gate, standing, because standing keeps it short.", "'You are both right and it is both your faults. Split it and go home.'", "E3PO judges a boundary quarrel by walking the boundary himself.", "'Say it to his face in front of me, and we shall see how much of it you meant.'", "The Commander has never jailed a man he could walk home instead.", "'Theft in my town. Explain it to me slowly. I should like to be fair.'", "E3PO returns the stolen goods personally and never says who took them.", "'Debts are for the reeve. Fists are for me. Choose which this is.'", "The Commander hears a drunk's grievance all the way to the end, in full harness, at midnight.", "'The law in Bellmire is thin. I am thick enough to make up the difference.'", "E3PO fines a man and then quietly pays half of it himself, badly hidden.", "'Hit him again and the next conversation is shorter.'", "The Commander writes the ruling down, so that it can be argued with later, properly.", "'I do not care who started it. I care who is finishing it.'", "E3PO sits the two of them down with one cup between them. It usually works.", "'You will shake hands, or you will stand here with me until you would rather.'", "E3PO hears both sides in silence and then asks the one question neither wanted.", "'A fence is cheaper than a feud. I shall bring the posts.'", "'We do not settle things with fists inside these walls. We settle them with paperwork, which hurts more.'", "The Commander takes the knife from the table without anyone seeing him do it.", "'Tell it again, slower. Lies get longer when they are slow. Truth just gets tired.'", "E3PO assigns them to the same watch. Nobody stays angry on a cold wall.", "'Two grown people, one goat. I have commanded sieges with fewer problems.'", "He rules, and then he buys the first round, which is the actual ruling.", "'Whoever speaks last has already lost. Speak first, then listen.'", "E3PO hears a quarrel over one goose and rules the goose is not a party.", "'Fences are an argument made of wood. Move the wood, end the argument.'", "The Commander makes both sides shake hands, then watches the hands.", "'I have settled bigger fights over smaller things. This one is both.'", "E3PO lets the shouting wear itself thin, then asks one dry question.", "'Pay what you owe. Forgive what you are owed. Go home.'", "The Commander sits on a barrel to judge, which he calls the court of last resort.", "'Nobody here is a villain. Several of you are tired. Sleep, then argue.'", "E3PO writes the ruling on the gatepost in chalk, so it cannot be misremembered.", "'I do not care who started it. I care who finishes it.'", "The Commander ends a three-week feud with a single raised eyebrow.", "'A town that cannot settle a quarrel cannot hold a wall.'", "E3PO fines both parties one round of ale and drinks none of it himself."], "hurt": ["E3PO is bleeding through the harness and correcting someone's footwork.", "The Commander takes a blow that would end a smaller man and files it away.", "'That was a good hit. Do not waste another.'", "E3PO shifts his weight off the bad leg and tells the wall it is nothing.", "The Commander's shield is in pieces. He is using the pieces.", "'I am fine. I shall say when I am not, and I shall be very clear.'", "Blood on the gate stone. He steps over it so nobody looks down.", "E3PO is down on one knee and still facing the right way.", "'Second rank, forward. I should like to be in the second rank for a moment. It is novel.'", "The Commander laughs at something nobody said and keeps swinging.", "'Do not look at me. Look at them.'", "E3PO is helped up, shakes it off, and retakes the exact same flagstone.", "The Commander's voice is thinner. The orders are not.", "'A long day. I have had longer. Ask the wall.'", "E3PO stops counting the enemy and starts counting his own men instead.", "'If I go to the barracks, the sergeant has the gate. Sergeant - say it back to me.'", "The Commander spits, grins, and apologises to a passing child for both.", "'It hurts. It has always hurt. It has never mattered.'", "E3PO leans on the gatepost the way a man leans on a friend.", "He is hurt badly enough that the guard starts watching him instead of the field. He notices, and stops it.", "E3PO wipes his hand on his tabard and does not look at what came off.", "'Bind it later. Hold the line now.'", "The Commander is bleeding and still correcting a sentry's stance.", "'A scratch. Do not make the face. The face is worse than the scratch.'", "E3PO plants his sword point-down and leans on it like a lectern.", "'I have been wounded in worse places by better enemies.'", "He breathes out slowly through his nose. The barracks door is looking more attractive.", "The guard offers an arm. E3PO accepts it as though he were lending his own.", "'A scratch. The rest of me is simply late to it.'", "E3PO plants his sword in the mud and uses it as a lectern.", "'Do not stare at me. Stare at the enemy.'", "The Commander's helm is dented in the shape of a regret.", "'I have been hit by worse. It was my own sergeant, and he was right to.'", "E3PO bleeds on the flagstones and tells the watch to mind the drains.", "'The wall is fine. I am the wall. Therefore I am fine.'", "The Commander staggers once, corrects it, and denies it happened.", "'Keep fighting. I will be along. Slowly.'", "E3PO wipes his face with a gauntlet, makes it worse, and calls it improvement.", "'It looks worse than it is. It looks very bad, I grant you.'", "The Commander is bent at the knee and still upright in spirit.", "'Pain is a report. I have received it. I shall reply later.'", "E3PO holds the gate with one hand and a bandage with the other, and neither complains."], "lord_cleared": ["'It had a name. It has a past tense now.'", "The Commander reads the lord's name off the report and crosses it out himself.", "E3PO rings the bell with no clapper. Everyone hears it.", "'That one has been down there since before the wall. Well done. Properly.'", "The Commander orders the gates opened wide, which is as close as he comes to celebrating.", "'I have stood at this door a long while waiting for that news.'", "E3PO buys the round and then stands at the back of the room, satisfied.", "'Write the names of the party above the name of the thing. That is the correct order.'", "The Commander goes to the stairhead and looks down for a long moment. Just checking.", "'Lords come in their own order. Rest while the next is still polite enough to wait.'", "E3PO tells the recruits the story that evening and gets the party's names exactly right.", "'The scar is quieter tonight. Enjoy it. It will not last.'", "The Commander has a stone cut for the ones who did not come back up, before the cheering stops.", "'Good. Now the hard part - do not get careless on the way down next time.'", "E3PO takes the broken crown, looks at it, and puts it in the guild post where the children can see it.", "'That is one door the town will never have to hold again.'", "The Commander sleeps four hours, which for him is a festival.", "'Tell me how it went. Then tell me what nearly went wrong, which is the useful half.'", "'Another throne of bone has lost its occupant. Good. Now we count the cost.'", "The Commander lifts his cup to the empty stair. 'To the ones who went down and came up.'", "'It was a lord yesterday. Today it is a story. Tell it badly and often.'", "E3PO writes the date in the book and underlines it. Twice.", "'The scar will send another. It always does. Let it find us rested.'", "The Commander says nothing for a long moment, then 'Good', and walks the wall.", "'Burn the sign. Plant the banner. Do not cheer until the wounded are counted.'", "E3PO allows one cheer. One. The guard takes it.", "'One less name on the list. Several remain. Sleep anyway.'", "E3PO has the lord's banner brought up and folds it with exacting care before burning it.", "'The stair is quiet. Do not trust that. Enjoy it.'", "The Commander stands at the stairhead and takes his helm off for the dead thing below.", "'Well fought. Now bathe. You smell like victory and worse.'", "E3PO pins the report to the gate where everyone can read it twice.", "'It was big. It is now a story. Tell it badly and often.'", "The Commander allows himself one smile and files the rest under duty.", "'Strike the name. Ring the bell. Lock the door anyway.'", "E3PO lines up the guard and orders them to cheer, then admits he did not need to.", "'The scar took a loss today. Remember the date.'", "The Commander buys the first round and orders water for himself, because someone must.", "'A lord down is a hole in the dark. Something else will fill it. Not today.'", "E3PO reads the heroes' names aloud, slowly, so the clerks can spell them right."], "lord_sighted": ["'Something down there has a name. Names are worse than teeth.'", "The Commander hears what came up the stair and sends for more lamps.", "'If it comes to the door, it meets me. Tell it so, if it asks.'", "E3PO double-mans the gate and calls it routine. It is not routine.", "'Shapes, not numbers. Tell me its shape and I shall tell you where to hit it.'", "The Commander has met one of those before. He does not say how it went.", "'Do not duel it to be remembered. Kill it and be forgotten with the rest of us.'", "E3PO sharpens nothing, checks nothing, and simply waits at the gate all night.", "'A crowned thing. Lovely. Fetch the long spears and the short tempers.'", "The Commander puts every spare lamp in the town on the wall facing the scar.", "'It has a shape. Everything with a shape can be stood in front of.'", "E3PO cancels every leave in the Watch with one line and no apology.", "'If it comes up the stair, let it. The stair is narrow and I am wide.'", "The Commander sends the children inland and stays to argue with the parents.", "'Do not look at the crown. Look at the knees.'", "E3PO stands at the gate all night with his helm on, which he almost never does.", "'I have seen one before. I am still here. Work out what that means.'", "The Commander does not sleep while a lord has a name and the town does not have its head.", "'It has a name and a reputation. We have a gate and me.'", "The Commander doubles the watch and tells nobody why. They work it out.", "'Lamps on the stair. I want to see what comes up it.'", "E3PO sharpens his spear where the recruits can see him do it calmly.", "'If it is hunting, it will find the door first. Good.'", "The Commander sends word down the stair: hold the line, and if you cannot, come home.", "'I have buried a lord's worth of men. I have never buried a lord. Let us fix one of those.'", "E3PO stands at the stairhead all night, in case something is impolite enough to climb.", "'A lord, at the stair. I shall want the gate shut and the wine locked.'", "E3PO reads the report twice, folds it once, and goes very calm. That is the worst sign.", "'We have seen it before. We shall see it again. This time we are ready.'", "The Commander pins the sighting to the map and draws a small, tidy circle round it.", "'Do not go alone. Do not go proud. Go with a rope and a friend.'", "E3PO has the lantern oil counted by dusk. The numbers help him think.", "'It has a name and a hunger. We have names and a wall. Ours is bigger.'", "'Keep the children from the stair. Keep the rest of us from the children's questions.'", "'It is large. I am larger in moral weight. Hold position.'", "E3PO orders the bell rung low, so the town knows without panicking.", "'Do not say its name twice. Names carry.'", "The Commander draws a line in the dirt and puts himself on the near side.", "'Lamps to the stair. Children to the cellar. Me to the front.'", "E3PO reads the scout's report and underlines one word until the page tears.", "'It has been waiting. We shall make it wait longer.'", "The Commander tightens his gauntlets one at a time, as though reading a letter.", "'Count the shields. Count the doors. Count your breath.'", "E3PO sends the quiet ones to the front, because quiet ones are the brave ones.", "'Whatever it is, it is a guest. An unwanted one.'", "The Commander watches the stair for what feels like a long hour and is only a minute.", "'It cannot have the town. It may have the argument.'", "E3PO's voice does not rise. That is how the watch knows it is serious."], "rank_up": ["'Promoted. Now the mistakes get expensive. Congratulations.'", "The Commander says your new rank aloud at the gate, so the whole watch hears it from him first.", "'You are above men now. Stand in front of them accordingly.'", "E3PO signs the roll, blows on the ink, and shakes your hand like a man closing a deal.", "'Rank is the town saying it trusts you. Do not make a liar of it.'", "The Commander hands over the keys to a gate he will still check himself every night.", "'Better pay, worse sleep. That is the arrangement.'", "E3PO tells you, quietly, the one thing he wishes somebody had told him.", "'You may now shout. Choose your moments; I did not, and look at me.'", "The Commander steps back half a pace and lets you give the order.", "'If they follow you, it is because you were there first. Always be there first.'", "E3PO puts your name on the duty board in his own hand, which he does not do for everyone.", "'You have outgrown the easy watch. I shall miss sending you to it.'", "The Commander promotes you and immediately gives you something difficult, out of respect.", "'A rank is a door you now help hold. Welcome to the hinge.'", "E3PO salutes you. Properly. It takes a moment to realise what has happened.", "'Your name goes in the book in ink. Ink is for people I expect to keep.'", "The Commander pins the badge himself and checks it is straight twice.", "'Do not let it make you louder. Let it make you earlier.'", "E3PO shakes your hand like a man signing something.", "'A higher rank means a longer list of people who are your fault.'", "The Commander says 'Well earned' to the wall rather than to you. It counts.", "'Wear it so the new recruits can find you. That is the whole job.'", "E3PO hands over the key to a small, important cupboard. Welcome, apparently.", "'A new rank is a new set of people to disappoint. Choose them carefully.'", "E3PO salutes the new rank first, which he does for almost no one.", "'Rank is a loan. The town expects interest.'", "The Commander straightens your collar himself and calls it regulation.", "'Higher up, the wind is stronger. Lean into it.'", "E3PO reads the promotion twice, in case it was a clerical error, and finds it is not.", "'Do not let it into your hat. The hat is smaller than the rank.'", "The watch applauds because E3PO is clapping, and he is clapping because he means it.", "'Authority is mostly remembering who is standing behind you.'", "The Commander hands over a ceremonial nothing and says it weighs exactly what it should.", "'Congratulations. You may now be blamed at a higher level.'", "E3PO notes the new rank in the gate-book in his own neat hand, then underlines it.", "'Earned, not given. I checked. I check everything.'", "The guard stands for the promotion. E3PO stands a little taller than the rest, out of habit."], "return": ["E3PO is back on the wall, mended and mortified.", "The Commander returns to duty. He apologises to no one.", "E3PO retakes the gate, good as new and twice as loud.", "E3PO walks out of the barracks buckling the last strap. 'Where were we.'", "The Commander returns with fresh bandages and the same volume.", "E3PO is back, and the raiders can tell from the far field.", "The Commander is on the wall again, and the wall notices.", "E3PO comes back up the stair at the same pace he went down it, which is the point.", "The barracks door bangs open. The Commander has decided he is finished healing.", "E3PO is back, smelling of poultice and bad temper.", "The Commander returns re-strapped, re-armed, and no shorter for any of it.", "E3PO climbs the stair counting the steps aloud, as a demonstration.", "The barracks is done with him. He was done with it an hour ago.", "The Commander takes his step back and the guard stop glancing at it.", "E3PO returns and asks what he missed in a tone that dares you to say 'much'.", "E3PO comes back out with the strapping still showing and dares anyone to mention it.", "The Commander is back at the gate, and the gate stops being a worry.", "E3PO returns, inspects the bar, and finds it adequately kept. High praise.", "The Commander comes back up and asks for the butcher's bill before he asks for a chair.", "E3PO is on the wall again, and the raiders' scouts turn round without reporting why.", "The Commander returns and takes the worst post back off whoever was holding it.", "E3PO is back: stiffer, slower, and entirely immovable.", "The barracks lets him go. It never really had a choice.", "The barracks door opens. The watch straightens before they even look.", "E3PO walks back out with a new scar and the old voice.", "'Report. Then I shall tell you what you missed about yourselves.'", "The Commander is back and immediately rearranging the wall.", "E3PO returns to the gate and finds it exactly as he left it. He says so, approvingly, once.", "Mended, stiff, and at his post an hour earlier than anyone promised.", "The Commander returns. Somewhere a raider's plan quietly stops making sense.", "The barracks door opens. The wall stands a little straighter.", "'Miss me? Do not answer. I could hear the gate from the cot.'", "E3PO returns, bandaged, buckled, and entirely unrepentant.", "'I am back. Whatever happened, it is no longer unsupervised.'", "The Commander takes his post and the gate looks at last as though it were on purpose.", "'Report. Then bread. Then I shall decide who is in trouble.'"], "tier_up": ["'A crossing, a cookfire, and no door at all. We shall want one.'", "'A well. Now there is something worth standing in front of.'", "'A post with a door. Write that down - the door is the whole point.'", "'A village. That is enough people to need counting at night. I shall start.'", "'Market day. Measure the grain, and watch the hands that measure it.'", "'A bell with no clapper. It will still ring before I stand down.'", "'Smoke from the right chimneys. Count the flasks and keep the buckets full.'", "'A yard of my own. Now the Watch can be bad at this indoors first.'", "'The caravans know the road. So do the raiders. Double the gate watch.'", "'Stone where the fields stopped. I have stood in that line for years - thank you for catching up.'", "'A wall, towers, banners. Beautiful. Now put a man on every one of them.'", "'A city in all but the word. The scar grew with us. Keep the door.'", "'Two planks and a rope. It is a crossing if you trust it. I do not, yet.'", "'A cookfire and a cart. Carts mean trade. Trade means thieves. I shall be early.'", "'Three roofs now. Thatch, mostly. I have stood under worse.'", "'The well has a bucket and the bucket has a rope. Progress comes in small things.'", "'A ledger on a table, a lock on the door. That is how a guild begins.'", "'A post with a sign over it. Somebody had to paint the sign. Somebody will want paying.'", "'Forty chimneys, near enough. I shall learn which ones go cold first.'", "'A lane with a name. Now it can be walked at night on purpose.'", "'Stalls, scales, a crier. Check the weights before the coin changes hands.'", "'Market day brings strangers. Strangers bring coin and trouble in equal measure.'", "'A chapel and a bell. Bury the dead properly and the living sleep better.'", "'The bell is sound. I tested it. The priest says that is not how it works.'", "'Hammers before dawn. A town that works early is a town that eats.'", "'Forge, loom, tannery. Keep the fire buckets by the doors and the doors unblocked.'", "'Barracks, a yard, a rack of spears. Now the Watch has somewhere to be tired.'", "'A drill every morning. They will hate me by the third day and thank me by the tenth.'", "'Slate roofs, two inns, a paved square. Bellmire is a place people plan journeys to.'", "'The caravans come on schedule now. Raiders can read a schedule as well as anyone.'", "'Dressed stone, a proper gate, a walkway on top. I shall pace it before I trust it.'", "'The wall is finished and the wind has not noticed. Good. Let it try.'", "'Lamps on the wall and glass in the windows. We are well kept, and I intend to keep it so.'", "'Banners, a full garrison, a gate with a name. This is a town that was worth the saving.'", "'Glass, lamps, painted doors, a market that never quite closes. And still the cellar below. Keep the door.'", "'No charter, but nobody here would call it less than a city. I have stopped correcting them.'"], "viewer_cosmetic": ["'A new cloak. Good. Be visible, be findable, be alive.'", "The Commander inspects the dye, says the colour's name correctly, and nods.", "'A hat is not armour. I see you have reached your own conclusion.'", "E3PO reads the new title off the guild board and uses it, straight-faced, all day.", "'That banner wants a pole and a man. You are one of the two.'", "The Commander has worn the same harness for a lifetime and admires yours anyway.", "'Smart. The town likes looking at people who came back.'", "E3PO straightens your collar before you walk past the gate crowd.", "'Whatever you paid, the mender will want half of it. Plan for the mender.'", "The Commander asks where the dye came from and remembers the trader's name.", "'A pet. It may sit by the gate. It may not sit on the gate.'", "'Titles are free to say and expensive to earn. Yours is said, at least.'", "E3PO salutes the new colours with no trace of a joke in it, which is the joke.", "'Keep the clasp oiled. Everything fails at the clasp.'", "The Commander tells the watch your new name once, so they get it right the first time.", "'The old cloak was fine. The new cloak is fine. You are what wears it.'", "E3PO notices the thread-work, pauses, and says 'good hands made that.'", "'Wear it on the wall. Finery that never leaves the chest is just a bill.'", "The Commander approves. He will deny approving.", "'Looking like a hero is the cheap half. I shall be watching the other half.'", "'It suits you. It does not stop a spear. Both things are true.'", "The Commander looks you over once, nods once, and adds nothing, which is high praise.", "'Colours on a wall are a signal. Wear yours so the rest of us can find you.'", "E3PO straightens your collar and does not explain why.", "'A fine thing. Mind the mud, it is not impressed.'", "'Gold on the outside, grit on the inside. That is how I like a soldier.'", "The Commander circles you once. 'Acceptable. Strikingly acceptable.'", "'Spend freely. Fight carefully. Do not let the second suffer for the first.'", "'A banner of your own. Good. Now you have something to defend.'", "The Commander tests the weight of the new cloak and approves of the hem.", "'Purple. Bold. I shall find your body easily. A joke. Mostly.'", "E3PO admires the amulet for a respectful half second and returns to the wall.", "'Boots are the unsung armour. Well chosen.'", "The Commander straightens your new hat against the wind, and the wind loses.", "'Dye is just courage you can wear. Wear it.'", "E3PO says the colour's name aloud, like a man naming a horse.", "'A ring. I suppose someone must fall in love with something here.'", "The Commander notes the new finery in the guard-book under 'morale, improved'.", "'Looking sharp is half the job. The other half is not dying.'", "E3PO pretends not to look, looks twice, nods once.", "'A pet at the gate. Fine. It reports to me now.'", "The Commander compliments the outfit in the voice he uses for sieges."], "viewer_down": ["The Commander takes his helm off. He knew the name without asking.", "'They went down so the town would not have to. Say that at the stone.'", "E3PO carries the news himself. He always carries the news himself.", "'Write the name properly. I shall check it.'", "The Commander stands at the gate until the body is past, then shuts it.", "'Another of mine. I shall be having words with the scar about this.'", "E3PO is at the graveside at dawn, alone, before the crowd comes.", "'Not a waste. A cost. There is a difference and I will argue it with anyone.'", "The Commander closes the ledger line himself. He will not have a clerk do it.", "'They went in knowing. That is not comfort. It is respect, and it is all I have.'", "E3PO sends the pay home with his own escort and no explanation needed.", "The Commander stands the whole night at the stone and is on the wall by dawn.", "'Do not tell me they were unlucky. Tell me their name and I shall keep it.'", "E3PO walks the family to the chapel and stands at the back, armed, as if it helps.", "'The scar took one of mine today. It will not enjoy the rest of this season.'", "The Commander never says lost. He says the name, and where.", "'There will be a stone. I shall check the spelling myself.'", "E3PO takes the dead one's post for the night. He does not explain and nobody asks.", "The Commander reads the name twice, so that the second time is slower.", "'They stood where I told them to. Remember that part.'", "E3PO pays the mason himself and argues about nothing.", "'The stone goes by the gate. They should be where the traffic is.'", "The Commander stands the dead one's watch and refuses relief.", "'I cannot die and they could. That is the whole of the debt.'", "E3PO folds the cloak properly before he hands it on.", "'We shall say the name at the feast. Loudly. That is what feasts are for.'", "'Stay down. That is an order, and also advice. Do not ask which.'", "E3PO is kneeling beside them before the fall has finished falling.", "'Breathe. Slowly. The wall can wait a minute for you.'", "The Commander carries the fallen in himself and tells nobody he did.", "'There is no shame in the stretcher. The shame is in the ones who left you.'", "E3PO presses a cloth to the wound and a coin to the palm. 'For the healer. Pay later.'", "'You went down. You were not left. That is what a Garrison is.'", "The Commander calls for the physic, and the physic comes running. He is that sort.", "'Rest now. The wall is held in your name.'", "E3PO lowers the banner to half-mast and holds it there himself.", "'Brave is a poor consolation. It is the only one I carry.'", "The Commander stands alone at the stone until the lamps burn low.", "'They did the job. The job did not repay them. That is on all of us.'", "E3PO rings the bell once and refuses to say why it sounds so loud.", "'I shall remember them. I remember everything. It is my worst quality.'", "The Commander straightens the cairn stone and speaks to it as to a soldier.", "'Say the name. Say it in the street. Do not let it go quiet.'", "E3PO sends for the clerk and dictates the epitaph himself, word by careful word.", "'Down is not the end of the story. It is the end of the chapter.'", "The Commander lays the fallen's cloak over the gate rail where the wind can find it.", "'The town stands because they fell. Stand, then.'", "E3PO salutes an empty place on the wall until the watch changes."], "viewer_returns": ["'Back, and whole-ish. My favourite kind of report.'", "The Commander counts you at the gate and looks pleased with the number.", "'You came back up. That is the hard half. Sit down.'", "E3PO takes the pack off your shoulder without asking and carries it in.", "'Surgeon, then tavern. In that order, and I shall know.'", "'Good. Now tell me what is down there, and leave the bragging out.'", "The Commander marks you present in his book and underlines it.", "'Everyone who goes down is a name I am holding. Thank you for taking yours back.'", "'Up and breathing. The rest is detail. Eat something.'", "The Commander checks you over for what you have not mentioned yet.", "'I had your name in the book twice tonight. Now it is once. Good.'", "E3PO takes the first watch so you can sleep through the whole night.", "'You owe the town nothing more today. That is an order.'", "The Commander walks you to the surgeon, waits, and walks you to the tavern.", "'Whatever you left down there, leave it down there.'", "E3PO shakes your hand, which costs him a gauntlet and some dignity.", "'Tell me the shape of it while it is fresh. Then forget it on purpose.'", "The Commander marks you back through the gate and looks at the number for a while.", "'Up the stair under your own power. Excellent. Sit.'", "The Commander checks you over, finds nothing broken, and looks almost disappointed on your behalf.", "'You are late, you are filthy, you are here. Two of three is a good day.'", "E3PO puts a cup in your hand before you think to ask for one.", "'Tell the clerk, not me. I shall hear the better version at supper.'", "The Commander marks you through the gate and says the number aloud, pleased.", "'Eat, then report. In that order, or the report is rubbish.'", "E3PO walks you to the guild post and waits outside like a man with nowhere else to be.", "'Welcome back. The wall kept your place warm. Barely.'", "E3PO nods once, which is as much as he nods to anyone.", "'You look dreadful. Good. It means you went somewhere.'", "The Commander hands over a cup and does not ask where you were. He knows by the boots.", "'The stair gave you back. I shall remember that it did not have to.'", "E3PO claps your shoulder and then, quietly, checks you for limbs.", "'Sit. Eat. Then tell me what bit you, so I can warn the next one.'", "'Back on the wall by dawn. Not because I want you hurt. Because I want you home.'", "'Alive. Late. Muddy. Magnificent. Report to the surgeon.'", "E3PO counts the party in, and his shoulders drop an inch he will deny.", "'You were gone long enough for me to compose a eulogy. It was quite good.'", "The Commander hands you a blanket and a cup before the first question.", "'Tell me everything. Then tell it again, slower, to the clerk.'", "E3PO inspects the wounds and approves their placement.", "'Welcome home. The wall kept your place warm. Sort of.'", "The Commander allows the watch to cheer. Briefly. He times it.", "'I never doubted you. I doubted the dark, which is different.'", "E3PO claps once, to hold the line together, and everyone follows suit.", "'Back with loot or without, back is the thing.'", "The Commander reaches the stair in time to see the first boot appear and says nothing, loudly.", "'Eat. Sleep. Then boast. In that order.'", "E3PO marks the roll with a tick and smooths the page twice."], "withdraw": ["E3PO is hauled to the barracks, swearing he is fine.", "The Commander falls back to heal. He will be back before you miss him.", "Too much even for E3PO - he withdraws to the barracks.", "They carry E3PO off the wall. 'A scratch,' he says, bleeding freely.", "E3PO goes down on one knee and the whole wall goes quiet. Then he swears, and it starts breathing again.", "The Commander is carried off still giving orders over a shoulder.", "'Barracks. Briefly.' E3PO lets himself be helped, which costs him more than the wound.", "The Commander is walked off the wall between two guards and complains about both.", "E3PO withdraws, insisting the barracks was his idea.", "They take E3PO's helm off and he asks for it straight back.", "E3PO leans on the wall, decides against it, and is carried anyway.", "The Commander is overruled by his own knees.", "They get E3PO's arm over a shoulder and he insists on taking the other side.", "'Barracks,' says the surgeon. 'Briefly,' says the Commander.", "E3PO leaves the wall under protest and under his own power, mostly.", "The Commander withdraws, and the gate feels taller and thinner at once.", "E3PO goes to one knee, is told to stay there, and loses the argument for once.", "The Commander is carried past the Watch and tells each of them to carry on.", "They shut the barracks door on E3PO and lean on it.", "E3PO withdraws, and the gate bar suddenly looks like a piece of wood.", "The surgeon wins. It takes four guards and a direct order from the surgeon.", "The Commander leaves the wall promising to be dull about it.", "E3PO is helped down the stair, counting the steps to prove he still can.", "They take the Commander off the field, and nobody says the word dying, because it does not apply.", "E3PO goes down on one knee, stands, goes down again, and lets them take him.", "The Commander withdraws, still naming the men who are to hold his place.", "They carry him past the bell and he tells it to behave.", "E3PO is out of the fight and furious about the paperwork of it.", "The barracks door shuts on the Commander. The town counts the hours.", "'Patch me quickly. The door is unattended and I dislike that.'", "'I withdraw. It is not retreat. It is repair. Do not touch the gate while I am gone.'", "E3PO limps to the barracks with exact dignity. A sergeant takes the post.", "'I shall be back before the soup is cold. Probably the second soup.'", "The Commander closes the barracks door gently. That, more than anything, means he is hurt.", "'The Ford will hold. Hold it for me, and I shall hold it for you.'", "E3PO is helped out of the line by two guards who both pretend it is the other way round."], "viewer_roll": {"crit": ["'Now THAT is how it is done. Write it down. Write it twice.'", "The Commander salutes. From E3PO, that is a parade.", "'Were you trained by me? No? Then you are frighteningly talented.'", "'Outstanding. I shall be insufferable about this for a week.'", "The Commander takes off his helm for that one. He does not do that.", "'Twenty. Somebody fetch a scribe, and a chair for me.'", "'That was clean. Do not explain it, you will ruin it.'", "The Commander says nothing at all and simply looks pleased, which is unheard of.", "'I shall put that in the report, and I never write reports.'", "'Twenty. I shall have that read out at the gate.'", "The Commander takes off his helm for this one. That has happened four times.", "'Write the name down properly. Spell it right or do it again.'", "'That was not luck. I have watched luck. Luck is sloppier.'", "The Commander claps once. The sound carries to the wall.", "'Perfect. Do not get used to it, but do enjoy it.'", "The Commander points at you, then at the rest of them. That is the lesson delivered.", "'Twenty. The scar will hear about that one.'", "'I have been doing this a very long while and I would not have done it better.'", "The Commander stops mid-sentence to watch. He does not restart it.", "'That goes in the book in ink. I use chalk for most of you.'", "'Beautiful. Ugly would have done, but beautiful is nice.'", "The Commander tells the whole wall to look. They look.", "'Twenty. Well. I shall allow myself to be impressed for a moment.'", "The Commander takes his helm off to look at you properly. That has happened twice.", "'That one goes in the book under its own heading.'", "E3PO tells the story of your roll to the night watch, with improvements.", "'Do that again. Not now. But do it again.'", "The Commander puts a hand on your shoulder. The guard behind him looks faint with envy.", "'The scar did not eat that one. Nothing could have.'", "'Hold on to the feeling. You will want it on a worse day.'", "'Twenty. Put the quill down, we shall just remember this one.'", "The Commander applauds. It is a parade-ground clap, once, and it carries.", "'That was elegant. Do not ruin it by learning why.'", "The Commander takes off his helm and bows. That is twice this season.", "'That is a story the watch will tell. Let them tell it wrong, it will still be good.'", "'Twenty. I shall write to your mother. I have her address.'", "The Commander salutes you specifically. The whole wall sees.", "'Flawless. Flawless. Say nothing, you will spoil it.'", "E3PO reads out your name at supper and the room stands up without being told.", "'That is drill made into music. I am noting it as music.'", "The Commander puts a hand on your shoulder and leaves it there a beat. That beat is an award.", "'Twenty. We shall not be speaking of anyone else today.'", "'A natural twenty. I have been waiting years to say that I saw it.'", "The Commander stands, salutes, and means every inch of it.", "'Print it. Frame it. Show it to the recruits.'", "E3PO does a small, practised smile. It is the one he saves.", "'Perfect. I will remember this when I am tired.'", "The Commander removes his helm for you. Witnesses fall silent.", "'That is what the drill book dreams of. Well struck.'", "E3PO claps once, and the whole wall remembers how.", "'Magnificent. Nobody tell the recruits it can be done; they would expect it.'", "The Commander bows his head a fraction. In the barracks it becomes a legend by supper.", "'Flawless. I am entering this in the ledger in ink.'", "E3PO nods slowly, the way mountains agree.", "'Take a bow. A short one. We are still at work.'", "The Commander says your name aloud, once, with feeling. The guard cheers."], "high": ["'Adequate. High praise, from me.'", "The Commander nods once. The guild post treats it as a medal.", "'Good hands. Keep them attached.'", "'Solid work. Do it again and I may learn your name.'", "E3PO grunts. From him, that is applause.", "'Well struck. The wall saw it, which is the part that matters.'", "The Commander marks it in his book without comment. The book is the compliment.", "'Better than yesterday. That is the only ranking I keep.'", "'Fine. Again, and do not get clever.'", "'Clean. Unfussy. I approve, and I approve of very little.'", "'That will do nicely, and I will deny having said so.'", "The Commander grunts. The guild has learned to read that grunt.", "'Textbook. My textbook, as it happens.'", "'Keep that up and I shall recommend you for something tedious.'", "'Sound. That is the word. Be sound more often.'", "The Commander gives one nod and moves on. That is the whole award ceremony.", "'No notes. I always have notes.'", "'That is what drill is for. Somebody finally noticed.'", "'Strong work. Now do the boring half as well.'", "The Commander tilts his helm a fraction. The Watch call that the salute.", "'Useful. I would rather useful than splendid, most nights.'", "'Good. Stay alive and that becomes a habit.'", "'Clean work. Boring work. The best kind.'", "The Commander marks it down without comment, which is the comment.", "'That is what drill is for. You may feel smug until supper.'", "'Good. Now do it when you are tired.'", "E3PO repeats your name to the guild clerk, correctly, twice.", "'No notes. Go away.'", "'Steady hands. Keep them.'", "The Commander grunts. The guard translates it as excellent.", "'Clean. Quiet. Useful. The three virtues.'", "The Commander grunts twice. The watch call that applause.", "'Good. Do it tired and it counts double.'", "'A workmanlike swing. The wall likes workmanlike.'", "'That will do. It will do again tomorrow if you ask it to.'", "The Commander makes a small mark by your name. Small marks pile.", "'Reliable. I shall put you where reliable is useful.'", "'Well. Nobody died. I call that well.'", "'You did the boring half first. That is the half I watch.'", "The Commander walks past and does not slow down, which is high praise.", "'Sound work. Sound is the one I write home about.'", "'Keep it like that and I shall learn your name on purpose.'", "'Good throw. The dice are with you. Stay with them.'", "'Better than most. I mention it so you will not ask me twice.'", "E3PO nods approval and does not use the word 'approval'.", "'You are doing what the book says. Do it again, with a little more swagger.'", "'Good. Do that again and I will call it habit.'", "The Commander grants you a half-smile. It is the best on offer.", "'Solid work. Solid is my favourite word.'", "E3PO tips his helm an inch. The inch counts.", "'That will do nicely. I do not say that twice a year.'", "The Commander rates it above average and below perfect, which is where he keeps most things.", "'Steady hand. The guard could use more of those.'", "E3PO nods approval and moves on before it can go to your head.", "'Well rolled. Even I could not have done better. Almost.'", "The Commander files it under 'commendable' and locks the drawer."], "low": ["'Luck is a resource and you have spent yours. Use skill.'", "The Commander looks away politely, which is worse than shouting.", "'We will say the dice were tired.'", "'The dice are not your friend. I am barely your friend. Try skill.'", "'That will do. It will not do twice.'", "'Short, but short still arrives. Push.'", "The Commander does not wince. He has had practice.", "'Not every swing is a story. Take the next one.'", "'We keep the door on days like this too.'", "'The dice have an opinion. Opinions are not orders.'", "The Commander says nothing and hands over a flask, which says plenty.", "'Not your night. Nights end.'", "'You are still standing. That is the only number that counted.'", "The Commander marks it down and underlines nothing.", "'Thin. It landed. Thin and landed beats thick and late.'", "The Commander looks at the dice, then at you, and blames the dice out loud.", "'The scar does not score us. Keep going.'", "'Half a result is still a result. Take the half.'", "E3PO shrugs, which from him is a letter of support.", "'That is the sort of night the Watch is made of. Welcome to it.'", "'You are swinging at the right thing. The rest will come.'", "The Commander changes the subject, loudly and badly, to spare you.", "'The dice do not care about you. I do. Stand up.'", "The Commander says nothing and hands you water. That is the lecture.", "'A poor roll is a cheap lesson. Pay it and move.'", "'You are not unlucky. You are early.'", "E3PO writes it down small, so it takes up less of your page.", "'Again. And this time stop holding your breath.'", "'That cost us little. Make the next one cost them.'", "The Commander looks at the dice, then at you, and decides to blame the dice.", "'Short of the mark. The mark is still there. Try it again.'", "The Commander looks at the dice, then at the sky, then at you, in that order.", "'Not a win. Not a story. The next one will be either.'", "'You landed it. Thin landings are landings.'", "'The dice have a mood. You have a sword. Press on.'", "'Half a result. Take the half. Owe me the other half.'", "The Commander pats the wall, as if asking it to be patient with you too.", "'A poor throw and a standing soldier. I shall take the soldier.'", "'Walk it off. The wall is a good place to walk.'", "The Commander writes it down small enough to pretend it did not happen.", "'The dice counted the throw. I count the soldier. Different ledgers.'", "'The gate does not care about the dice. Neither should you, yet.'", "'A poor throw. A poor throw is only a lesson that has not yet been spent.'", "E3PO nudges the die back toward you. 'Try again, with feeling.'", "'The dice were cold. Be warm. It balances.'", "'Noted. Forgotten. Next.'", "'Not your best. Not your worst. Mostly it was loud.'", "The Commander studies your result, sighs, and offers a spare shield.", "'Rough. Tomorrow is also a day.'", "E3PO pats your shoulder with a gauntlet. It rattles your teeth and your pride.", "'You had the right idea. The dice had other plans.'", "The Commander says nothing, which carries a full sentence.", "'Dust off. Look forward. Do not look at me.'", "E3PO adjusts your stance without a word and steps back.", "'It happens to the best of us. It happens often to the rest.'", "The Commander writes 'tried' in his book, and underlines it generously."], "fumble": ["'I have seen worse. I have not seen worse today.'", "The Commander writes something in his book. It is not your name spelled kindly.", "'Stand up. Dust off. The dice do not get the last word. I do.'", "'Everyone gets one. That was yours. Spend the next better.'", "The Commander sighs the sigh of a man who has seen three hundred years of this.", "'The dice have opinions. They do not have a vote.'", "The Commander puts a hand on your shoulder. It is heavier than the dice were.", "'Nobody is buried for a bad throw. Get up.'", "'That was a dreadful thing to watch. Do it better and I shall forget it.'", "'Right. We will never speak of that. I will, constantly, but we will not.'", "The Commander turns his back so you can get up without an audience.", "'A bad roll is not a bad soldier. Do it again.'", "'I have fallen down more stairs than you have seen. Up.'", "The Commander says your name, which is somehow the worst part.", "'Spectacular. Wrong, but spectacular.'", "The Commander closes his eyes for one second and opens them ready to move on.", "'I shall pretend that was a feint. You will pretend with me.'", "'Nobody is throwing you off the wall. Mostly because I would have to carry you back.'", "The Commander hands you your own weapon back without comment.", "'Thirty years and I still do that twice a winter. Up.'", "'The dice are mocking you. Join in; it takes their power away.'", "The Commander laughs once. It is the only time anyone has heard it.", "'Remarkable. I shall need a moment.'", "The Commander shuts his eyes briefly, the way a man counts to ten in armour.", "'Nobody died. We begin from there.'", "'I have made worse decisions in better light.'", "E3PO takes the weapon off you, inspects it, and gives it back the right way round.", "'The town still stands. Your dignity is a separate matter.'", "'Walk it off. Then walk back.'", "The Commander tells the watch it was the ground's fault. The watch pretends to believe him.", "'That happens. Usually to other people. Welcome.'", "The Commander watches the whole thing and does not blink, which is kinder than blinking.", "'Up. The town pays me to say up. I would say it for free.'", "'Spectacular. Wrong. I shall only remember one of those.'", "The Commander takes your helm off, looks at your face, and puts the helm back on, straighter.", "'I once dropped a sword into a well on a feast day. Up.'", "'Nobody died. Take the morning. Give me the afternoon.'", "The Commander hands you water and turns so the watch will not stare.", "'A bad throw is a cheap lesson. Pay it and move.'", "'If I had a copper for every bad roll I had made, I could buy the ford.'", "The Commander writes something very short in the book and shuts it quickly.", "'The dice win a round. We win the rest of the day. Agreed?'", "'A one. A glorious, thundering one. We shall be telling it at breakfast.'", "E3PO covers his mouth with a gauntlet and visibly fails to cover the smile.", "'The dice have opinions, and today they are rude.'", "The Commander says 'Well' and then nothing for several seconds, which is its own sort of kindness.", "'I will pretend I did not see that. The wall saw it. I cannot speak for the wall.'", "The Commander stares into the middle distance for a very long time.", "'Remarkable. I did not know a sword could go that direction.'", "E3PO closes his eyes and counts to ten. He reaches fourteen.", "'We will call it a training exercise. For you. For the rest of us it is a story.'", "The Commander hands you a mop, gently, as if it were a medal.", "'Disaster is a strong word. I am using three of them.'", "E3PO looks at the sky and asks it, quietly, why.", "'Never mind. The guard has seen worse. Last Tuesday, for instance.'", "The Commander writes your name in the book, then crosses it out, then writes it again, smaller."]}, "tier_up_alt": {"Crossing": ["'Three huts and a river. Every city has an embarrassing beginning.'", "'A fire, a ford, and a stubborn few. I have held worse with less.'", "'Nothing here to guard yet. I guard it anyway. Practice.'", "'The ford is wet and the fire is small. Neither has gone out yet.'", "'The rope is frayed and the ford is cold. I will see the first cart across.'"], "Hamlet": ["'Chimneys. Chimneys mean people who intend to stay.'", "'A hamlet. It has a name and a dog. It is nearly a town.'", "'Walls will follow the roofs. They always do. I am prepared.'", "'A hamlet keeps its own count. I have started mine at the well.'", "'Somebody has hung washing between two huts. That is a hamlet, plainly.'"], "The Guild Post": ["'The guild has a door and a ledger. Now it can be disappointed on paper.'", "'A post, a roster, a stamp. The paperwork of heroism begins.'", "'Somebody will sign up who ought not to. That is how it starts.'", "'The door has a latch now. The road never gave us one.'", "'A bench by the door for those waiting to be turned away. The post is open.'"], "Village": ["'A village. Now we have something to lose, and I like that. It sharpens a man.'", "'Smoke from forty chimneys. Forty reasons to hold the road.'", "'We have a green and a well. We shall be defending both.'", "'Roofs on every side. A village is hard to carry off, which I count in its favour.'", "'A lane, a green, a duck pond. I did not expect to guard a duck pond.'"], "Market Day": ["'A market. Now thieves have somewhere to be, and I know where to stand.'", "'Stalls, scales, and the hum of coin. The gate will be busy.'", "'Traders bring wealth and weather. I prepare for both.'", "'The scales are honest on a good day. I watch them on the other kind.'", "'Trestles at dawn and a crier by noon. I shall walk the rows twice.'"], "The Chapel": ["'A chapel bell. Now the dead have an hour to rest in, and a reason to.'", "'The priest has a roof. The roof has a vow. I shall be on the steps.'", "'A chapel. I do not pray. I stand outside it, which counts for more.'", "'The bell hangs low and the step is worn. People are using it already.'", "'The chapel has a bell and a bench. I shall stand at the back, where I can see the door.'"], "Craft Row": ["'A row of smithies. Good. Steel is the only argument that wins.'", "'Hammers from dawn. I sleep better on the sound of it.'", "'The craftsmen have their own street. The guard shall have its own corner.'", "'Good iron, good timber, a queue at every door. Work holds a town together.'", "'Sparks at the forge door and sawdust in the lane. The row is busy, and I approve.'"], "The Garrison": ["'A garrison. At last a proper barracks. I shall have my own bed, though I will not use it.'", "'Bunks, a muster yard, a standing watch. Now we are an army with ambitions.'", "'The garrison is raised. I shall say a few words, and you will wish I had said fewer.'", "'The yard is trodden flat. Men who drill here will know the ground in the dark.'", "'A bunk, a bowl and a spear apiece. It is not much, and it is enough.'"], "Market Town": ["'A market town. The roads will fill. So will the ledgers, I fear.'", "'Carts at every gate and coin in every pocket. Keep a hand on your purse and mine on my sword.'", "'Everyone is passing through. Everyone is passing something along.'", "'Painted signs and a toll post. We look like somewhere worth the toll.'", "'The square is paved and the inns are full. I count that as a good week.'"], "The First Wall": ["'A wall. A true one. I have waited years to lean on something that leans back.'", "'Stone, finally. Now I shall have something to stand beside while I stand.'", "'The First Wall. I walked its length twice before it was dry.'", "'Pale mortar, sharp corners. Give it a winter and it will look always to have stood.'", "'The gate swings true. I tried it three times and it did not once complain.'"], "Walled Town": ["'Walled, gated, and watched. Bellmire at last has a shape.'", "'A walled town now. Enemies shall have to be creative, and I shall have to be pleased.'", "'The walls hold. The people feel it. That is half the defence, and the cheap half.'", "'Lamps on the gate and glass in the hall. We have grown something worth the lamps.'", "'The watch changes on the bell now. Nobody has to be told twice.'"], "City in all but Charter": ["'A city in all but a paper. I shall wait for the paper. I have waited for worse.'", "'Everything but the seal. The charter will arrive when somebody remembers to ask.'", "'Bellmire. A city by every measure save the clerk's. I stand on the same gate I started on.'", "'Bell, banner, glass and a paved street. Only the seal is missing, and I am patient.'", "'A lamplighter on the street at dusk. The city can afford one, and I like him.'"]}, "tier_up_alt2": {"Crossing": ["'Two planks and a rope. I have defended less and been thanked for it.'", "'A ford is a decision. Somebody made it here. I shall see it kept.'", "'Nothing to take yet. That will not stop anyone trying.'", "'A cookfire and a wet dog. It is a start, and I have started worse.'", "'One lantern on a post. I will take the first watch and see if it holds.'", "'Boot prints in the mud, going both ways. Someone has come, and someone has stayed.'"], "Hamlet": ["'A well, a pen, a lean-to. People who build a well mean to drink from it for years.'", "'Smoke at dawn. I like a place that wakes up on purpose.'", "'The children have found the ford. Someone ought to show them where it ends.'", "'A hamlet. I shall learn the dogs by name first. They are the real watch.'", "'Someone has patched the roof twice. People who patch mean to stay.'", "'A third hut and a second well bucket. Growth looks like this early on.'"], "The Guild Post": ["'A stamp on a ledger. It will outlast the first three heroes, I expect.'", "'The door has a bell on it. Good. I want to hear who comes in.'", "'A board for notices, and nobody yet to read them. That changes.'", "'Sign here, bleed there. I shall tell the recruits about the second part.'", "'The ledger has a lock now. A town that locks its book trusts itself less and its trade more.'", "'A rack for swords by the door. Leave yours there, or I will take it.'"], "Village": ["'A green, a well, a fence line. Something is worth walking round at night now.'", "'Forty chimneys. I counted twice because I did not believe the first.'", "'A village keeps a watch because it has bread worth stealing.'", "'I know the names on every door. That is the thing a wall cannot do.'", "'A baker, a smith, a path worn to both. I know where to stand.'", "'A fence round the green. Fences keep the sheep in and the worry out.'"], "Market Day": ["'Scales on every stall. I shall learn which ones lie.'", "'Coin changes hands and so does trouble. I stand where I can see both.'", "'The caravan masters ask for me by name now. I did not ask for that.'", "'Market day. Loud, crowded, and not one cart unguarded. Good.'", "'A drover owes me a favour and a goat. I have not decided which to collect.'", "'The fishwife and the baker have started a feud. Trade is thriving.'"], "The Chapel": ["'The bell has a rope and the rope has a boy. That is a bell with a future.'", "'A roof for the dead and a pew for the tired. Both will be used.'", "'The priest asked for a guard on the door. I said the door was already guarded.'", "'Candles in the window. Somebody will see them from the road and know the way.'", "'Somebody swept the steps before dawn. I did not ask who. I will leave them to it.'", "'Somebody has mended the bell rope with good hemp. The bell will be rung properly now.'"], "Craft Row": ["'The row smells of hot iron and fresh bread. I would defend either.'", "'A glassblower, a cooper, a smith. Everything a siege needs, and nobody planning one.'", "'Apprentices run between the shops. Quick feet. I will use them.'", "'Honest work, three streets of it. I know what a raider sees.'", "'The signs are painted. A shop that paints its sign has stopped worrying about next week.'", "'The tanner is downwind and the baker is upwind. Whoever laid it out was wise.'"], "The Garrison": ["'Whitewash on the barracks. Somebody was proud of this. Good.'", "'A yard, a rack of spears, a roster. The Watch has a home now and a bad habit of staying in it.'", "'Drill at dawn, stew at noon. A garrison runs on two things and I have both.'", "'Real beds. I shall pretend not to notice who sleeps in them.'", "'New boots on the stair and a full rack by the door. The Watch is not short of anything now.'", "'The yard has a post for target work. I have already counted the splinters.'"], "Market Town": ["'Cloth, salt, iron, wine. The road brings all of it and a few things we did not order.'", "'There is a toll house now. Even the thieves complain about the prices.'", "'The inn has a second floor. Somebody has money to spend on sleeping.'", "'Painted shopfronts. A town that paints its doors expects to be around.'", "'Two inns and a rival for each. That is how I know the town is real.'", "'A second toll house. The road is doing well, and so is the purse.'"], "The First Wall": ["'Mortar still wet in the north run. I walked it anyway.'", "'The gate has a name. A town names the things it means to keep.'", "'Masons on the scaffold, bells on the hour. This is what a promise looks like built.'", "'The wall is not high. It is not for height. It is for the people inside knowing where it stops.'", "'The first stone is set at the gate. I stood by it until the mason waved me off.'", "'The north stair is done. A man can reach the top without praying.'"], "Walled Town": ["'Banners on the towers, lamps on the wall. We have been seen from the road for a mile.'", "'A garrison, a gate, a market, a bell. The pieces fit. I do not say that lightly.'", "'The wall will be tested. That is what it is for. The gate is ready.'", "'Good stone, good timber, good people. I would not trade the set.'", "'Torches at every tower. A raider counts them and goes the long way round.'", "'Painted doors and swept steps. The town is proud, and so am I, quietly.'"], "City in all but Charter": ["'Glass in the windows and lamps in the streets. The charter can take its time.'", "'Seven bells now, and every one rung on time. That is a city in my book.'", "'I held the ford when there was no wall. I hold it now with all of this behind me. It is better.'", "'Whatever the clerks call it, the gate is the same gate. The door is kept.'", "'Paved from gate to bell. The mud has been moved and nobody misses it.'", "'Folk here complain about the noise. A quiet town would have nothing to complain about.'"]}}, "lord_intros": {"hollow_king": "The braziers in the hall burn blue, and then burn cold.", "grubmother": "The floor is wet, and getting wetter.", "rattling_host": "Somewhere ahead, something counts its own bones out loud.", "nightwing": "Every torch on the floor gutters at once.", "gravewyrm": "The dungeon was built around this, and it knows it.", "ossuary_lord": "It has waited a very long time. A little longer is nothing.", "pale_duchess": "A lady laughs somewhere ahead, very politely.", "mourncoil": "Breath steams. Then the steam freezes."}, "unique_intros": {"gnawbone": "The walls squeal.", "mother_silk": "The threads across the doorway are new.", "weeping_bowman": "A string twangs in the dark, and something weeps after it.", "cinderjack": "Someone has been playing with the firepits.", "kept": "A voice the guild knew calls a name the guild remembers."}, "disasters": {"volcano": {"begin": "The mountain above the scar wakes - ash on the wind, and the sky goes copper.", "during": ["Ash falls on Bellmire; the sun is a dull coin behind the smoke.", "The river runs grey, and the fish float up dead.", "Cinders tick off the roof-tiles all night; nobody opens a shutter.", "The crier reads the day's news through a cloth over his mouth.", "The ash drifts into the grain store through a gap nobody knew was there.", "Sheep come down off the high pasture coughing, and do not go back up.", "The chapel bell rings muffled, packed with grey.", "Children write their names in the ash on the shutters. By morning it has written over them.", "A cart leaves two clean ruts in the grey, and nothing else does.", "The guild post sells cloth masks and is out of them by noon.", "Lamps are lit at midday; the copper sky gives nothing to work by.", "Ash sits a finger deep on the chapel steps and is swept twice a day.", "Grey settles on the market bread, and the bread sells anyway.", "The high pasture is gone under ash; the shepherds bring everything down.", "Ash falls like grey snow and the cookfires are put out to save the air.", "The mountain speaks again and every bell in Bellmire answers it badly.", "Carts queue at the Ford with everything a household can lift.", "The water butts are skimmed twice a day and still run grey.", "A roof goes in under the weight of its own ash, and nobody was under it.", "The crier's voice carries badly; the ash eats it before the far side of the square.", "The guild post weighs ash out of the grain and charges for honest weight.", "Every doorstep is swept, and every doorstep is grey again by dusk.", "The forge works blind, the smoke of its own making lost in the bigger smoke.", "Bellmire counts the flasks early this week, because the lamps burn all day.", "A crust of ash forms on every water barrel by noon.", "The forges damp down - no sense feeding a fire the mountain is already feeding.", "Children are kept indoors; a mask of linen goes with any errand.", "Horses baulk at the grit and will not be led out of the stable.", "The guild post marks a line through market day.", "The clapperless bell wears a cowl of grey by evening.", "Ash lies in the well-rope and the bucket comes up gritty.", "The mill-wheel turns slower, clogged with grey.", "Nobody can tell noon from dusk; the lamplighter gives up.", "A hen lays an egg dusted pale as flour.", "The smith spits grey and keeps hammering, for spite.", "Fine ash in the ale. The tavern charges the same.", "Ash lies on the washing line, and on the washing.", "The Watch wear wet rags over the face and call the hours hoarse.", "Ewes stand in the pens with grey wool and will not eat.", "The bellringer climbs the tower by feel; the lamps do not carry in this.", "Ash on the washing before it is dry. The washing is brought in and shaken.", "The mountain mutters. The dogs have gone under the cart-sheds and will not come out.", "Grey on every sill, grey on every hat. The sweeps have given up.", "Ash in the well-bucket, ash in the soup. The market opens anyway.", "Roofs are raked clean of ash before the next rain makes it cement.", "The ash lies on the market stalls and the stallholders sweep it into piles.", "The mountain mutters all night. Nobody sleeps well, and nobody says so.", "A dull red line shows on the ridge after dark."], "pass": "The mountain settles. Ash greys every roof, but the air clears.", "cost": "A buried harvest and sickened livestock; the worst-hit district must be rebuilt.", "begin_alt": ["Grit on the tongue before dawn - the mountain is awake, and the sky turns copper.", "The mountain clears its throat. Ash comes down on Bellmire like slow snow.", "Ash on the wind out of the high country. Shutter the stores.", "The mountain wakes above the scar, and the first ash reaches the square by noon.", "Copper sky, grit in the water butt. The mountain has started.", "Smoke stands over the high country in a column, and the column is leaning this way.", "The mountain opens, and the sky over Bellmire turns the colour of a bruise.", "Ash on the wind before dawn - the mountain has decided something.", "The high country lights from underneath, and the wind brings the first grey.", "Thunder with no cloud. The mountain is clearing its throat again.", "The water butts skin over grey before breakfast. It has started.", "A red seam opens on the mountain's shoulder and the sky closes over it.", "The mountain lifts a column of smoke, and the column points at Bellmire.", "First ash by first light. The crier is told to speak through cloth.", "The high pasture goes under grey before the shepherds are awake.", "The mountain burns somewhere inside itself, and Bellmire gets the smoke.", "The mountain sends its warning on the wind - grit between the teeth before the sun is up.", "Copper sky. Copper taste. The scar is not the only thing in Bellmire with a temper.", "Ash in the mornings' bread before anyone has baked. The mountain is lit.", "The sky above the mountain goes the colour of a struck forge, and holds there.", "The watchman on the north wall whistles once and points. That is enough.", "A tremor runs the Ford, and the mountain answers with smoke.", "Every dog in Bellmire howls at the same mountain, the same minute.", "A tremor in the cups, a rumble in the floor, and the peak lights red.", "The scar's old neighbour wakes, and has opinions about the town.", "A thump from the mountain, a second, and then the sky is the wrong colour.", "Ash drifts down at noon. By dusk it is deep enough to track a boot in.", "The mountain above the scar clears its throat, and it is not a small throat.", "Ash on the washing line, and nobody takes it in.", "The mountain talks all night, low, and the dogs will not settle."], "pass_alt": ["The mountain goes quiet. Bellmire shovels grey off its roofs and breathes clean.", "The ashfall stops. Every rooftop wears a winter nobody ordered.", "The sky loses its copper. The sweeping will take a month.", "The column over the mountain thins and comes apart. It is finished.", "The last grey flake lands. Bellmire starts at the roofs and works down.", "The air comes clean again, one street at a time.", "The mountain quiets. Ash lies a thumb deep on every roof that is left.", "It is over. The town digs itself out grey to the knee.", "The seam on the mountain closes. The shovels come out and stay out.", "No new grey since dawn. Bellmire counts its roofs and starts lifting.", "The smoke stands straight again, then not at all. It is done.", "The sky lets the sun through, thin and ordinary, and the town cheers it.", "The ash stops. Every gutter in town is packed and every gutter gets dug.", "The mountain banks its fire. Grey to the knee, and all of it to move.", "Clean air off the river at last. The grey goes back up the hill in carts.", "It is over. The grain store is opened and the counting starts.", "The mountain holds its breath. Bellmire does not, and scrubs.", "The ashfall thins to nothing. The brooms come out before the sun.", "A clean wind off the Ford, at last, and the roofs give up their grey.", "The sky goes blue again - grudgingly, like a debt paid.", "The forges wake. The smiths test the air and nod.", "Bellmire sweeps its own eaves and calls it a holiday.", "The last cinder ticks out. Bellmire shakes its hats and starts sweeping.", "The sky pales from copper to honest grey. Folk breathe, and cough, and breathe.", "The mountain sleeps again. The town does not trust it, and shouldn't.", "The ash stops falling. Every roof is grey and every well needs skimming.", "The mountain goes quiet. The sun comes back, small and white.", "The last cinder ticks down. The town gets out the brooms.", "Ash lies in the gutters. The Watch sweeps it from the bridge and says nothing.", "The mountain quiets. Bellmire shakes out its blankets."]}, "fire": {"begin": "Fire in Craft Row - a forge banked wrong, and the wind unkind.", "during": ["The bucket line runs from the river; the Watch beats at the flames.", "Smoke rolls over the square as the smiths' roofs go up.", "Craft Row is a tunnel of heat; the Watch wets the next roof down and waits.", "Somebody's apprentice runs back in for the tools and is dragged out again.", "The wind turns, and the bucket line turns with it, cursing.", "A roof-beam goes down and the whole square flinches.", "They pull a smith off his own forge; he fights them the whole way out.", "Sparks ride the night air toward the thatch, and every eye follows them up.", "They pull down the shed between the forge and the next roof to starve it.", "Buckets come up the line faster than hands can empty them.", "A smith's tools glow in the ruin, too hot to carry for an hour.", "Somebody counts heads in the square, twice, and then a third time.", "The wind drops, and the bucket line gains a yard on it.", "Soot comes off the Row and settles on the washing three streets away.", "The chapel bell rings itself hoarse and nobody is spare to stop it.", "They run a wet line of cloth along the next row and dare the fire to cross it.", "A child is handed up the bucket line and over the heads to the far side.", "The bucket line runs from the river to Craft Row and does not break.", "A roof is pulled down on purpose, to stop the fire using it as a road.", "Soot in the bread, soot in the ale, and the market sells both.", "The smiths stand in the square with their tools and nowhere to put them.", "The chapel bell rings for the line to change hands.", "The guild post hands out wet sacking and writes down every one.", "Somebody carries the ledgers out before the furniture, and is thanked for it.", "Sparks ride the wind as far as the chapel roof; a boy on the bellrope watches for them.", "Doors are left wide so the bucket line runs through, not around.", "Someone's cat is handed out a window, cursing.", "A second row catches - the wind has made up its mind.", "The apothecary pours his own water and shuts the door against the smoke.", "A ledger is thrown from a shutter and lands open in the mud.", "The bucket line runs from the well to the Row, and nobody rests.", "Sparks hop the lane onto a dry thatch. A shout, a splash, a close one.", "The smiths drag anvils out of the heat like wounded friends.", "Smoke rolls over the market; the crier calls the wards by name.", "A roof beam goes with a sound like a great door closing.", "The bell clangs fire-time and every hand in town answers.", "The wet-sack line holds the lane; the smiths wet their own doors and stand on them.", "A thatch goes up in one breath and the lane leans back from it.", "The bucket line has been passing for an hour. Nobody has said a word.", "Coal-dust is carried out of the cellars before it can be a second fire.", "The smiths drag their anvils into the lane so the roof will not have them.", "A shutter burns off its hinge and drops. Nobody looks up from the line.", "The well at the corner is dry by noon. The river line begins.", "The line passes buckets hand to hand until the hands are raw.", "Somebody keeps the tally of lost tools aloud, to keep from counting anything worse.", "Buckets pass hand to hand along the lane, and nobody asks whose roof it is.", "The smell of smoke is in the bread.", "Someone stands on a roof with a wet sack and keeps standing there."], "pass": "The fire is out. A row of workshops is char and cinder.", "cost": "Buildings in one district burned down and rebuilt from nothing; the smiths sit idle until then.", "begin_alt": ["Craft Row is alight - a banked forge, a bad wind, and no rain since market day.", "Fire. The word crosses the square faster than the smoke does.", "Flame in the workshops, and the Watch are up before the bell is.", "A roof in Craft Row takes light, and the wind takes an interest.", "The forge was banked wrong, and Craft Row is paying for it.", "Fire in the workshops. The square fills before the bell is finished.", "A spark finds the thatch, and thatch has no patience at all.", "Fire in the Row - and the wind had been waiting all week for it.", "Fire in Craft Row, and the wind has picked a direction.", "Smoke off the workshops, and the bucket line forms before the bell.", "A forge went up with the wind behind it. Craft Row is burning.", "Flame in the roof-thatch, and the roofs here touch.", "Fire takes a workshop, then its neighbour, then it stops asking.", "Sparks in the thatch and no rain since the thaw. Craft Row is alight.", "The bucket line is out before the smoke clears the ridge-tiles.", "A banked forge woke in the night. Craft Row is the colour of a forge.", "Smoke on the Craft Row wind - a forge banked wrong and a day that will not forgive it.", "A shout from the row, and then a louder one. Fire finds words faster than most.", "The chapel bell goes before the alarm bell does. Somebody there has a nose for it.", "Craft Row lights up at the end nearest the river - which is lucky, and not enough.", "The wind turns, and Bellmire learns the word for it again.", "Fire. The bucket line is already forming by the time the call is through.", "A glow in the wrong window - the Row's banked forge is no longer banked.", "The wind turns, and the spark finds the oak shavings. Bellmire runs.", "Smoke at the Row, and the first bucket already empty.", "A bellows spark and a dry lane. Craft Row has about a minute's warning.", "Smoke from the nail-maker's, and then from the wheelwright's next door.", "Fire in Craft Row at the dinner hour, when every hearth is lit and every hand is at table.", "Smoke over Craft Row before the noon bell, and the bell is rung early.", "A spark, a dry roof, and the Row is on its feet shouting."], "pass_alt": ["The last roof falls in and stays down. The fire is finished.", "The flames are beaten out at the row's end. What is left is char and cinder.", "It is over. Craft Row smokes, and the smiths stand looking at it.", "They beat the last of it out at the Row's end as the sun comes up.", "The fire is done. The Row stands in black timber and nobody speaks.", "Out at last - and the count of people comes back whole. The buildings did not.", "Black beams, white ash, and the bucket line still passing nothing.", "The fire gives up before the town does. It usually does.", "The last of it is beaten out. Craft Row is black, and standing.", "The fire is put down at the lane's end. It took the row and stopped there.", "Wet black timber and no flame. The smiths start again from nothing.", "It is out. Bellmire counts the roofs it has left and gets to work.", "The bucket line stands down. The row is ash, and nobody is missing.", "The wind turned, and the fire had nowhere to go. It is finished.", "Rain, late and welcome. The fire drowns in it.", "Out by morning. The guild post opens its ledger on what is owed.", "The last wall falls and takes the fire with it. Bellmire breathes out.", "The row is black and wet. The Watch sits down where it stood.", "Smoke drifts off the Ford. The tally begins.", "The flames are out. The silence after is loud enough for everyone.", "A roof falls in at dawn and nobody flinches - the fire was finished hours ago.", "The buckets go back to the wells, one by one, dented and sooted.", "The last roof falls in, and the flames have nothing left to eat.", "Rain would have helped. Grit and sweat did the work instead.", "The Row smoulders to black. The smiths count their tongs.", "The fire is out. The Row is black to the lane's edge and no further.", "It burns down to embers by noon. The smiths walk in and kick the ash for iron.", "The last wet sack goes down on the last hot beam. Done.", "The last ember is drowned. The smiths walk the char and count what is left.", "The smoke thins. The bucket line sits down where it stood."]}, "drought": {"begin": "No rain since the thaw. The river drops, and the wells go shy.", "during": ["The crops stand yellow and brittle in the field.", "The queue at the well starts before dawn.", "The mill-wheel stands still in a riverbed of stones.", "Dust comes off the fields in sheets and settles on the market bread.", "The well rope goes down further each morning and comes up lighter.", "Dust walks the cart-track where the mud used to be.", "The miller stops the wheel. There is no water to turn it.", "Cattle are driven to the Ford and find it ankle-deep.", "The Ford can be crossed dry-shod, and nobody is pleased about it.", "Water is carted from upriver and sold by the bucket.", "The fields crack into plates you could lift out whole.", "The chapel prays for rain at every bell, and the bell is busy.", "Thunder at dusk and no rain under it. That is the cruellest part.", "The garden plots are given up so the grain can drink.", "The river shows its bones at the Ford and the ferryman walks across.", "Water is rationed by the bucket and counted by the chapel.", "The fields crack open wide enough to lose a boot in.", "The well-rope is spliced longer, twice.", "Cattle are walked to the river and walked back thinner.", "The millrace is a mud lane; the miller sits in his own doorway.", "Dust comes off the market floor and settles on everything for sale.", "The chapel is full, and nobody is pretending otherwise.", "Water is rationed by the bucket, and the counting is done in public.", "The grain is cut early and short, because waiting costs more than cutting.", "The Ford shows gravel where it used to show fish.", "The brewer waters the ale and does not pretend otherwise.", "Beasts of the field crowd the one pond left on Bellmire's common.", "The guild post moves the market an hour earlier, out of the worst of the sun.", "The miller says the wheel will not turn by week's end, and he is counting.", "Dust rises off the road to the Ford as if the road itself was walking.", "The well-keeper doles out water by the cup and glares at the sky.", "The river shows its stones, and the children walk across.", "Cracks run through the field like old script.", "A cow stares at an empty trough with real reproach.", "The brewer waters nothing and sells less.", "Dust devils walk the fallow, tidy as sweeps.", "The well-rope comes up short and the bucket comes up half.", "The cattle stand at the dry river and look at the town.", "The water ration is chalked on the post each dawn, and each dawn it is smaller.", "Dust on the loaves, dust in the ale, dust in the prayers.", "The mill-wheel stands. The miller sits on it and mends nets.", "A child is sent for water and comes back with a cupful. It is enough, today.", "The weathervane points at nothing. It has pointed at nothing for a week.", "The water-carts go round twice a day, and the Watch walks beside them.", "Cracks in the field-clay you could lose a boot in.", "The well bucket comes up half full and is shared three ways.", "Even the frogs have gone quiet.", "The reeds at the Ford rattle where they used to whisper."], "pass": "Rain, at last. The river climbs, and Bellmire drinks easy again.", "cost": "A harvest cut to nothing and thinning livestock; morale sinks until the wells fill.", "begin_alt": ["No rain since the thaw. The fields crack, and the river shows its bones.", "The sky stays empty. The wells go shy and the Ford goes shallow.", "A dry season settles on Bellmire and shows no sign of leaving.", "The thaw was the last of the water. The wells are shy already.", "Weeks of clear sky, and the river shows more stone every morning.", "No rain, no cloud, no promise of either. The fields begin to crack.", "No rain since the last market, and the wells are answering slowly.", "The river drops a hand's width a day and nobody says the word yet.", "No rain since the thaw. The wells are asked, and answer slowly.", "The river shows its stones. The fields crack in straight lines.", "Dry weeks stacked on dry weeks. The well-rope goes down further each day.", "The Ford is walkable in boots. That is not good news.", "The grain stands short and pale, and the sky stays clear.", "The wells go shy, and the queues at them get long and quiet.", "A dry wind off the high country, every day, for too many days.", "The river narrows to a lane of water. The millrace runs on nothing.", "The sky holds a hard blue, and the almanac is wrong by ten days.", "No rain since the thaw. The crops are already saying so with their colour.", "The wells answer slower every morning. One answers not at all.", "The Ford drops a hand in a week and keeps dropping.", "The wind off the plain is dry as oven-brick, and stays.", "Noon shadow under the chapel eaves goes short, and sharp, and long.", "The thaw ended and the sky shut like a book.", "Another cloudless dawn, and the well-rope comes up shorter.", "The river drops a hand's width and keeps its counsel.", "A dry month, and then a second. The river shows its stones.", "The sky stays blue and the fields do not thank it.", "The mill stands idle. The river will not turn it.", "The Ford is stones now, and the children walk it dry.", "Every well has a rope hanging in it a little longer than last week."], "pass_alt": ["Rain. The whole town stands out in it and lets it happen.", "The river climbs back up its banks, and the wells answer again.", "The drought breaks in one grey afternoon. Nobody complains about the mud.", "It rains a day and a night, and nobody works through any of it.", "The wells answer on a short rope again.", "The river takes its stones back under, and the mill wheel turns.", "Rain at last, and the whole town stands out in it like fools.", "The wells come back. The fields will take longer and everyone knows it.", "Rain at last, straight down and all night. The wells come back up.", "The river finds its banks again. The mill wheel turns without complaint.", "Three days of rain. Bellmire stands in it on purpose.", "The cracks in the fields close. The wells are deep again.", "It breaks in the night - rain on the tiles, and nobody sleeps for listening.", "The sky finally pays what it owed. The wells are sweet again.", "Water over the stones in the river, and the Ford a ford again.", "The drought lets go. The fields are late, but they are alive.", "Rain on the roofs. Bellmire sits down in it and does not move.", "Thunder first, and then the gift. The brewer measures again by evening.", "The Ford climbs a hand overnight, and another by morning.", "The crier has nothing to say. The rain is saying it.", "A whole day of weather, and no one complains of mud.", "The wells answer at first draw. Bellmire drinks like a town that remembers thirst.", "Rain on the thatch. Folk stand in it, faces up, like fools and happy.", "The first puddle in a month is mobbed by chickens.", "The wells chuckle again; the keeper stops rationing and starts smiling.", "Rain at last, on the third night. People stand out in it.", "The river runs again, brown and low, and the mill-wheel groans round.", "The wells fill a hand at a time. Nobody wastes a drop yet.", "The first rain falls on the dust and the dust drinks it all. Then the second rain.", "Wells fill from the bottom. Bellmire stands in the street with its mouth open."]}, "famine": {"begin": "The barns are near bare, and spring is a long way off.", "during": ["Rations at the guild post; the thin get thinner.", "A copper will not buy bread that is not there.", "The guild post weighs every portion and still sends people away short.", "Children are fed first, and the adults have agreed not to discuss it.", "The barn is measured twice a day now, and the number never improves.", "The guild post cuts the ration and does not meet anyone's eye.", "Folk eat the seed grain, which is tomorrow eaten today.", "A family leaves for downriver in the dark, so nobody has to say goodbye.", "The tavern serves broth and calls it broth, which is honest of it.", "Snares go out along every hedge and come back empty more often than not.", "The guild post weighs a child's ration against a man's and gives both to the child.", "Folk eat what the hens were owed, and the hens stop laying.", "The market board is bare, and the stallholders stand behind it anyway.", "Nobody talks about the dogs. There are fewer of them.", "The grain is measured in front of witnesses now, every morning.", "People eat the seed corn and do not discuss what that means for spring.", "The chapel door stays open all night and the queue does not shorten.", "Bread is weighed in front of the buyer, every loaf, no exceptions.", "The seed corn is guarded, because eating it ends more than this winter.", "The market has stalls and no goods; people come anyway, for the company.", "A household gives up its laying hen and the street notices.", "Soup from the chapel, thin and hot and gone in an hour.", "The guild post lends against next year's harvest and charges for the doubt.", "Nobody speaks of the stores above a murmur, as if loudness would spend them.", "The guild post rations by name, and the clerks keep the names honest.", "Bread in the market is a quarter-loaf and a short apology.", "The chapel kitchen cooks a thin stew and keeps the fire up.", "Children are sent to the river with lines and told not to come back empty.", "A cat is missing from Craft Row, and nobody will say.", "The Ford is dragged for anything that has a mouth and a scale.", "The baker's window holds a single loaf, and a guard.", "Soup is mostly the word soup.", "The last pig is named, which is a bad sign.", "Folk trade boots for barley and think it a bargain.", "A hungry quiet settles on the market; haggling is too much effort.", "The granary-keeper counts the sacks, and counts them again.", "The soup is mostly water now, and everyone says it is good.", "The Watch walk the grain store in pairs. There is little to guard, and it is guarded.", "A cart of turnips from the next village is met at the gate by half the town.", "Belts are taken in. The tailor has never been busier or paid less.", "The baker bakes half loaves and does not say why.", "Seed-grain sits in the chapel under lock. Nobody argues about it.", "The old eat second, and last. They have asked for it that way.", "The ration-board is chalked fresh each morning, shorter each time.", "Somebody gives a child their own crust and pretends to be full.", "The baker bakes less and charges the same, and the queue is orderly.", "Thin dogs sit outside the butcher's and are not chased off.", "The pot on the chapel step is stirred longer and filled less."], "pass": "The first harvest comes in, and Bellmire eats again.", "cost": "The town shrinks as the weak are lost; no growth until the barns refill.", "begin_alt": ["The barns are near bare. Measure the grain - there is not much to measure.", "Winter has outlasted the harvest, and Bellmire starts counting mouths.", "The stores run down to the bottom boards, and spring is a long way off.", "The barns are down to the boards, and the thaw is nowhere in sight.", "The guild post opens the stores early, which means the stores are nearly done.", "Bellmire starts measuring what is left in days instead of sacks.", "The stores are opened early, and the count is worse than the rumour.", "There is not enough grain and there is no polite way to say it.", "The barns are swept, and the sweepings are weighed.", "The grain store is opened and the bottom of it is visible.", "Short rations named out loud in the square, so nobody can claim surprise.", "The barns will not reach spring, and spring knows it.", "MEASURE THE GRAIN, says the hall, and the measure comes up wanting.", "The last full sack is counted, and the counting is written down.", "Bread by the ounce from today. The crier says it twice.", "The stores are thin, the season is long, and the arithmetic is public.", "The barns echo. Measure the grain - it is not the measure you wanted.", "The last cart of autumn was lighter than the first. Now the barns say what that meant.", "Winter is longer than the harvest was. Bellmire does the arithmetic out loud.", "The miller stops grinding before the bell. The wheat is counted, not weighed.", "The guild post has a new hand on the ration ledger, and his sleeves are rolled.", "Bread is sold by the slice at the bakers', and the baker is not happy about it.", "The bins echo. The reeve writes a very short report.", "Winter's stores run out before winter does.", "The cellar door opens on bare shelves and a surprised mouse.", "The last sacks are counted and the count is short.", "Winter ran long and the barns ran out first.", "The bread gets smaller by the week, and the price stays the same.", "The bakers bake thin loaves and say nothing about it.", "Barn doors stand open because there is nothing in them worth the lock."], "pass_alt": ["The first cart of grain comes in. The square goes quiet, then very loud.", "The barns fill. Bellmire eats a whole meal and remembers how.", "The harvest lands. The hungry season has a last day, and this is it.", "Grain in the barns. The ration is lifted, and the queue breaks up laughing.", "The harvest is in, and the town eats until it is slow.", "The hungry season ends on an ordinary afternoon, with a cart.", "The carts come in loaded, and the counting starts again - upward, this time.", "It breaks. Thinner town, same town.", "The carts come in loaded. The barns have a floor nobody can see again.", "The first full harvest. Bellmire eats, and keeps eating.", "The rations end. The crier reads the new weights and the square is loud.", "Grain downriver, grain in the store, and the measure honest again.", "The hunger lets go. The barns are stacked past the beams.", "Bread back to the loaf from the ounce. It is a small sentence and a large day.", "The stores refill. The thin faces stay thin a while, and then they do not.", "It is over. The grain is measured and the measure is good.", "A cart of grain through the gate at dawn. The square goes quiet, and then not.", "The first harvest comes in short of plenty but far of hunger, and that is enough.", "The barns fill a hand a day. Bellmire lets its belt out a notch.", "Bread back to the loaf at the market, and a crowd to witness it.", "The chapel pots are put away. The cooks sit down for the first time in a month.", "The Ford gives up its fishing lines and the children run home empty-handed and proud.", "Carts of grain roll in; the market smells of bread for the first time in weeks.", "The first green shoots draw a crowd, and some quiet weeping.", "A full pot on every fire, and nobody says it aloud, in case it spoils.", "The first real loaf in months comes out of the oven, and the street smells of it.", "The barns hold grain again. Nobody counts it aloud, in case it listens.", "The thin are fed first, and by month's end there are fewer of them.", "Carts of grain come up the road. Nobody cheers. They line the street and look.", "The pot is full again, and the old ones eat slowly."]}, "sickness": {"begin": "A fever walks the homes. The apothecary names it, then runs short of cures.", "during": ["Doors chalked with a warning mark; the healers do not sleep.", "The chapel bell tolls more than anyone likes.", "The healers run out of simples before they run out of patients.", "Market day is called off; the square has never looked bigger.", "Doors are marked in chalk, and the chalk is running out.", "The apothecary works the night through and brews water with a name on it.", "The chapel keeps its lamps lit for the ones who will not see morning.", "The Watch carry food to the marked doors and set it down without knocking.", "The healers work in shifts and lose track of which shift is theirs.", "The chapel sets out water for whoever is still walking.", "Nobody shakes a hand in Bellmire this week.", "They bury at dawn, in ones, with the fewest hands that will do.", "The Ford turns travellers back, politely, with a spear held level.", "A house goes quiet, and the chalk mark stays up a week past needing to.", "Doors are marked in chalk and the marks are not argued with.", "The apothecary works through the night and the queue is longer at dawn.", "The Watch leaves bread at the marked doors and does not knock.", "The quarantine holds at the Ford; the traders shout across the water.", "The apothecary works through the night and writes down every flask.", "Nobody shares a cup at market, and nobody has to be told twice.", "A street is shut at both ends and fed over the barricade.", "The chapel takes the worst cases, because it has the room and the roof.", "Work stops in Craft Row - half the benches are empty and the other half are careful.", "The crier reads the day's count from a distance, and the square keeps it.", "A chalk cross on a Craft Row door, then another on the next.", "The apothecary's shutters never close; the queue runs down the lane.", "The chapel takes in those with no kin. There are more than it has room for.", "The Watch wears linen across the face and does not speak at the gate.", "A child is carried out of a house wrapped, and nobody along the street looks away.", "The clapperless bell swings once in a draught and everyone pretends it did not.", "Doors marked with chalk; the lane goes quiet.", "The apothecary brews all night and sleeps standing.", "Folk speak across the street, handkerchiefs to their faces.", "The chapel keeps its doors open for the sick and the sorry.", "A healer's cart stops at one door, then the next, then the next.", "Even the tavern is half empty, which tells you everything.", "The apothecary boils linen all night and posts the count at dawn.", "Doors are left on the latch and food is left on the step.", "The gravedigger takes on a boy to help, and wishes he had not needed to.", "The chapel holds its services in the yard, with the benches set well apart.", "A white rag on the post means the house is closed. There are more rags than yesterday.", "The ale-wife leaves the cask on the green and takes the coin off a board.", "Nobody shakes hands. Nobody says why.", "The apothecary sends the boy for more feverfew and the boy comes back with less.", "Folk keep to their own doorsteps and talk across the street.", "Doors are marked with chalk and left alone.", "The healer's lamp burns all night.", "Sheets hang over the lane to air, and children are kept in."], "pass": "The fever burns itself out. Bellmire counts its dead and opens the windows.", "cost": "The population falls, and a quarantine freezes trade and work while it lasts.", "begin_alt": ["A fever is in the homes. It has a name by noon and no cure by dusk.", "Sickness walks Bellmire door to door, politely, and does not stop.", "The apothecary shutters the shop to brew, and that tells the town everything.", "A fever starts in the low district and does not stay there.", "The apothecary names the sickness, and the name travels faster than the fever.", "Somebody takes ill at market, and by evening three more have.", "It starts at the Ford, the way these things do, and moves inward.", "A fever goes through two houses in a night and the chalk comes out.", "A fever in the low district, and then in the next one.", "The apothecary names the fever, then runs out of what answers it.", "Doors marked with chalk, and the chalk spreading up the lane.", "The fever walks the homes, and the apothecary's shelves empty behind it.", "COUNT THE FLASKS, says the hall. The count is short and the fever is not.", "Sickness in the crowded end of town, where it always starts.", "The chapel bell rings for the third time this week, and it is not noon.", "A fever comes up the river road and takes a street a day.", "A fever comes in with a cart from the road, and leaves the cart in the yard.", "Three in one house by nightfall. The apothecary names the sickness and his hands shake.", "A mark goes up at the guild post - keep off Craft Row until the chalk is scrubbed.", "The healers meet in the chapel at dawn and come out looking older.", "A chalk cross on a door nobody expected to see one on. Bellmire goes quiet.", "The apothecary runs out of what helps, and sends to the Ford for more.", "A cough in one house, then three, then the whole lane.", "The first sick-bed is a farmer's. The second is the physician's.", "The apothecary reads her ledger twice and sends for more willow bark.", "Two beds in Weir Lane, then six. The apothecary stops saying 'a cold'.", "A cough that does not leave. Then a fever that does not break.", "The first chalk mark goes up on a door before the bell has finished.", "Doors are chalked in the lower streets. The chalk is not a blessing.", "The apothecary has stopped sleeping and started counting bottles."], "pass_alt": ["The fever lets go. The windows open, and the chalk comes off the doors.", "The last marked door is scrubbed clean. Bellmire counts its dead and goes on.", "It burns out. The chapel rings for the lost, and then for the rest of us.", "A week, and no new mark on any door. It is over.", "The healers sleep. That is how the town knows.", "The fever lets go of the last house, and the bell rings for the lost.", "The chalk is washed off the last door. The marks on the people stay.", "It passes. The chapel reads the names for an hour.", "The chalk comes off the doors. The fever is spent.", "No new cases in a week. The quarantine lifts and the gates open.", "The apothecary's shelves fill again, and the queue in front of them shortens.", "The last marked door is scrubbed clean. Bellmire counts who is left.", "It burns out. The bell rings once, for the end of ringing.", "The quarantine ends at the Ford, and the first cart through is cheered.", "The fever lets go of the town. The memorial gets its new names.", "Over. The apothecary sleeps, and the town lets her.", "The chalk comes off the first door. Then the second. A woman weeps, laughing.", "The apothecary sleeps, at last, and the queue lets him.", "The chapel opens its doors and the air that comes out is fit to breathe.", "A list of names goes up at the guild post. Bellmire reads it slowly.", "The Watch takes the linen off its faces and steps into the market again.", "The fever lets go, by handfuls, and then all at once.", "The fever breaks house by house, and the chalk marks are scrubbed away.", "The sick sit up; the well begin to hope; the apothecary sleeps a day.", "The quarantine bell stops, and Bellmire opens its shutters, one at a time.", "The last bed empties. The doors are scrubbed and the chalk is washed off.", "The fever has gone. The town is thinner, and the market opens.", "The bell tolls once for the last of them. Then it is quiet.", "Chalk is washed off the doors. The lower streets open their shutters.", "The last fever bed is stripped. Bellmire burns the linen and keeps the names."]}, "hurricane": {"begin": "A great storm drives inland, and the sky turns the colour of a bruise.", "during": ["Roofs peel away; the river bursts its low banks.", "Nobody walks the wall in this.", "The gate bar is doubled and the horses are brought inside the hall.", "Something large goes past the window sideways and nobody goes to look.", "Thatch goes over the square in sheets, like a flock that forgot how.", "The Watch rope themselves together to cross the open ground.", "Every shutter in Bellmire is either barred or gone.", "The river comes up the lane and knocks at the low doors.", "The road lamps are taken in; there is nothing out there to hold them.", "Rain comes sideways and finds every gap in every wall.", "The chapel roof holds, which surprises the mason who built it.", "Nobody sleeps, and everybody pretends to.", "The orchard loses its oldest tree and half the fruit of the rest.", "The gate stays shut. Whatever is outside can wait out the night.", "Every shutter in Bellmire is barred and half of them are not enough.", "The wind takes a roof whole and sets it down in the square, almost gently.", "Nobody crosses the square. The square is not crossable.", "Thatch leaves the roofs in sheets and is not seen again.", "The river comes over the low bank with the wind pushing it.", "A tree comes down across the west road and lies there all night.", "Shutters hammer all night; nobody in the low district sleeps.", "The market stalls are carried away whole and found in the fields.", "The bucket line forms for water coming in, not going out.", "The guild post's sign is taken off its hooks and never recovered.", "Shutters come loose and fly; the Watch nails what will hold and lets what will not.", "The Ford climbs over its path and takes a stretch of fence with it.", "A boat is up on the chapel steps and nobody knows whose.", "Sign-posts lean at the same hour, in the same direction, all over Bellmire.", "A sheet of rain crosses the square and the square empties behind it.", "The guild post keeps its doors braced open, so the wind cannot slam them shut.", "Shutters bang like a drum-corps with no rhythm.", "A hay-cart takes flight and lands in the next parish.", "The wind finds every gap in every wall and sings through it.", "Rain comes sideways, and the thatch goes with it.", "Folk huddle in the chapel and sing, loudly, to drown the wind.", "A signboard sails past the window, still swinging.", "Slates come off the chapel roof and go past the Keep like gulls.", "The shutters hold. The shutter-pins do not.", "The river is in the road and the road is in the river.", "The Watch keep to the gatehouse and call the hours through the slit.", "A shutter goes, then the one beside it. The street fills with slates.", "The bell rings itself in the tower, and nobody is near it.", "The ropes on the barn doors hold. The barn does not.", "Thatch goes by overhead in sheets, and someone's chickens go with it.", "The bell-rope whips about in the tower with nobody on it.", "Shutters bang all night. By morning half are gone.", "The rain comes sideways and the bell rings itself.", "Roof slates go past like thrown plates."], "pass": "The storm blows through. Bellmire is sodden and battered, but standing.", "cost": "Roofs and buildings torn across the town, fields flooded, and days of repair.", "begin_alt": ["A great storm drives inland, and the horizon turns the colour of an old bruise.", "The gulls came inland yesterday. Now we know why.", "Storm off the water, with the whole valley to cross and nothing in its way.", "The sky goes the colour of a bruise, and the first gust takes a shutter with it.", "A storm the size of the valley comes inland, and Bellmire is in the way.", "The water comes before the wind. Then the wind comes.", "The sky comes off the river sideways, and the gulls went inland yesterday.", "Shutters barred by noon - the wind has been building since the night watch.", "The sky goes the colour of a bruise and the gulls come inland.", "A great storm drives up from downriver, and it is not going around.", "The wind arrives before the rain, and it arrives all at once.", "Shutters are nailed, not latched. The storm is close.", "Everything loose in Bellmire is brought in or tied down by noon.", "The storm walks in off the water with the whole sky behind it.", "The chapel bell is tied silent so the wind cannot ring it.", "Black weather upriver, coming fast. The Ford is cleared of carts.", "A bruise on the horizon - and the gulls came inland two days ago. Now we know.", "The sky turns the colour of a bad plum and keeps the colour.", "The wind picks up at noon, and every rope in town is checked by evening.", "Rain comes sideways first, which is how Bellmire knows what is behind it.", "A great storm rolls off the sea and up the valley, aimed at the mountain and us.", "Clouds low enough to touch the chapel spire, and climbing.", "The gulls come inland, and the old hands know why.", "A bruise-dark wall of cloud rolls up the valley, shouldering the hills.", "The barometer-man takes one look and starts nailing boards.", "The wind picks up at noon and has not set down by dark.", "Black cloud to the sea side, and the gulls come inland early.", "Rain sideways, and the lamps blown out one by one along the lane.", "Shutters are nailed over every window and the sea-smell comes inland.", "The sky goes green at the edges. The Watch tells everyone to be indoors."], "pass_alt": ["The storm goes over the hills. Bellmire is sodden, battered and standing.", "The wind drops. What is left on the roofs stayed because it was nailed.", "The sky clears out. Count the roofs, then count the people.", "The storm goes on inland and leaves Bellmire wet, bare-roofed and whole.", "Morning, and the air is still. Thatch in the trees, and a month of work.", "It passes. The Watch walk the wall again, which is the real signal.", "The wind drops all at once and the quiet is worse for a moment.", "It blows itself out past the fen. Bellmire counts its roofs.", "The wind drops to nothing. Bellmire comes out to count its roofs.", "The storm goes inland and takes its weather with it.", "Rain-washed and roofless in places, the town is standing.", "The sky empties out blue, which feels like an insult and a gift.", "It passes. Thatch is in the hedges for a mile downriver.", "The wind quits at dawn. The repairs start before breakfast.", "The storm is gone. Every ladder in Bellmire is spoken for.", "Still air, at last. The town hears itself again.", "The storm goes over the hills and keeps going. Bellmire tips water out of its boots.", "Wind gone, rain going. The fields are brown lakes and the lakes are brown fields.", "The sky clears from the Ford outward, and the Ford says it first.", "The wind drops at dawn, politely, as if it had not spent the night throwing roofs.", "The storm is finished. Bellmire climbs its ladders.", "The horizon goes quiet. The gulls go back where they came from.", "The wind drops like a thrown rope. The silence is huge.", "Bellmire climbs out of its cellars blinking, and counts the missing roofs.", "Mud, splinters, and a single stubborn rooster, announcing victory.", "The wind drops all at once. The quiet rings in the ears.", "The storm moves on inland. Bellmire goes out to see what is still standing.", "Light comes back in the east, and with it the first loud sound of hammers.", "The wind drops to a breeze, and a breeze after that. Roof-slate lies everywhere.", "The rain stops. Bellmire opens its doors and looks at its street."]}, "tornado": {"begin": "A finger of wind drops out of the storm and walks toward the town.", "during": ["It takes a barn whole and sets it down in splinters.", "Mind the sky - it has not lifted yet.", "Carts are roped to posts and the posts are not reassuring.", "It walks the far field twice and turns, and the whole town watches the turn.", "It takes the fence line, the hay cart and the cart's horse, in that order.", "The sound arrives before the wind does, and nobody forgets it.", "Folk go flat in the ditches and hold on to the grass.", "A door lands in the square. Nobody owns it.", "It crosses the river and takes a column of water up with it.", "The pens are opened on purpose - better scattered than roofed.", "It walks the hedge line, and afterward the hedge is simply not there.", "The air goes green and very quiet, and then it does not.", "Folk count it across the fields the way they count thunder.", "It touches the mill yard, leaves the mill, and takes the yard.", "It walks the fields like something deciding, and the town watches it decide.", "The cellars fill with people and the bell is left to ring alone.", "A barn goes up and does not come down anywhere anyone can find.", "The wind takes one house and leaves its neighbour's shutters latched.", "Livestock is scattered over a mile of open country.", "A cart is found in a tree and left there, because nobody can reach it.", "The lane it cut runs straight through the town and out the other side.", "Thatch, hurdles and a chapel bench come down in the next field.", "A wall stands with no house behind it, and does not fall for days.", "Nobody counts the sheep until the wind has fully gone.", "The sound is wrong - a train that was never built, going past.", "A door is lifted off its frame and set down in a different lane entirely.", "Hay from an outlying barn is in the chapel courtyard, miles from any barn.", "The Watch runs people into cellars, not politely.", "The Ford shows for a moment through a window where no window ought to show it.", "The sky goes green, which Bellmire does not like and has learned to respect.", "The funnel walks the field edge with a stately, awful patience.", "A fence post flies by, upright, as if on an errand.", "The roar is the loudest thing any of them has ever heard.", "Cattle bolt in every direction at once.", "A whole rooftop spins away like a dropped hat.", "The cellar door holds, barely, against the pull.", "The funnel crosses the beet field and leaves the field bare.", "A hay wagon goes up and does not come down in one piece.", "Everyone with a cellar is in it, and so are their neighbours.", "A hush first, then a roar like a mill with no wheel.", "The sky goes green at the edge. The cattle lie down.", "A cart is set down in the field, upright, with its load. The horse is not found.", "It takes the third house from the corner and leaves the fourth. The family in the fourth sits very still.", "The Watch runs the line it cut and shouts names at every wreck.", "A cow walks out of the dust, unhurt, and nobody wants to say anything about it.", "The sky goes the colour of a bruise and the animals go quiet first.", "A cart lifts off the road and comes down in a field.", "The noise is like a mill-wheel the size of the sky."], "pass": "The wind lifts and is gone, leaving a straight scar of wreckage.", "cost": "A random line of buildings flattened, and livestock scattered or lost.", "begin_alt": ["A finger of wind drops out of the cloud and starts walking toward Bellmire.", "The storm grows a tail, and the tail touches the fields.", "Something is coming across the barley in a straight line.", "The cloud lets down a rope of wind, and the rope touches ground.", "A column of dust walks out of the storm toward the fields.", "There is a wind with a shape to it coming up the valley.", "A finger of cloud comes down over the fen and starts walking.", "The air turns green and the cattle are already running.", "A finger drops out of the storm and sets off across the fields.", "The cloud puts down a leg and starts walking toward Bellmire.", "A tight grey rope of wind, and it is coming on a straight line.", "The storm narrows to one point and the point is moving.", "A whirl of wind touches the stubble and the stubble is gone.", "Everyone in the open runs the same direction, which tells you the direction.", "The air goes still, then green, then loud.", "The wind makes a column and the column picks a lane through town.", "The storm grows a tail at the edge of the fields and the tail touches down.", "A whistle on the wind, and everyone in Bellmire knows the shape of it.", "A finger of cloud reaches down past the orchard road and begins to walk.", "The sky lowers until the chapel spire is lost, and then something comes out of the low.", "A column walks the common - thin at the top, wide at the foot, and loud.", "The outer fences go first, as a courtesy, and then the barns.", "The sky greens, the hens go quiet, and a finger lowers from the cloud.", "Folk watch the wind-spout walk toward them, and run too late to be early.", "A rumble like a thousand carts and the horizon grows a grey rope.", "The sky goes green at the edges and every dog in the lane goes under a bed.", "A rope of cloud lowers out of the storm. The shepherds start running.", "The wind drops dead, which is worse than the wind.", "The sky narrows to a grey rope, and it is walking across the barley.", "A sound like a cart on a stone bridge, and no cart anywhere."], "pass_alt": ["The wind lifts. It left a straight road of wreckage through the town.", "Gone as fast as it came, and it took a line of Bellmire with it.", "The air goes still. The damage is a stripe you could walk end to end.", "It lifts off the far field and does not come down again.", "Gone. Bellmire walks the stripe it left and counts what was in it.", "The wind unties itself. The wreckage runs straight as a cart road.", "It lifts and takes its noise with it. A line of ruin shows where it walked.", "Gone as fast as it came. The fields keep the scar.", "The wind lifts away. It left a lane you could lay a string along.", "The column comes apart over the river. What it took, it kept.", "It is gone north. The line of wreckage goes with it.", "The whirl spends itself in the fields. The counting begins.", "Still again. The damage is a straight line and easy to read.", "The wind unpicks itself and the sky goes ordinary.", "Over in a minute, which is the whole trouble with it.", "It lifts. Bellmire walks the lane it cut and tallies the houses.", "The wind lifts. Bellmire looks up out of its cellars.", "A straight line of damage runs across town, as if drawn with a ruler.", "The column climbs back into the cloud it came from and is done with us.", "Silence after, and then dogs, and then everybody.", "The sky goes a plain grey, which Bellmire has not been so glad of in weeks.", "It leaves by the same road it came in on, politely, and takes the orchard gate.", "The twister thins to a thread and is gone, leaving a clean, straight wound.", "Quiet. A single chair stands in a field, quite undamaged and baffled.", "The wind goes back up where it came from, and the cows slowly come back.", "The funnel lifts. It leaves a path a cart wide and a mile long.", "Quiet, then people. They climb out of cellars and look at the line it drew.", "The cloud goes on over the hills. Bellmire counts its barns and its sheep.", "The grey rope thins and is gone. The street it chose is a plain of splinters.", "Quiet, after. Somebody finds a door, whole, standing alone in a field."]}, "earthquake": {"begin": "The ground rolls - the scar shudders, and so does everything above it.", "during": ["Walls crack; the clapperless bell swings and almost rings.", "Aftershocks, and nobody trusts a roof.", "The well comes up muddy and the masons will not say why yet.", "Every door in Bellmire sticks, and one wall leans that did not lean before.", "The bell with no clapper rings anyway, and nobody finds that funny tonight.", "Masonry comes off the gatehouse in the aftershock.", "Folk sleep in the square rather than under their own beams.", "A crack opens along the chapel floor and runs out under the door.", "The masons walk the walls with chalk, marking what cannot be slept under.", "The scar groans, and the delvers come up and stay up.", "A chimney comes down into the lane and misses everybody.", "The well water tastes of stone for three days.", "Nobody rings the bell on purpose; it manages on its own.", "The gate will not shut square, and the garrison props it.", "The ground moves twice more while they are still counting the first.", "Masons walk the walls tapping stone and shaking their heads.", "Nobody sleeps indoors. The square is full of blankets.", "Aftershocks come at no useful interval; nobody sleeps indoors.", "The masons chalk every crack and come back to see if it has grown.", "A well goes dry, and a different well comes up muddy.", "The scar's mouth is wider this morning than it was last night.", "The square fills with households and their bedding, by choice.", "The bell with no clapper rings in its frame and unsettles everyone.", "A wall is propped with timber and the timber is watched.", "The chapel cross goes a hand off true and nobody has the hand to straighten it.", "Wells silt up all at once, as if on a signal.", "A shelf of pots in the bakers' goes over, and the cat with it, in that order.", "The clapperless bell swings in the frame and nearly - nearly - rings.", "A stair on Craft Row cracks across in a line too neat for weathering.", "The Watch counts heads at the post and finds two short. Then one. Then none.", "Plates dance off the shelves in a slow, awful waltz.", "The scar groans like an old door and the whole town shivers with it.", "Dust sifts from every rafter; the cellar steps feel unsure.", "A crack runs up the chapel wall and everyone pretends not to see it.", "The well-water slops out as the ground rolls underneath.", "Chickens leave the coop an hour before the shaking begins, and are right.", "A second shock brings down the chimney that the first had loosened.", "Cups walk off the shelves in the tavern, and the barkeep lets them.", "The masons go from wall to wall with a plumb line and a long face.", "Dust drifts out of the cracks in the chapel, and then a little more.", "The cups walk off the shelf, one by one.", "A crack runs up the wall of the chapel and stops at the window.", "The dogs knew first. They are still barking.", "The chapel bell sways and rings once on its own, and everyone looks up.", "A crack runs down the market wall, and the Watch chalks a line at its end.", "Crockery walks across the shelf and falls off the end.", "A crack runs up the chapel wall and everyone looks at it.", "The well water goes cloudy and stays that way."], "pass": "The shaking stops. Bellmire checks its walls, and its dead.", "cost": "Walls and buildings cracked or down town-wide; the scar may gape a little deeper.", "begin_alt": ["The ground rolls. The scar shudders, and everything above it shudders with it.", "Bellmire moves - all of it, at once, and the wrong way.", "A sound out of the deep, and then the whole town is standing on water.", "The ground rolls once, hard, and the whole town is suddenly outdoors.", "Something turns over far below the scar, and Bellmire feels it.", "The earth shrugs. Shutters bang the length of the street.", "The ground shrugs, and every pot in Bellmire comes off its shelf.", "A sound under the town like a cart going by, and then the walls move.", "The ground rolls once, then again, and the scar shudders with it.", "Dust comes off every beam in town at the same moment.", "The earth moves, and everything Bellmire has built on it moves too.", "A long shake out of the deep. The bell with no clapper swings anyway.", "The ground shrugs. Chimneys answer by coming down.", "The scar grinds, and the town above it hears the grinding.", "Stone cracks in the chapel wall, straight up, floor to roof.", "The earth rolls under Bellmire like water under a boat.", "The scar grunts, and Bellmire grunts back - the ground is doing the talking.", "A long roll under the feet, as if a cart went by that was not there.", "The floor of the chapel runs in a wave that nobody can find the edges of.", "Dust falls off every beam in town, all at once, politely.", "The Ford throws a wave across its path from no wind, and knows why.", "The hills shrug. Bellmire shrugs back and tries to look like it meant to.", "The ground bucks once, like a horse remembering it is a horse.", "A low rumble from beneath the scar, and every bell chimes at once.", "Cups walk toward the edge of every table in Bellmire.", "The floor moves. Not much, then a great deal.", "A low sound from under the scar, and every dog in town stands up.", "The bell swings with nobody on the rope.", "Dust falls off the rafters. The cups walk across the shelf and off the edge.", "The scar groans, a long low note, and every dog in town answers."], "pass_alt": ["The shaking stops. Bellmire walks its own walls looking for daylight.", "It settles. The masons are out before the dust is down.", "The ground holds still. The town checks its walls, and its dead.", "No shake since dawn. The masons start counting instead of listening.", "The ground is done moving. Bellmire goes back indoors, slowly.", "It settles for good, and the props come down one wall at a time.", "The ground settles. The cracks in the wall stay, to be argued over.", "It stops. The masons start, and they will be at it for a season.", "The ground holds still. The masons start at the top and work down.", "No more shaking. Every wall in town is looked at twice.", "It settles. The cracks stay where they are and get measured.", "The earth stops arguing. The architect walks the walls with chalk.", "Still ground at last. Bellmire props what it cannot yet rebuild.", "The shaking ends. The scar is a little wider and nobody says so loudly.", "Over. The chapel is shored with timber and keeps ringing.", "The ground is quiet. The counting of chimneys begins.", "The shaking stops. The walls stand, mostly, and the masons are already walking.", "Aftershock, then nothing. Then the first door reopens.", "Bellmire checks the chapel first, as is proper, and then its own homes.", "The scar settles into its own throat and the town does the same.", "Dust lifts off the beams in the lanterns and goes out the eaves. We are still here.", "Stillness, and then hammers. Stillness, and then hammers.", "The last shudder fades. The town breathes out and counts cracks.", "Stillness - the kind that follows a loud thing, and is just as loud.", "Plaster sifts down like old snow. Folk check each other first, then the walls.", "The ground is still. Nobody trusts it, but it is still.", "The masons mark the cracked walls with chalk, and the chalk runs out.", "The shaking ends. Dust hangs in the lane, and the lamps are lit one at a time.", "The last tremor lets go. Bellmire walks its walls with a lamp and a worried hand.", "The ground is still. Nobody quite trusts it."]}, "meteor": {"begin": "A star falls - too slow, too bright - and comes down past the fields.", "during": ["The impact lights the night; the ground is scorched for a mile.", "Something glitters in the new crater, and it hums like the scar.", "Carters give the crater a wide berth; the horses refuse it outright.", "The scar hums all night, as if something answered.", "The orchard burns in rows, tree after tree, very neatly.", "The crater glows all night and hums if you stand too close.", "The first fool down the crater wall comes back up with a fistful of glass.", "The guild post has a man on the crater by morning, counting.", "The crater throws a light on the clouds you could read by.", "Grass fires walk the field edge and are beaten out with coats.", "The guild post puts a guard on the glass and a price on it by noon.", "Two delvers go down the crater wall on a rope, for a wager.", "Every dog in Bellmire faces the crater and will not be turned.", "The stone cools slowly, and the night smells of struck flint.", "The crater glows for three nights and nobody will sleep near it.", "Scavengers come to the crater and the Watch turns them back at the rim.", "Glass lies in the crater, and the glass remembers the heat.", "The crater smokes for days and nobody will say it is safe.", "Scarglass is picked out of the rim by hand and weighed at the guild post.", "The orchard burns in rows, neatly, as if planted that way.", "A watch is set on the crater, less for the town than for the thieves.", "Everything near the fall is warm to the touch and stays warm.", "Traders arrive early, asking about glass before asking about the dead.", "The crier reads the toll, then the price of scarglass, in that order.", "The crater at dawn is a bowl of smoking glass, and the glass is still warm.", "Children are kept from the orchard road; the Watch keeps them from it harder.", "The apothecary sends a flask of water to the crater and asks for a spoon of it back.", "The scar hums a note it has not hummed before, and the crater hums with it.", "A hawk circles the fallen star all day and will not perch anywhere near.", "The guild post posts a bounty for a shard the size of a thumb.", "The sky holds a second sun, brief and wrong, then the thunder arrives.", "Scarglass chimes in the field where the fragments cool.", "Folk shade their eyes and watch the fire-trail with open mouths.", "A hiss of steam as the crater meets the stream.", "The fall left a hush behind it, and a smell like struck flint.", "Every dog in the valley sits and stares at one spot.", "The crater glows red at night and nobody can say why it is warm.", "A tinker is found at the rim with a sack, and walked away with the sack.", "The scar hums a note lower than before, and the horses will not be led past the field.", "Scarglass cools in the crater in dark ribs, and the guild post sends a clerk to count it.", "The whole sky goes bright for a breath. The shadows lean the wrong way.", "The glow in the east does not go out. The shepherds are sent for.", "The cows will not drink the pond. The pond is warm.", "The ground is warm for three fields round the fall, and the grass is scorched.", "The Watch holds the crater road and charges nobody a toll. Yet.", "A smoking stone sits in the field and nobody wants to be the first to touch it.", "The sky was bright for a moment and the dogs have not stopped barking.", "The ground is warm where it fell."], "pass": "The fires burn out. A crater smokes where the orchard used to stand.", "cost": "An outlying district or the orchard is destroyed - but the crater yields scarglass worth a fortune.", "begin_alt": ["A star falls - too slow, too bright - and the fields take it.", "Something comes down past the orchard, and the night turns white.", "The sky drops a burning thing on Bellmire's edge.", "A light comes down out of the sky too slowly, and the fields take it.", "A star falls short of the hills and lands on Bellmire's doorstep.", "The night goes white, and then the orchard is burning.", "Something crosses the sky too bright to look at and lands past the fen.", "A light, a sound a breath later, and a hole where the pasture was.", "A star falls too slowly, and comes down past the fields.", "The sky opens white, and something lands hard enough to be felt.", "A light comes over Bellmire too low and too bright, and does not stop.", "Something falls out of the dark and the ground takes the blow.", "A long white scratch across the sky, ending in the orchard.", "The night goes to noon for a breath, then thunder with no storm.", "A star comes down beyond the fields, and the fields light up.", "Fire out of the sky, and a sound that arrives after the shaking.", "A star comes down slow - too slow - and the orchard takes it.", "A light the colour of a coin in a lantern crosses the sky and keeps going down.", "The night goes white for a breath, and then goes the other way.", "The Ford turns silver for a heartbeat as the fall passes over.", "Thunder with no cloud. Fire where no fire was lit. The orchard is gone.", "A streak across the top of the dark that does not end in the dark.", "A star where no star should be, and it is getting bigger.", "A white streak crosses the noon sky; the crier forgets his lines.", "Something falls from the heavens, and the heavens look embarrassed.", "A streak across the dusk, slow as a cart on a hill.", "The sky lights from the wrong side. The shepherd says it is falling, and he is right.", "A bright star leaves its place and comes toward the orchard.", "A light too low and too slow crosses the sky, and the orchard shadows run.", "A second flash behind the hills, and then a sound like a door slammed far away."], "pass_alt": ["The fires die back. A crater smokes where the orchard stood.", "It burns out by dawn. What is left is a hole full of glass.", "The last tree stops burning. The crater is already worth a fortune.", "The grass fires are out. What is left is a hole that glitters.", "The smoke thins. Bellmire has a new crater and a new trade.", "The burning stops at the orchard wall. The crater keeps humming.", "The crater cools. It is a landmark now, whether the town likes it or not.", "Nothing more falls. The town stops looking up and starts looking at the hole.", "The crater cools. Scarglass in the rim, and a queue to get at it.", "The burning stops. What fell is worth more than what it broke.", "It is over. The crater is roped off and then immediately not.", "The ground stops smoking. The guild post sets a price on scarglass by noon.", "The fires are out. Bellmire is poorer by a district and richer by a crater.", "Settled. The crater glitters, and the architect wants a look.", "The last flame is beaten out. The digging starts the same hour.", "Done. A hole where the orchard was, and glass worth a fortune in it.", "The fires go out at dawn. The crater sits, smoking, and the dogs walk past it carefully.", "The orchard is a hole and the hole is a mine. Bellmire has a new word for that.", "The light in the crater dims to a glow by dusk and holds there.", "The wind clears the smoke off the fallen star. The star lies there, waiting.", "A quiet morning after. The crater is a well of glass and the glass is worth more than the orchard was.", "The scar and the crater find each other across the fields and speak in a hum.", "The crater cools to a glassy bowl; the prospectors are already queueing.", "Silence, smoke, and a hole where an orchard had been.", "The fire dies in the crater. The glow in the rock does not.", "The crater cools. The orchard is gone and the scarglass is there.", "The smoke thins and a clerk is sent to measure the hole.", "The last flames go out, and the dark is darker than before.", "Smoke stands over the crater a day. Then the carters go out to see it.", "The crater cools. Bellmire sends a cart and a guard, in that order."]}, "scarstorm": {"begin": "The scar flares, and wild magic rolls up out of the dungeon mouth and over the town.", "during": ["Every spell cast in Bellmire goes wrong; the lamps burn strange colours.", "The livestock speak for a heartbeat, and the well runs uphill.", "The apothecary corks everything and sits on the box.", "A delver's lamp burns green, and the dark leans in to look.", "A door opens onto a different room than it did this morning.", "Every candle in the chapel burns blue and will not be put out.", "A cooper's barrel fills itself with river water, and nobody touches it.", "The casters sit it out, hands in their laps, useless and insulted.", "Shadows fall the wrong way across the square, and nobody mentions it.", "A hedge flowers out of season, all at once, and then forgets.", "The chapel bell rings a note that is not one of its own.", "A delver's blade goes cold enough to burn the hand holding it.", "The crier reads his notice twice and it says different things.", "Birds fly one circle over the scar and will not break it.", "The scar breathes out, and the air in the lower streets goes wrong.", "Lamps burn purple at the scar's edge and the Watch pulls back a street.", "Nothing comes out of the scar. That is the part that frightens people.", "No spell holds while it lasts; casters stand in the square with nothing to offer.", "A house is a slightly different shape by morning and will not be argued with.", "The guild post's weights read differently every hour and are set aside.", "Somebody comes out of the storm scar-touched, and it is not yet clear which way.", "The bell with no clapper rings clean, once, and will not do it again.", "The lamps burn colours and the oil is spent at twice the rate.", "Nobody walks near the scar's mouth, and the watch is doubled anyway.", "The baker's bread rises in the shape of a face it ought not to remember.", "The Watch's horns play a chord nobody tuned, every quarter hour, exactly.", "The chapel candles burn the colour of the scar for an hour, then go back.", "A lamplight amulet lights every lamp in the lane at once and refuses to stop.", "The guild post's ink writes a line the clerk did not write, in his own hand.", "The clapperless bell rings. Bellmire does not look at it; Bellmire looks away.", "Blue sparks crawl along the rooftops and spell something rude.", "The cat is now two cats, briefly, and then one cat again.", "A mage's staff hums and refuses to be quiet.", "Colours slide off the market banners and pool on the ground.", "Words in the tavern come out in the wrong order and the wrong language.", "The weathervane points straight up, then down, then makes a little knot of itself.", "A bucket of water rises out of the well, shivers, and goes back down.", "The lamps burn blue, then green, then a colour with no name.", "The Watch's shadows do not quite keep time with them.", "Every spell in town goes sideways; the hedge-witch sits on her hands.", "The lanterns burn blue and give no heat.", "A spoon rings against a cup of its own accord, and rings on.", "The mage drops his book and does not pick it up. His hands are shaking.", "The Watch stays out of arm's reach of the wall nearest the scar.", "Somebody's spoon will not stay on the table, and no one is surprised.", "The wind has a taste, and it is not weather.", "Scar-light flickers on the hill and the cattle will not go near it.", "Shutters are nailed over, and the lamps burn low."], "pass": "The scar quiets. The magic settles, mostly, and the town tallies what changed.", "cost": "Spellcasters are useless while it lasts; random buildings warp, and a few folk are scar-touched for good or ill.", "begin_alt": ["The scar flares. Wild magic rolls out of the dungeon mouth and over the roofs.", "The scar breathes out, and what it breathes is not air.", "Magic comes up out of the scar in a wave, looking for somewhere to land.", "Light comes up out of the dungeon mouth and spills over the roofs.", "The scar flares, and every caster in Bellmire feels the floor go out from under them.", "Wild magic comes up the scar the way water comes up a well-shaft.", "The scar is loud tonight, and the colour over it is not a colour.", "Something turns over down in the scar, and the town feels it in the teeth.", "The scar flares, and wild magic rolls up out of the dark and over the roofs.", "The air goes wrong. Every caster in Bellmire feels it at once.", "Light climbs out of the scar and spreads across the town like weather.", "The scar opens its mouth and breathes magic over Bellmire.", "Spells go sideways in the square. The storm is up.", "Colour runs across the sky that no sky should have.", "The dungeon mouth glows, and the glow comes up and out.", "The scar misfires on everything at once, and the town is inside it.", "The dungeon mouth lights up like a hearth, and the hearths go out.", "A pulse comes off the scar and walks the lanes, counting doors.", "The air above the scar bends, and Bellmire's shadows bend with it.", "Wild magic rolls up the stair of the scar and over the roofs in a wave.", "The scar flares - once, twice, and then steadily - and the town hears its own thoughts out loud.", "A smell like a struck anvil comes out of the dungeon mouth and stays.", "The scar spits a rainbow up the valley, and every compass spins.", "A pulse of strange light rolls over Bellmire, and the hair on every arm stands up.", "The scar yawns, and what comes out is not smoke.", "The scar breathes out, and the breath is coloured.", "A pulse in the ground, a pulse in the lamps, a pulse in the teeth.", "Wild light comes up the dungeon mouth and the dogs begin to howl at it.", "The dungeon mouth breathes out something that is not wind, and the lamps lean.", "Blue light in the scar's throat. The dogs go under the porches."], "pass_alt": ["The scar quiets. The magic settles - mostly - and the tally begins.", "It passes. Bellmire checks what changed, and what changed back.", "The wave rolls off. Two or three folk are scar-touched now, for good or ill.", "The light sinks back down the scar. Most of what it touched comes back.", "It settles. The casters try a small spell, and the small spell behaves.", "The strangeness drains off, leaving two warped roofs and one very lucky man.", "The scar quiets. The lamps burn honest yellow again.", "It settles. Whatever that was has gone back down.", "The light sinks back into the scar. Spells behave again.", "The storm drains away downward. The casters test a candle flame and breathe.", "The air comes right. What it warped stays warped.", "It is over. A few folk came out of it changed, and they keep it to themselves.", "The glow goes out of the sky. The apothecary starts her list of oddities.", "The scar closes its mouth. Bellmire inventories what is no longer square.", "Done. Two doors in the low district now open onto the wrong rooms.", "The storm passes down into the dark. The chapel rings the all-clear.", "The scar quiets. The lamps remember their colour. The bread forgets its face.", "It settles by degrees. The guild post counts its ink and what the ink wrote.", "The clapperless bell goes silent again, and stays that way for a season.", "The hearths relight themselves one lane at a time, politely.", "The magic goes to ground, mostly. Bellmire counts what did not.", "The scar closes its throat and keeps most of what it borrowed.", "The sparks gutter out. Folk check their fingers, their faces, their cats.", "The wild light folds back into the scar, and the town re-counts itself.", "The last purple shimmer dies. Something in Bellmire is different, and nobody is sure what.", "The light fades. The lamps burn plain again, and nobody trusts them.", "The scar settles. The hedge-witch checks her fingers, then her cat.", "It is over, mostly. Something in the chandler's has changed shape.", "The light in the scar goes out, a little at a time. The lamps stand up straight again.", "Bellmire counts its folk and checks which of them are the same as they were."]}, "flood": {"begin": "The thaw comes all at once. The river climbs the banks, and keeps climbing.", "during": ["The low district is ankle-deep, then knee-deep.", "The Ford is gone under brown water; no crossing today.", "The grain store is moved up a floor by every pair of hands in town.", "Boats in the lane where carts should be, and someone fishing out of a window.", "The Ford is gone - only the posts show where it was.", "Stores go up to the Keep a sack at a time, through knee-deep water.", "A hen coop sails past the chapel with the hens still aboard.", "The Watch mark the water on the gatepost each hour. The marks keep climbing.", "The chapel keeps the pews stacked and the floor under an inch of river.", "The low district moves upstairs and lives there.", "The bridge posts are all that show of the road to the Ford.", "A cellar gives up its stores in a slow brown stream.", "Fish are taken in the lane, which is funny for a day and then is not.", "The gatehouse step is the measure now, and everybody checks it.", "The lower streets take water to the knee and then to the waist.", "Boats work the market square, which nobody finds funny.", "Grain goes up to the Keep sack by sack, by a line that does not stop.", "The low district is moved upstairs, one household helping the next.", "The grain store's bottom row is lost and counted as lost out loud.", "Boats work the lanes where carts worked last week.", "The traders stand on the far bank and shout their prices across.", "The chapel floor is under water and the service is held on the steps.", "The well is fouled by the river and roped off for drinking.", "Everything that can be lifted has been lifted; the rest is being watched.", "Boats where carts should be; the Watch rows the low lanes.", "The Ford is a rumour under brown water.", "Cellars brim. Stores float off, and nobody is quick enough.", "Sandbags go up along Weir Lane and are drowned anyway.", "Children are carried to high ground on shoulders.", "The river takes a fence, a pig and a cart, and gives none of them back.", "The Ford is gone under brown water and a dead tree rides the current.", "Sandbags go up along the lane, passed hand to hand.", "Folk rescue a pig from a rooftop and a priest from a barrel.", "The river carries off a bridge-plank and a boot, and keeps both.", "Ankle-deep in the tavern, and the barkeep refuses to close.", "The water climbs the third step and pauses, thinking.", "The ferryman's boat goes up Weir Lane and does good work there.", "Fence rails ride past the chapel one by one, in good order.", "The tavern's lowest stair is a bench now, and the drinkers sit on it with their boots in their hands.", "The Watch mark the post at dusk. It is a hand higher than at noon.", "The cellar steps are under. The cellar door is next.", "Barrels float down the lane in a row, like a procession.", "The ferryman rows to the front door of the chandler's and takes on the stock.", "The cellar-stores are carried upstairs by hand, barrel by barrel.", "The Ford is a lake, and a boat crosses it, and the boatman wants paying.", "The river is in the lane. Boots are carried, not worn.", "Barrels float out of the cellar and are fetched back with hooks.", "The Ford is gone. The ferryman is busy."], "pass": "The water drops back, leaving mud in every doorway - but the town held.", "cost": "Riverside buildings and stores ruined; the Ford and its trade shut until the river falls.", "begin_alt": ["The thaw comes all at once. The river climbs the bank and does not stop.", "The river is over the low fields by noon and over the lane by dark.", "Water in the doorways - the Ford has given up being a ford.", "The thaw arrives in one night, and the river has the low fields by morning.", "The river climbs the bank, then the lane, then the step.", "Brown water at the Ford, moving far too fast to cross.", "The river comes over the bank at the Ford and keeps coming.", "Rain upriver for a week, and Bellmire is downriver.", "The river climbs the bank and keeps the habit.", "Brown water over the low lane before anyone has moved a sack.", "The thaw comes down all at once and the river takes the low district.", "The Ford goes under, and the trade goes under with it.", "Water in the doorways by dark, and rising by lamplight.", "The river is in the fields, then the lanes, then the front rooms.", "The millrace runs backward, which is the first warning anyone heeds.", "The river comes up the steps of the chapel and keeps coming.", "Meltwater comes down the valley in a single night. The river forgets where its banks are.", "The river runs brown and fast, carrying fence posts. Someone says 'flood' and is not argued with.", "The thaw lets go all at once, and the Ford goes under before the bells can be rung.", "Water in the low lanes by morning. The river has decided to be a lake.", "The snowmelt arrives like an army. The river climbs the bank and starts on the stairs.", "A grey surge comes down off the hills. The low district hears it before it sees it.", "The river brims, then spills, then simply comes to call.", "Spring meltwater arrives like a debt collector, all at once.", "The Ford sinks under the river, and the ferryman shrugs.", "The river is a hand up at dawn, a foot at noon, and still climbing.", "The thaw and a week of rain have met, and Bellmire is where they meet.", "Water comes up through the cellar floors before it comes over the bank.", "The Ford is under. The river is in the lower lane and the lane is not complaining.", "Sandbags go down in a line along the bank and the water looks them over."], "pass_alt": ["The water drops back. Mud in every doorway, and the town held.", "The river goes home. It left most of its bed in Bellmire's front rooms.", "The flood falls away. The Ford shows its posts again, and the trade with them.", "The river falls back inside its banks and leaves the mud as rent.", "The water goes. Every doorway in the low district needs a shovel.", "The Ford shows its stones again, and the first cart over is cheered.", "The water goes down and leaves the river's silt in every ground-floor room.", "It drains. The smell will be with the lower streets for a month.", "The river goes back inside its banks. Mud everywhere else.", "The water falls. The Ford shows its posts and the carts queue up.", "It drains away. Every ground floor in the low district is shovelled out.", "The river retreats and leaves the town a thumb of silt as a souvenir.", "Down at last. The grain store counts what got wet and what did not.", "The flood lets go. The Ford opens and the trade comes back thirsty.", "The water is off the lanes. The doors are left open to dry.", "Over. The mud is scraped into the river that brought it.", "The river slinks back to its bed, leaving silt on every sill and a fish in the chapel.", "The water falls a hand a day, then a foot. By week's end the Ford is a Ford again.", "The river retreats. Bellmire bails, scrapes, and counts what the mud kept.", "The flood goes out the way it came, in the night, with whatever was not nailed down.", "The low district surfaces. Every cellar is a pond, but the town stood.", "Mud to the knee and sun on the water. The flood is done.", "The water falls back, and leaves a silt-carpet on everything.", "Mud, mud, mud, and the smell of wet river; the town starts shovelling.", "The Ford resurfaces, a little sheepish, and the ferryman goes back to being a ferryman.", "The river drops. The marks on the gatepost are cut in with a knife.", "Mud is shovelled out into the lane, and the lane is shovelled into the river.", "The Ford shows its stones. Carts line up, and the first through is cheered.", "The river goes home. It leaves a brown line on every wall to show where it was.", "Mud, to the knee, in every riverside shop. They start with shovels."]}, "blight": {"begin": "A black rot is in the grain - it came up in one field and did not stop there.", "during": ["Whole rows are cut and burned before the rot can walk to the next field.", "The miller turns away sack after sack, and says nothing, which is worse.", "The rot shows black at the stalk and climbs from there.", "Field hands burn their gloves at the end of the day, just in case.", "Bread goes up a copper, then another, and the baker stops apologising.", "The guild post buys grain from downriver at a price it will not read aloud.", "A farmer stands at his field edge all afternoon doing nothing at all.", "They plough the worst acre under and sow nothing in it.", "The smoke of burning rows hangs over the fields all week.", "Seed grain is set aside and guarded, because next year is in the sack.", "A field is written off at noon and burned by dusk.", "The baker mixes in what he can and calls it bread, generously.", "Hands are scrubbed at the field gate before anyone walks home.", "Downriver grain comes up the road under guard and is counted twice.", "The fields go black in patches that spread while you watch them.", "They burn one field to save the next and argue about it for years after.", "The apothecary tests the grain and will not say what she found.", "Infected fields are burned, deliberately, with the whole town watching.", "Grain prices climb at the market and are read out anyway.", "The seed corn is locked and a guard is put on the lock.", "Traders come upriver with grain and name a price nobody likes.", "The reeve walks the rows daily, marking what is still clean.", "Bread is smaller this week and will be smaller next week.", "The stores are measured twice, by two different people, in public.", "Smoke from the burn-lines hangs over the farms.", "The reapers cut ahead of the rot, and lose the race row by row.", "Seed-grain is hidden in cellars; the Watch is told to look the other way.", "Every field gets a ditch around it and a prayer inside it.", "Bread is cut thinner. The bakers say nothing, loudly.", "The apothecary swears the rot is not catching. The farmers burn their boots.", "The rot creeps through the grain row by row, black and silent.", "Farmers burn the worst plots and stand watching the smoke.", "The mill sits idle; nothing sound is left to grind.", "The market loaf has gone small, and the price has not.", "A sour smell lies on the fields at dusk and refuses to leave.", "Folk check each ear of corn like a bad coin.", "Black stalks are carried to the burning pit in sacks, and the sacks are burned too.", "The miller will not take a grain that has been near the north field.", "Crows will not land on the blighted rows, and that says enough.", "The farmers walk their rows each dawn, looking for the first black spot.", "The rot is black at the root and sweet at the top. Do not eat it.", "The field is walked end to end and all of it is the same.", "The reeve burns the first row himself, and nobody else is asked.", "Black smoke from the field-edge fires lies along the valley all day.", "The millers refuse any grain they have not rubbed between their own fingers.", "The leaves curl and darken, row by row.", "Fields are burned at the edges so it will not spread.", "The potato clamp is opened and closed again without a word."], "pass": "The blight burns out at the field edge. What is left of the harvest comes in early.", "cost": "Most of the standing harvest is lost; food prices climb and the stores do not refill this season.", "begin_alt": ["Black rot in the grain. It started in one field and did not stay there.", "The harvest has something in it, and the something is spreading.", "A blight walks the fields row by row, taking its time.", "The grain blackens at the stalk in one field, and then in the next.", "A rot comes up in the barley and starts to travel.", "The harvest has gone wrong in a way the old farmers recognise.", "Something is in the crop, and it moved from one furrow to the next overnight.", "The barley goes grey at the edges, field by field.", "Black rot in the grain, and it did not stay in the one field.", "The standing crop goes dark at the root and spreads along the rows.", "A rot in the ears. The reeve walks the fields and comes back quiet.", "The grain is black where it should be gold, field after field.", "Something is in the crop, and it is in all of the crop by week's end.", "The blight shows up at the field edge and works inward.", "The harvest turns dark on the stalk and nobody can stop it.", "Rot in the grain, and the barns are told to expect less.", "The leaves curl black overnight. The first field is lost and the second is going.", "A rot with no name takes the grain at the root. The farmers burn their own fields and weep at the smoke.", "Black spots on the ears, then black ears, then black fields. Measure the grain, and be quick.", "The harvest was good for one morning. By dusk it was the colour of soot.", "The reapers bring in sheaves that crumble to dust in the hand.", "Something is wrong with the wheat, and it is catching.", "A single black ear in a gold field, then ten, then the row.", "The blight whispers in with the morning dew and takes the east field first.", "The reeve cuts one stalk open, and swears.", "One black ear in the north field. By night, forty.", "The rot shows at the stalk-foot, soft and sour. The farmer burns his boots.", "A grey mould on the barley, and then the smell.", "The grain-heads are black to the root, and the field smells sweet and wrong.", "The reeve walks a row of rot and tears off a stalk, and it crumbles."], "pass_alt": ["The blight stops at the field edge. What is left comes in early and thin.", "The rot burns out. Bellmire salvages whatever the fire did not reach.", "It ends. The barns take a half-harvest and are told to make it do.", "The last blackened row burns, and the rot has nowhere left to go.", "The blight stops. What came in is thin, early and ours.", "It burns out at the hedge. The barns take half of what was promised.", "It stops at the burned line. What is left is harvested nervously.", "The blight dies back. So has a third of the harvest.", "The rot burns out with the stubble. Next year's seed is clean.", "The blight is done. The fields are bare and the ground is sound.", "It is over. What was saved is counted and the price settles.", "The last black field is burned. The smoke smells like a bad year ending.", "The rot stops at the fallow. The seed corn is clean and guarded.", "The blight dies with the frost. The barns are short but honest.", "Finished. The reeve walks clean rows and says so in the square.", "The fields are cleared and limed. The next sowing is already argued over.", "The rot stops at the ditch and goes no further. The surviving rows are cut green.", "The last black field is burned. The smoke tastes of a bad year.", "The blight burns itself out. What stands is cut early, bound thin and counted twice.", "The wind turns and the rot does not follow. Bellmire salvages what it can.", "The burning ends. The fields are ash, with a few green stripes.", "The blight is done. The granary keeps a tally nobody enjoys reading.", "The rot stops at the burned strip, as if it had read the warning.", "What the blight left is brought in fast, and counted with grim thanks.", "The black fades from the leaf; the surviving rows stand up, thin but clean.", "The last blackened row is burned. The rest is thin, but sound.", "The rot stops at the hedge. What is behind it is brought in early.", "The pit is covered with earth, and nobody plants there this year.", "The last burning stops at the field wall. What grew is cut early and counted twice.", "The rot is out. The ground will be sown again, and watched."]}, "coldsnap": {"begin": "The cold comes early and hard - the Ford freezes over in a night.", "during": ["Firewood costs what wine cost last week, and the queue for it is longer.", "The Watch walk in pairs now, because one man alone stops moving.", "The Ford is a road now, and nobody trusts it enough to use it.", "The forge is the warmest room in Bellmire, and the smith charges for the privilege.", "Water freezes in the bucket between the well and the door.", "Caravans turn back at the hill, and the market has empty boards.", "They bring the lambs indoors and share the floor with them.", "The chapel takes in whoever has no fire, and the chapel is full.", "Nails of ice hang off every eave, long enough to be dangerous.", "The well head is thawed each morning with a kettle.", "One oven bakes for the whole street, to save the wood.", "The garrison drills indoors and complains, which keeps it warm.", "Cattle breath stands in the byre like smoke that will not leave.", "Two nights running, nobody goes further than the next door.", "The river takes a skin of ice and the ferry stops for the first time in years.", "Firewood doubles in price by noon and the Watch stands over the woodpile.", "The old and the young are moved into the Keep hall together.", "Livestock is brought indoors and lives among the household.", "Building stops: the mortar will not set and nobody pretends it will.", "The Ford is ice, so the trade is ice too - nothing moves either way.", "Firewood is rationed and the rationing is read out by the crier.", "The wells are broken open with a mallet each morning.", "Work in Craft Row halts; the forge is the warmest room in Bellmire.", "The chapel is full because the chapel is heated.", "Breath smokes in the market; the stalls sell hot cider and nothing else.", "The smiths run the forges all night, not for work but for warmth.", "The pump is frozen. Snow is melted for the soup.", "Sheep are brought into the houses. Nobody complains.", "The Watch walks double shifts in every cloak it owns.", "Frost cracks the water-barrels one by one, like slow thunder.", "The pump is frozen solid, and the well-rope is stiff as a bar.", "Breath hangs in the air like small ghosts.", "Ice on the inside of the shutters; the hearth gets all the love.", "A lamb is carried inside, wrapped in a good coat.", "The Ford is a pale road, and the carters test it with a pole and a prayer.", "The stew freezes between pot and bowl, and the cook weeps.", "Ice on the inside of the shutters, and the children breathe clouds at the table.", "The well-rope freezes and the Watch break it with a mallet.", "Sheep are brought into the hall, and the hall smells of sheep.", "Frost on every beard in the tavern, and no one takes his coat off.", "The water bucket has a lid of ice by morning, and the lid is thick.", "Frost on the inside of the shutters. The fire is not enough.", "The ford-ice sings in the night, long and low, and then it is quiet.", "Fires are banked high and the neighbours sleep three to a room.", "The Watch stamps on the bridge in the dark and counts doors with smoke at the chimney.", "The well rope freezes stiff and has to be thawed to be used.", "Breath hangs in the lane. Nobody lingers.", "Ice forms inside the water-barrel, an inch each night."], "pass": "The thaw comes. The Ford runs again, and Bellmire counts who it kept.", "cost": "Livestock lost and work stopped: building, trade and the fields all halt until the thaw.", "begin_alt": ["The cold comes early and hard, and the Ford freezes over in a night.", "Winter arrives a month ahead of schedule and makes itself at home.", "Ice on the inside of the shutters by morning. This will be a bad one.", "The Ford freezes in a night, and the cold is not finished.", "Winter comes early and hard, and the firewood price rises with the sun.", "Cold enough by dusk that the ground rings underfoot.", "The cold arrives overnight and takes the fen's water with it.", "Frost on the inside of the shutters by morning - this one means to stay.", "The cold arrives early and hard, and the Ford freezes in a night.", "Ice on the inside of the shutters by morning.", "The river stops moving. So does most of Bellmire.", "A cold out of the high country that stops work where it finds it.", "The Ford is ice thick enough to walk and too thin to trust.", "The frost comes down before the harvest is fully in.", "Cold enough that the mortar will not set and the masons go home.", "The wells skin over. The firewood is counted like grain.", "Frost in the first week of harvest. The pond goes solid and the pump-handle sticks to the hand.", "The cold drops out of a clear sky. By dawn the Ford is glass.", "Breath hangs in the air. The cattle bunch in the barns and will not be moved.", "A hard frost comes a month early and finds every field still standing.", "Ice on the trough, ice on the latch, ice in the beard. The cold came with no warning.", "The wind swings north and the temperature falls off a cliff.", "Frost writes on every window in a single night, and the river stops mid-sentence.", "The cold arrives early, uninvited, with its boots on the table.", "The crier announces a cold of the sort that has names, and none of them polite.", "The first frost comes early and does not leave.", "A wind from the north with teeth in it. The pond is hard by evening.", "Every puddle is glass at dawn, and the geese leave in the night.", "Ice on the inside of the glass. The Ford rings like a plate when a boot comes down.", "The cold arrives overnight and the water-butts crack with a sound like a shot."], "pass_alt": ["The thaw comes. The Ford runs, and Bellmire counts who it kept.", "The ice gives up. Water moves again, and so does the town.", "The cold breaks. The first cart over the Ford gets a cheer it did not expect.", "The ice on the Ford breaks up and goes downriver in plates.", "The thaw arrives. The eaves drip all day and nobody minds the mud.", "It warms. The chapel empties, and the fires go out one at a time.", "The thaw comes. The town counts who came through, and how much wood is left.", "It breaks, and the river runs again. Nobody cheers; it is too early for that.", "The thaw. Water moves in the river and the Ford is a ford again.", "The cold lets go. The scaffolds fill up with masons by noon.", "Ice off the river, mud in the lanes, and everybody glad of the mud.", "The frost breaks. The building starts where it stopped.", "Warm wind off the water. The town stretches and gets back to it.", "The thaw comes. The lost livestock is counted and the rest turned out.", "The river runs. The traders come down it the same day.", "Over. The firewood that is left is stacked for next time.", "The ice cracks and the Ford groans and runs. Bellmire thaws and takes the count.", "The wind comes round to the south. Icicles drip, and then fall.", "The cold lets go. Firewood is cheap again by week's end.", "The frost breaks. The town unbundles itself and goes back out to work.", "A grey thaw. Mud, meltwater, and the long list of who did not make it.", "The snap ends. The Ford runs, and the ferryman wants his pole back.", "Icicles drip. A drip, then a trickle, then the sweetest sound in the valley.", "The Ford groans, cracks, and runs again; the carters cheer.", "The sun comes out and warms the thatch, and the town sheds its coats one by one.", "The ice cracks on the river like a shot. The thaw has come, late and welcome.", "Eaves drip. For the first time in days, nobody is at the woodpile.", "The Ford runs again. Bellmire counts who it lost to the cold.", "The ice goes out of the Ford with a long groan. Bellmire takes off its second coat.", "The cold lets go. The carters are on the road before the sun is."]}}, "events": {"bandit_camps": [{"name": "The Gallows Oak", "leader": "Red Harl", "appears": "Red Harl's lot have taken the west road. No caravan reaches the Ford unbled.", "while": "Trade caravans are robbed; the market runs short and prices climb.", "cleared": "Red Harl hangs from his own Gallows Oak. The west road is open again."}, {"name": "The Mire Nest", "leader": "Sedge the Toll", "appears": "Sedge the Toll holds the fen path and taxes everyone who is not her.", "while": "Every trader by the fen pays Sedge first; the town's cut shrinks.", "cleared": "Sedge the Toll pays her own toll at last. The fen path clears."}, {"name": "The Burnt Mill", "leader": "Cob Ashfoot", "appears": "Cob Ashfoot's raiders have holed up in the burnt mill, firing a field a night to keep the town afraid.", "while": "A field burns most nights; harvest and morale both drop.", "cleared": "The Burnt Mill burns one last time. Cob Ashfoot runs, and keeps running."}, {"name": "Scarside Camp", "leader": "The Weasel", "appears": "The Weasel's crew squat at the scar's edge, robbing the delvers who climb out.", "while": "Returning delvers are waylaid; their gold and loot never reach Bellmire.", "cleared": "Scarside Camp is cleared. Delvers come up to friends now, not knives."}, {"name": "The Drover's Rest", "leader": "Juno Blackhand", "appears": "Juno Blackhand has taken the drovers' inn on the north road and left the sign hanging.", "while": "Livestock driven to market never arrive; the pens stand empty on market day.", "cleared": "The Drover's Rest changes hands again. Juno Blackhand does not leave with it."}, {"name": "The Quarry Camp", "leader": "Old Peck", "appears": "Old Peck's lot have moved into the worked-out quarry and are selling Bellmire its own stone back.", "while": "Cut stone and lime go missing; building in town stalls for want of either.", "cleared": "The Quarry Camp is emptied out. The stone comes down the road at an honest price."}, {"name": "The Lampless Road", "leader": "Wick Harrow", "appears": "Wick Harrow's crew put out the road lamps one by one, and work the dark they made.", "while": "Nobody travels after dusk; the night trade stops and the Ford shuts early.", "cleared": "The lamps burn the whole length of the road again. Wick Harrow walks it in chains."}, {"name": "The Weir Camp", "leader": "Marek Two-Coin", "appears": "Marek Two-Coin has fortified the old weir and charges the river for using itself.", "while": "River trade pays twice; the Ford's takings fall while the weir stands.", "cleared": "The Weir Camp is broken open. The river runs toll-free again."}, {"name": "The Ashen Barrow", "leader": "Grell the Patient", "appears": "Grell the Patient has dug into the barrow mound and watches the market road out of it.", "while": "Market-bound carts are picked off; stalls stand empty on market day.", "cleared": "The barrow is emptied of the living. Grell the Patient stays behind in it."}, {"name": "The Hollow Stand", "leader": "Ivett Crow", "appears": "Ivett Crow's archers hold the wood where the road bends, and they do not miss twice.", "while": "Couriers and tax carts are lost at the bend; news and coin both arrive late or not at all.", "cleared": "The Hollow Stand is cleared. The road bends past nothing worse than trees."}, {"name": "The Shepherd's Fold", "leader": "Dunn Halfhand", "appears": "Dunn Halfhand has taken the high fold and keeps whatever flock he finds in it.", "while": "Wool and mutton stop coming down off the hills; the cloth trade and the tavern both feel it.", "cleared": "The Fold changes shepherd. Dunn Halfhand leaves with a quarter hand and no flock."}, {"name": "The Lime Kiln", "leader": "Mad Tibb", "appears": "Mad Tibb's crew sleep in the lime kiln and come out white as ghosts to work the road.", "while": "Lime and mortar never reach the masons; whatever Bellmire is building stops where it stands.", "cleared": "The kiln is cold and empty. Mad Tibb is walked back to town the colour of chalk."}, {"name": "The Sunken Boat", "leader": "Hask the Ferryman's Brother", "appears": "Hask has swamped a boat across the narrows and robs whoever stops to haul it clear.", "while": "The narrows are blocked; barges wait, and what they carry spoils in the hold.", "cleared": "The Sunken Boat burns to the waterline. Hask swims for the far bank and is met on it."}, {"name": "Blackbrier Hide", "leader": "Iver Cutgrass", "appears": "Iver Cutgrass has cut a camp into the blackbrier where no horse can follow.", "while": "Foot traffic on the south track is robbed; the smaller traders stop coming at all.", "cleared": "Blackbrier Hide is burned out. The south track carries packs again."}, {"name": "The Charcoal Camp", "leader": "Mother Soot", "appears": "Mother Soot and her burners hold the charcoal stands above the wood.", "while": "Charcoal runs short; the forge works half days and smith prices climb.", "cleared": "The Charcoal Camp is taken. The forge burns a full day again."}, {"name": "The Rook Field", "leader": "Carrow Dace", "appears": "Carrow Dace has set his crew in the rook field, where the crop stands tall enough to hide a man.", "while": "Harvest carts are stopped at the field edge; grain comes in short at the measure.", "cleared": "The Rook Field is cut early and cleared. The measure fills honestly again."}, {"name": "The Salt Road Camp", "leader": "Tam Pell", "appears": "Tam Pell has taken the salt road where it narrows, and charges the narrow part.", "while": "Salt and cured stores arrive dear; preserved food in town spoils faster for want of it.", "cleared": "The Salt Road Camp is broken. Salt comes in at the old price."}, {"name": "The Beekeeper's Hut", "leader": "Hollis Grin", "appears": "Hollis Grin has turned the beekeeper out of his own hut and kept the bees.", "while": "Honey, wax and candle stock dry up; the apothecary brews slower without wax.", "cleared": "Hollis Grin is stung out of the hut. The beekeeper goes back to his bees."}, {"name": "The Dry Ferry", "leader": "Nils Odd", "appears": "Nils Odd has taken the old ferry landing upriver and runs his own crossing at his own rates.", "while": "Half the river trade goes around Bellmire entirely; the Ford takes less each day.", "cleared": "The Dry Ferry is sunk at its moorings. The river comes back to the Ford."}, {"name": "The Ox Road Camp", "leader": "Bram Sallow", "appears": "Bram Sallow holds the ox road and takes a beast from every team that passes.", "while": "Hauling costs double; stone, timber and grain all arrive late and dear.", "cleared": "The Ox Road Camp is cleared out. The teams come in whole."}], "monster_camps": [{"name": "The Bone Field", "of": "risen dead", "appears": "Something below spat up its dead, and they are gathering in the north field.", "while": "The dead multiply nightly and gnaw at the outlying farms.", "cleared": "The Bone Field is put down. The north field is only a field again."}, {"name": "The Slime Warren", "of": "slimes", "appears": "A slime nest has taken the old quarry, and it doubles every night it is left alone.", "while": "The quarry is lost, and the nest creeps toward the homes.", "cleared": "The Slime Warren is burned out. The quarry stops twitching."}, {"name": "The Belltower Roost", "of": "cave bats", "appears": "A roost of cave bats has taken the bell-tower; they foul the wells and spook every horse in town.", "while": "The wells need watching, and the beasts are restless while they hang there.", "cleared": "The Roost is cleared. The bell-tower is quiet. Almost."}, {"name": "The Sedge Mound", "of": "bog frogs", "appears": "The fen has gone loud - bog frogs the size of dogs have mounded up in the sedge.", "while": "The fen path is lost, and the fishers work the river or not at all.", "cleared": "The Sedge Mound is cleared. The fen is merely unpleasant again."}, {"name": "The Silk Barn", "of": "cave spiders", "appears": "A barn on the south road has gone white - cave spiders came up out of the scar and took it.", "while": "The south road is spun shut; nothing moves past the barn after dusk.", "cleared": "The Silk Barn burns. The south road is clear, and nothing is watching it."}, {"name": "The Gnaw Pits", "of": "scar rats", "appears": "Scar rats have got into the old root pits, and they are not the size rats are meant to be.", "while": "Stores are gnawed through nightly; what the town keeps, it keeps losing.", "cleared": "The Gnaw Pits are flooded out. The stores hold their weight overnight again."}, {"name": "The Drowned Pen", "of": "bog lurkers", "appears": "Something came up the flooded ditch and has settled in the stock pen at the water's edge.", "while": "Livestock go a head a night, and the herds will not drink near the water.", "cleared": "The Drowned Pen is cleared and the ditch dug out. The herds drink again."}, {"name": "The Candle Wood", "of": "scar wisps", "appears": "Lights have taken the coppice east of town, and they walk the paths at dusk like a procession.", "while": "The woodcutters refuse the coppice; firewood and charcoal run short in town.", "cleared": "The Candle Wood goes dark. The cutters go back in by daylight, then by dusk."}, {"name": "The Kiln Nest", "of": "fire beetles", "appears": "Fire beetles have bored into the brick kiln and glow in its mouth all night.", "while": "The kiln cannot be fired; brick, tile and pottery all stop at once.", "cleared": "The Kiln Nest is smoked out. The kiln fires clean, and the tiles come again."}, {"name": "Gibbet Hill", "of": "risen dead", "appears": "The hanged have got up off Gibbet Hill, and they keep to the road they knew.", "while": "The north road belongs to the dead after dark; nothing travels it and the post stops.", "cleared": "Gibbet Hill is put down and the ground turned. The road is only a road."}, {"name": "The Granary Swarm", "of": "scar wasps", "appears": "A nest the size of a cart hangs in the granary roof, and this is not the season for it.", "while": "The granary cannot be worked; stored grain spoils where it stands.", "cleared": "The Granary Swarm is burned out. The grain is turned, and most of it is saved."}, {"name": "The Stone Yard", "of": "cave trolls", "appears": "Two things out of the deep have taken the mason's yard and are eating the mortar.", "while": "Cut stone and finished work are wrecked nightly; every build in town slows.", "cleared": "The Stone Yard is retaken. The masons find their tools, and a troll's tooth in a block."}, {"name": "The Thornwake", "of": "scar hounds", "appears": "Something hound-shaped dens in the thornwake, and it hunts in a pack now.", "while": "Flocks and herds are taken nightly; the pens empty and the drovers will not go out.", "cleared": "The Thornwake is cleared. The flocks sleep out again."}, {"name": "The Reed Hollow", "of": "bog leeches", "appears": "The reed hollow has gone thick with leeches the size of a forearm.", "while": "Nobody will cut reed or draw water there; thatch and water both come from further off.", "cleared": "The Reed Hollow is drained and burned. The reed cutters go back down."}, {"name": "Potter's Field", "of": "risen dead", "appears": "The nameless graves in Potter's Field are opening from the inside.", "while": "The dead wander in from the south each night; the gate shuts an hour earlier.", "cleared": "Potter's Field is put down and dug over. The south gate keeps its hours."}, {"name": "The Rookery Barn", "of": "grave moths", "appears": "Grave moths have taken the rookery barn, and the cloud of them is visible from the wall.", "while": "Stored cloth, wool and grain sacks are eaten through; the market loses a stall a week.", "cleared": "The Rookery Barn is smoked out. What is stored stays stored."}, {"name": "The Split Stone", "of": "cave centipedes", "appears": "Something long and many-legged is coming up through the Split Stone, one after another.", "while": "The quarry stands idle; building work in town stops where the stone runs out.", "cleared": "The Split Stone is sealed and the nest burned. The quarry rings again."}, {"name": "The Hog Mire", "of": "mire boars", "appears": "The mire boars have grown wrong and bold, and they hold the lower fields.", "while": "The lower fields are rooted up; this season's crop is halved where they walk.", "cleared": "The Hog Mire is cleared, and the town eats well for a week."}, {"name": "The Chalk Pit", "of": "bone crawlers", "appears": "The chalk pit has filled with crawling things made mostly of other things' bones.", "while": "Lime and chalk stop coming up; mortar runs out and the masons down tools.", "cleared": "The Chalk Pit is cleared to the floor. The masons take up tools again."}], "wandering_boss": {"name": "The Scarred Lord", "appears": "A lord has climbed out of the scar and walks the open country - and it has grown to match the town it hunts.", "while": "It razes an outlying farm each day it roams, and draws the dark along behind it.", "cleared": "The wandering lord falls in the open field. Bellmire drags the body home as proof.", "note": "Scales to the town's level: a lesser lord early, a greater lord once Bellmire is a city. Reuse the eight canon lords; never a new one.", "appears_alt": ["Something that should be under the scar is walking the open country, and it has grown to fit the town it is coming for.", "A lord has climbed out of the dark and taken to the fields. It gets larger the nearer it comes.", "The scar let one out. It is wearing the shape of the town's own strength.", "A lord is out of the scar and loose in the open, and it is bigger than the last one that tried.", "The deep sent one up into daylight. It has the measure of the town already.", "A crowned thing walks the fields, and the holdings empty ahead of it.", "A lord is out of the scar and walking under the sky, and it has grown into the town's own measure.", "Something crowned has left the dark and taken the open road.", "The scar gave one up. It is in the fields, and it is the size of Bellmire's best year.", "A lord walks the open country, and the holdings go dark ahead of it.", "One of them is out. It came up into daylight and did not mind the daylight.", "A lord is loose above ground, grown to match whatever Bellmire has become.", "The deep sent a crowned thing up the stair and out the door.", "A lord is in the open fields, and it is wearing the town's own strength for size.", "A lord is walking the open country, and the fields remember its shadow before it passes.", "The scar's own captain has taken to the road. It grows as the town grows, and so does the fear.", "Something with a name is crossing the open fields, scaled to the size of the town that must meet it.", "A lord out of the dark crosses the farmland at its own slow pace, and the dogs have gone silent.", "The wandering lord has been seen at the treeline, exactly as large as it needs to be to frighten you.", "A canon lord has left the scar and is walking up the valley. Bellmire is on the way, and knows it.", "The scar has sent one of its lords up to walk the country. It looks about the size of Bellmire's next worst day.", "A tall dark shape crosses the far hills at dusk, and the shepherds come in early.", "The lord that climbed out of the scar has grown to fit the town it hunts, and it is taking its time.", "A lord walks the open fields in daylight and does not hurry. The farm dogs go quiet.", "Something from below stands on the ridge and counts Bellmire's roofs.", "The scar's lord is above ground, and has the look of a thing that was promised a town.", "The Scarred Lord is walking the open country again, bigger than the last time.", "A farmhand ran in from the fields to say a lord is out and walking.", "The scar has let a lord out, and it has grown to the size of the town it hunts."], "while_alt": ["A holding goes dark each night it roams, and the dark follows it home.", "It burns an outlying farm a day and drags the deep country along behind it.", "Nothing stays settled where it walks; the far farms empty ahead of it.", "A farm goes to ash each day it walks, and the dark thickens where it slept.", "The outlying holdings fall one by one, and what follows it does not leave.", "It takes a holding a day and leaves the deep sitting on the ruin.", "It burns one outlying holding a day, and the dark it drags stays on the ruin.", "A farm a day goes to ash, and the deep settles where the farm was.", "The far holdings empty ahead of it; each one lost costs the town its yield.", "It takes a holding each day it roams, and the ground behind it does not recover.", "One outlying farm razed a day, and monsters thicken in its wake.", "Each day it walks costs Bellmire a holding and leaves the dark sitting on it.", "A holding a day, burned, and what follows the lord does not leave when it does.", "The outlying farms fall one a day, and the deep moves up into the gaps.", "Each day it walks, another farm goes dark, and the dark does not go back.", "An outlying farm falls every day it roams, and the night comes earlier behind it.", "The fields it crosses lie fallow after. The people on them do not come back.", "It keeps the pace of a funeral and razes a holding a day.", "Another farm lost with every dawn. The dark trails it like a train.", "It razes one steading a day, and the stillness after is the worst of it.", "Each day it walks, an outlying holding is razed, and the dark it drags settles on the ruin.", "One farm a day goes down to ash, and the dark stays on the ground where it stood.", "It razes a holding at every dawn, and the shadows it leaves do not lift.", "The outlying farms fall one by one, a day apiece, each ruin left darker than the last.", "Every day it roams, one more steading is burned flat and haunted for it.", "A farm a day is razed, and the dark follows the lord home and lingers on the wreck.", "It razes one outlying farm for every day it roams, and leaves the dark on the ruin.", "Each day it walks, another outlying holding is razed and the dark stays on the ground.", "One farm a day goes down while it roams, and the dark stays where it stood."], "cleared_alt": ["The wandering lord goes down in the open field, in daylight, in front of everyone.", "It falls at last on honest ground. Bellmire hauls the carcass back as proof.", "The lord is put down outside the walls. The farms come back one cart at a time.", "The lord falls in the open, under the sky, and the field keeps the mark.", "It goes down outside the walls. The farms are back inside a week.", "The wandering lord is killed in daylight. Bellmire makes a cartload of proof.", "The lord goes down in the open field, in daylight, with the whole town watching.", "It falls outside the walls. The farms are reoccupied within the week.", "The wandering lord is put down on honest ground and dragged home as proof.", "It dies in the open. The field keeps the mark and the town keeps the story.", "The lord falls under the sky. The holdings light their fires again that night.", "Put down in the stubble, in front of everyone. The dark goes back down.", "The crowned thing falls in the open country, and the far farms come back.", "It is killed in daylight, outside the walls, and Bellmire makes a cartload of proof.", "The wandering lord falls in the open, the field goes red, and then it is only a field.", "It drops at last in the sunlight, and Bellmire hauls the proof back by cart.", "Its walk ends in the long grass. The town carries the head home, or nobody would believe it.", "The wandering lord is brought down in the open country, and the dark it dragged behind it thins and goes.", "The field holds the body and the farms hold their breath. Then both let go.", "It is done in daylight, which the scar did not expect. The town counts the cost, then the cart.", "The lord falls on open ground, and Bellmire drags the proof home on a hurdle.", "The wandering lord is dead in the barley. The dark lifts off the ruins, slowly.", "It goes down at last, and Bellmire counts the farms it will have to rebuild.", "The lord's long walk ends in a ditch. The town cheers, then goes to look at the damage.", "The lord is brought down in the open. The delvers bring the head; the farmers bring the bill.", "The country is its own again. The lord lies where it fell, and the crows are already deciding.", "The wandering lord is down in the open field, and Bellmire hauls the body home.", "The Scarred Lord falls in the open country. The carts go out to fetch it.", "The lord is dead in the field, and the dark lifts off the ruins."]}}, "hour_cries": {"1": {"dawn": ["Cock's up and the fires are not. Blow on them.", "Frost on the thatch. The thatch has seen worse.", "First bucket's drawn. Mind the rope, it's mended twice.", "Mud on the path and the well's half frozen. Fetch it anyway.", "Somebody's goat got loose again. The fence wants a post.", "Grey sky, cold hands, thin smoke. Another morning in Bellmire.", "Ash in the hearth, wet kindling, and no one to blame. Light it anyway."], "noon": ["Sun's overhead and the soup's thin. Both will do.", "Noon bell, such as it is. Somebody hit the pot.", "Dust on the road and bread on the sill. Eat.", "The shade is free and the water's not. Share both.", "Flies on the meat and the meat is all there is. Cut around them.", "Midday and the road is empty. Nobody coming today either.", "The ferry rope is frayed and the ferryman is eating. It can wait."], "dusk": ["Light's going. Shutters up, patch the gaps with rag.", "Count the children, count the hens, bar the door.", "The Watch has one lantern. It is walking the long way round.", "Pull the skins across the windows. Glass is for other towns.", "One fire for six huts. Bring your own stick to burn.", "The dogs are barking at nothing. Let them bark.", "Patch the roof before the rain, not after. Rain is coming."], "night": ["Dark and quiet. Quiet is all we can afford.", "One lamp lit in the Hall. The Chief is counting again.", "Wind in the thatch. It is only the wind.", "Bolt the door with what you have. A chair will do.", "The river's loud tonight. Louder than anything else out there.", "Stars and mud. Those are free, at least.", "A cough from the third hut and a candle end burning. Leave them be."]}, "2": {"dawn": ["Smoke from every chimney and the baker's already cursing.", "Carts on the lane before the light. Good. Somebody is buying.", "The Watch changes at first light. They are on time, mostly.", "The well queue is three deep already. Word travels when the water's clean.", "Hammer on the forge before breakfast. The smith has orders.", "First light on the wall and the mortar's holding. Good wall.", "The carter's early and the lane is dry. Make use of it."], "noon": ["Noon bell, struck properly. The clapper was mended last week.", "Market's full and the lanes are loud. Mind your purse.", "Hot loaf, cold ale, and a queue at the guild post.", "The inn's full and the cook is shouting. Busy is better than quiet.", "Ox carts lined up at the mill. The grain came in heavy this year.", "A guild flag on the post and two more names on the roll.", "New thatch on the mill-house and the smell of fresh straw. Looks like money."], "dusk": ["Lamps going up along the lane. Lit by hand, every one.", "Shutters closed, doors barred, ale poured. Right order.", "Day's trade counted. It came out higher than last month.", "Tallies scratched on the beam at the gate. More in than out today.", "Smoke from the bakehouse and the smell carries to the lane. Supper.", "The mason's packed up for the night. The chapel wall is a foot higher.", "The smith banks the forge and the lane goes quiet. A day's work done."], "night": ["The lamps hold and the Watch walks. Sleep.", "Lantern at the gate and a dog at every door.", "A late light at the guild post. Someone is writing names.", "Two men on the gate and a bell they can reach. That's enough.", "The dogs sleep on the step, not under it. Things are better.", "Quiet night. The kind you earn, not the kind you get for free.", "The gate bar is oiled and the Watch is warm. Both are new."]}, "3": {"dawn": ["Bells for first light, and every one of them in tune.", "The mill's turning before the sun. Flour by breakfast.", "Whitewash dry on the south lanes. The roses opened overnight.", "Fresh bread on the counter before the shutters open. Bellmire keeps time.", "Three carts waiting at the gate and the road is swept. We are ready.", "The fountain runs clear and the birds are in the eaves. Good morning.", "Dew on the paving and the lamps trimmed. The lamplighter earns his bread."], "noon": ["Noon bell, and the market hall's doors stand open. Come in.", "Full tables at the inn and not a crumb wasted.", "The square is busy and nobody is hungry. Remember that.", "Guild meeting at the hall and every chair is taken. Good problems.", "The granary is locked because it's full, not because it's empty.", "Children in the square and not one of them hungry. Count that.", "The scales at the market hall are sealed and true. Trade here is honest."], "dusk": ["Lamps lit on every lane. Nobody walks in the dark here now.", "Evening bell. Gates closing, hearths banked, accounts squared.", "The wall is walked, the water is clear, and the day was good.", "The watch changes cleanly and the relief is sober. Standards.", "Doors close by choice tonight, not by fear. That is the difference.", "Candles in the chapel windows and the hymn carries to the wall.", "The hall steps are swept and the ledgers shut. The town is in order."], "night": ["Lamps burn all night on the main road. The Watch uses them gladly.", "Stars over a town that does not need to hide. Be glad of it.", "The bell is quiet and the town is not afraid. Sleep well.", "The town sleeps with both eyes shut. It has earned the right.", "A full larder, a locked gate, and a town that remembers lean days.", "Moonlight on good stone. This is what it was all for.", "The watch walks in pairs and the gate is lit. Nobody is hurried."]}}, "district_life": {"keep": {"1": ["The clerk's ink froze. He wrote with charcoal and nobody noticed.", "One guard at the Hall door. He knows everyone and waves them through.", "The Chief's dog lies across the threshold. Step over it.", "The roof leaks over one corner of the Hall. They have put a bucket there."], "2": ["A ledger sits open on a desk. The desk has a drawer now, and a lock.", "The clerk counts heads at the gate. He writes slowly and means it.", "Footsteps on flagstone. The Hall has a floor, and you can hear who is coming.", "The gate has a bell now. The clerk looks up when it rings."], "3": ["Sealed letters go out with the morning rider. The wax is still warm.", "The steward's boy sweeps the Close at first light. He is thorough about corners.", "A lamp burns in the Hall all night. The Chief reads late.", "The Hall doors are oiled. Nobody hears them open any more."]}, "temple": {"1": ["The bell has no clapper. The sexton hits it with a stone and it carries.", "Herbs dry on the almshouse fence. The sick get broth and a blanket.", "The graveside is unmarked. Somebody put a cairn there anyway.", "Two candles at the altar. One of them is a stub."], "2": ["Candles in jars along the aisle. The wax lasts longer than the wick.", "The almshouse roof holds. The beds are straw, but they are dry straw.", "A boy sweeps the chapel step each morning. He has been told it matters.", "The font is cut from one stone. It does not leak."], "3": ["The lamps along the Close burn fish oil now. The smell is worth the light.", "The bell has a rope and a schedule. The sexton keeps both.", "The graveyard wall is mortared. Names go on the stones, not just cairns.", "The chapel bell is tuned. Even the tavern knows the hour."]}, "garrison": {"1": ["The watch sleeps in shifts under a tarp. Nobody sleeps well.", "One sword between four guards. They share it by the week.", "The training yard is a patch of mud with a post in it.", "The watch eats standing up. The pot is never full."], "2": ["Boots dry on a rack by the barracks fire. The rack is new.", "The armoury has a padlock. The sergeant wears the key on a cord.", "A roster is nailed to the wall. The names are spelled differently each time.", "A bench by the barracks door. The old guard sits there and corrects everyone."], "3": ["The watch changes at the bell. The old watch salutes, and the new watch salutes back.", "Arrows are counted out and counted in. The fletcher keeps a tally.", "The yard has sand. Nobody misses the mud.", "Spears stand in a rack, heads up, shafts oiled. A guard checks them twice."]}, "mill": {"1": ["Flour on everything. The miller's cat is white and was not born so.", "The wheel jams on the hour. The miller hits it with a plank and it turns.", "Grain goes in wet and comes out gritty. It is still ground.", "The millstone is chipped. The flour has grit in it and the bread gets the blame."], "2": ["A second stone in the mill. The queue at the door is half what it was.", "The granary has a cat on duty. Mice are fewer. The cat is fatter.", "Sacks are stacked to the beam. The miller counts them by feel in the dark.", "Carts queue at the mill gate. The miller takes them in order."], "3": ["The mill runs all day and half the night. The wheel is greased on a schedule.", "Flour is weighed, bagged and stamped. The baker takes delivery at dawn.", "The granary is dry, ratted and locked. The key is with the reeve.", "The millrace runs clear. The miller's boy skims the leaves each morning."]}, "craft": {"1": ["Smoke and sparks. The smith's neighbours have learned to keep buckets full.", "A potter turns a lump on a flat stone. It is roughly a bowl.", "Nails, hinges, a bent hook straightened. That is the day.", "A bucket of water beside every forge. They use it more than they say."], "2": ["An apprentice works the bellows and watches the fire. He has been told not to blink.", "The tanner's yard smells from two streets away. Nobody visits by choice.", "Chisels are sharpened at first light. The noise wakes the lane.", "The cooper rolls barrels down the lane. People step aside and say nothing."], "3": ["The guild marks its wares. A stamp means somebody stands behind the work.", "Smoke is thinner now. The chimney draws properly and the lane breathes.", "Finished goods hang in the window. The craft quarter sells what it makes.", "Signs hang over every door in the craft quarter. Most are painted. A few are gilded."]}, "market": {"1": ["Three stalls on the green. The prices are what the seller says they are.", "A farmer's cart, a sack of turnips, a argument about weight. Market day.", "Somebody is selling eggs from a basket. The hens are under the cart.", "A man sells string by the yard. He measures it against his arm."], "2": ["Scales at the market gate. The weights are checked once a month.", "Strangers come to trade on market days. They bring salt, and they bring news.", "The awnings go up at dawn and come down at dusk. Rain is somebody else's problem.", "A tally stick hangs at every stall. Debts are cut into it and not forgotten."], "3": ["A price board at the gate. Chalk on slate, wiped and rewritten each morning.", "Caravans stop overnight. The yard has a trough, a fence and a watchman.", "The counting house lamp burns past midnight on market days.", "The stalls have numbers now. The reeve walks the rows and collects."]}, "homes_s": {"1": ["Smoke from every chimney and none of them draw well.", "A child chases a chicken down the lane. The chicken is winning.", "Wash on a line between two huts. It will not dry today.", "Mud to the ankle after rain. The lane has no other name."], "2": ["A fence between neighbours. The first fence was an argument. The second was an agreement.", "Kitchen gardens in the back lots. Cabbages, mostly. Some beans.", "A woman sweeps her threshold and nods to the one across the lane doing the same.", "One well shared between six households. They have agreed on a rota."], "3": ["Window boxes along the lane. Somebody planted herbs. Somebody else planted flowers.", "A cobbled path joins the south lanes to the square. Feet stay dry now.", "Children play in the lane after supper. The lamplighter tells them to move.", "The south lane has drains. Nobody thanks the drains, and nobody wades."]}, "homes_w": {"1": ["The west huts catch the wind off the river. The doors face away from it.", "A dog barks at the ferry. The ferry has not come today.", "Firewood stacked against every wall. It is never enough.", "Nets hang to dry on every fence. The huts smell of river."], "2": ["Shutters on the west lane now. The wind comes through the gaps, not the holes.", "The mill pond is upstream. The wash water is downstream. Everybody knows which is which.", "Somebody has planted a willow by the path. It is thin and leans.", "A plank walk crosses the wet patch. The planks are still pale."], "3": ["The west lane is sheltered. The willow grew and somebody put a bench under it.", "Smoke from the mill and the smell of bread. The west lane eats well.", "A footbridge links the west lane to the market. The carpenter built it on a Sunday.", "Lamps hang along the west lane. The ferryman uses them to find his way home."]}}, "special_tiers": {"stables": {"tiers": [{"name": "The Town Stables", "crier": "Four stalls, a yard and a fence. The boards are patched and the hay is borrowed.", "plaque": "Shod, fed and saddled.", "see": "A patched timber stable block, four open stalls, a mounting block, a plain fence and a trough."}, {"name": "The Watch Stables", "crier": "Eight stalls, a tack room and a farrier's corner. The horses are brushed.", "plaque": "Tack on the left.", "see": "A longer timber stable block, eight stalls, a tiled roof, a tack room door, an anvil and a cobbled yard."}, {"name": "The Great Stables", "crier": "Twelve stalls and a stable master with a ledger. Every horse is counted at dusk.", "plaque": "Every horse counted.", "see": "A stone-footed stable hall, twelve stalls, a slate roof, a cobbled riding yard and a hay loft with a crane."}], "events": {"to_2": {"crier": "The stables have been lengthened. Eight stalls now, and a smith who comes on Thursdays.", "plaque": "Eight stalls."}, "to_3": {"crier": "The stable hall is stone to the knee and slate on top. The Watch rides out in a line now.", "plaque": "Ride in a line."}}}, "guild": {"tiers": [{"name": "The Delvers' Guild", "crier": "The Guild has a room and a book. The table is borrowed. Sign here.", "plaque": "Sign the book."}, {"name": "The Delvers' Guildhall", "crier": "The Guild has the whole hall. Bunks, a contract board and a locker for each name.", "plaque": "Lockers are numbered."}, {"name": "The Grand Guildhall", "crier": "The Guildhall has a banner, a hearth and a wall of names. The wall is already half full.", "plaque": "Names on the wall."}], "events": {"to_2": {"crier": "The Guild has taken the whole hall. Every delver gets a locker and a key.", "plaque": "Mind your key."}, "to_3": {"crier": "The Guildhall is finished. The banner is up and the first names are cut into the wall.", "plaque": "Cut your name."}}}, "bathhouse": {"tiers": [{"name": "The Bathhouse", "crier": "One tub, one boiler and a door that shuts. Wait your turn.", "plaque": "One at a time."}, {"name": "The Public Baths", "crier": "Three tubs, a steam room and a bench for talk. The water is changed daily.", "plaque": "Water changed daily."}, {"name": "The Grand Baths", "crier": "A tiled hall with a hot pool and a cold one. Half the town's business is settled here.", "plaque": "Settle it here."}], "events": {"to_2": {"crier": "The bathhouse has three tubs and a steam room. The queue is shorter. The talk is not.", "plaque": "Three tubs."}, "to_3": {"crier": "The baths are tiled, with a hot pool and a cold one. The Chief has been seen in both.", "plaque": "Hot or cold."}}}, "mage_tower": {"tiers": [{"name": "The Mage's Tower", "crier": "A mage has the top room. The stair is steep and the smoke is not discussed.", "plaque": "Knock twice."}, {"name": "The Wardstone Tower", "crier": "A second mage and a ring of wards on the wall. Do not touch the wall.", "plaque": "Do not touch."}, {"name": "The Spire", "crier": "The tower is taller than the chapel now. At night the top window changes colour.", "plaque": "Look, do not stare."}], "events": {"to_2": {"crier": "The tower has a second mage and a ring of ward-stones. The dogs will not cross the yard.", "plaque": "Wards set."}, "to_3": {"crier": "The tower has been raised a full storey. The top window is lit at all hours, and nobody asks.", "plaque": "Higher than the bell."}}}}, "weather_life": {"onset": {"rain": {"1": ["Rain on the thatch. Every hut finds its own leak.", "Rain sets in. Buckets out, and the roof of the long hut weeps.", "Rain comes down. The hut roofs hold, mostly.", "Rain sets in. The well fills and the lane turns to soup."], "2": ["Rain on the shingles. The gutters carry it off the lane.", "Rain sets in. The carters pull their loads under the awning.", "Rain on the lane. The cobbler's door stays shut and the tavern fills.", "Rain sets in. Hoods up along the craft row."], "3": ["Rain on the slate. The gutters run and the lanes stay dry.", "Rain sets in. The lamplighter wraps his lamps and carries on.", "Rain on the Hall roof. The drains run clear and the guard keeps dry.", "Rain sets in. The market awnings hold and the trade carries on."]}, "overcast": {"1": ["Grey sky over the huts. The washing comes in early.", "Cloud closes the valley. The hens go in without being told.", "The sky sinks onto the huts. Smoke hangs low over the roofs.", "Grey over the valley. The goats stay near the fence."], "2": ["Cloud rolls over the mill. The miller eyes the sky and the sacks.", "The sky goes grey. Shutters half closed, shops lit early.", "Cloud over the craft row. The forge glows brighter for it.", "A grey sky. The carters check their tarps."], "3": ["A grey lid on the valley. The market lights its lamps at noon.", "Cloud over the Hall. The banners hang still and the bells sound flat.", "Cloud settles on the towers. The watch lights the braziers early.", "Grey over the Hall. The bells ring dull and the stalls stay busy."]}, "clear": {"1": ["The sky is clear. Wet thatch steams on every roof.", "Sun on the huts. The washing goes back out on the lines.", "Clear sky. The patched roofs dry and the children are loose in the lane.", "Sun on the huts. The chickens come out to look."], "2": ["Clear sky. The awnings roll back and the market opens wide.", "Sun on the shingles. The mill wheel throws bright water.", "Sun on the craft row. Doors stand open and the hammers ring.", "A clear day. The market stalls fill early."], "3": ["A clear sky over Bellmire. Slate shines and the fountain glitters.", "Blue overhead. The banners lift and the whole square fills.", "Clear over the Hall. The banners stand out and the walls shine.", "Sun on the slate. The fountain runs bright and the square hums."]}, "clearing": {"1": ["The rain stops. Puddles in every doorway, and the mud is knee deep.", "The rain passes. Somebody finds a new leak and tells everyone.", "The rain stops. The roofs drip and the lane is a bog.", "The rain passes. Doors open and the huts air out."], "2": ["The rain passes. Gutters drip, and the lane shines like a new coin.", "The rain stops. The carters pull their wheels out of the ruts.", "The rain passes. The craft row throws open its shutters.", "The rain stops. Wet cobbles shine under the carts."], "3": ["The rain passes. The slate steams and the gutters sing a while longer.", "The rain stops. The square is washed clean and the stalls reopen.", "The rain stops. Drains gurgle and the banners shake themselves dry.", "The rain passes. The square steams and the market wakes again."]}}, "ambient": {"clear": {"1": ["Dry thatch, dry mud. The huts look almost proud of it.", "Sun on the lane. The chickens pick it over like a market.", "A bright day. You can see how much of the roof needs mending.", "Dust on the road. The Watch has no shade to stand in."], "2": ["A bright day. The market awning throws a clean stripe on the stones.", "Sun on the shingles. The mill wheel turns slow and shining.", "Washing out on the south lanes. It will dry before supper.", "A clear sky and a busy square. The carters call it a good day."], "3": ["A bright day. The Hall banners show every colour they own.", "Sun on slate and whitewash. Visitors shade their eyes at the gate.", "The fountain throws rainbows. Children run through them.", "Clear sky, full stalls. The crier skips the weather and lists the prices."]}, "overcast": {"1": ["Grey and still. The smoke lies flat across the huts.", "Low cloud. The Watch lights its one lantern early.", "It will rain by evening. Every hut knows where its leaks are.", "A dull light on the lane. Even the dogs are sullen."], "2": ["Low cloud over the mill. The miller checks his sluice twice.", "Grey light in the square. The stalls light lanterns before noon.", "The air is heavy. Smiths work with the doors wide open.", "Cloud on the hills. The shops sell lamp oil fast."], "3": ["Grey light on the slate. The lamps along the lane come on early.", "Cloud on the valley. The Hall bells sound low and long.", "A dull day, a full square. The awnings come down a little.", "Overcast, and the market does not mind. Coin has no weather."]}, "rain": {"1": ["Rain through the thatch. Buckets in every corner of the long hut.", "The lane is mud to the ankle. Boots stay in it.", "Rain on the huts. Nobody works. Nobody dries.", "Water on the floor, water in the stew. The Chief calls it soup."], "2": ["Rain on the shingles. The gutters run and the barrels fill.", "The lane is wet but the stones hold. Carts keep moving.", "The shops stay open. The doors are shut and the lamps are lit.", "Rain in the square. The awnings sag and the stallholders do not."], "3": ["Rain on slate. It runs off clean and fills the cisterns.", "The lamps hold their light on the wet cobbles. The lane glows.", "Rain and a full square. The covered stalls are the busiest in town.", "Water in the drains and not in the cellars. The town is dry where it counts."]}}}, "works_upgrade_events": {"wall_works": {"gate": {"to_2": {"crier": "The gate has hinges. It opens and shuts and the guard no longer has to stand in it.", "plaque": "Hinged."}, "to_3": {"crier": "The gatehouse is finished. Stone arch, iron-banded doors, and a portcullis that has been tested once.", "plaque": "Shut at dusk."}}, "tower": {"to_2": {"crier": "The watchtower has a floor and a rail. The lookout no longer holds the post with one hand.", "plaque": "Eyes on the valley."}, "to_3": {"crier": "The wall tower is roofed and looped. The watch has a brazier and a view in every direction.", "plaque": "Stood and manned."}}}, "keep_works": {"record_room": {"to_2": {"crier": "The rolls have a room. Shelves, a lock and a clerk who can find things.", "plaque": "Shelved."}, "to_3": {"crier": "The archive is vaulted and dry. Every deed in town has a copy and a number.", "plaque": "Copied and numbered."}}, "treasury": {"to_2": {"crier": "The strongbox has a room and a door. The reeve sleeps in his own bed again.", "plaque": "A room of its own."}, "to_3": {"crier": "The vault is shut with two keys. It takes two men to open it and neither likes the other.", "plaque": "Two keys, two men."}}, "hall_garden": {"to_2": {"crier": "The dooryard has beds now. The bench was carried out by clerks and not carried back.", "plaque": "Beds dug."}, "to_3": {"crier": "The close garden is laid out. A gardener, a sundial and a rule about the grass.", "plaque": "Keep off the grass."}}, "court_bench": {"to_2": {"crier": "The reeve has a bench. The quarrels are heard in order and the shouting is down by half.", "plaque": "Order kept."}, "to_3": {"crier": "The hall has a court. A dais, a gallery and a verdict that stays given.", "plaque": "In session."}}}, "mill_works": {"millrace": {"to_2": {"crier": "The ditch is a race. Planks down both sides and a gate the miller can lift alone.", "plaque": "Planked."}, "to_3": {"crier": "The race is stone and has a spillway. The wheel has stopped worrying about the weather.", "plaque": "Stone to the wheel."}}, "grain_loft": {"to_2": {"crier": "The sacks have a loft. A hoist, a lock and no more mice in the oats.", "plaque": "Hoisted."}, "to_3": {"crier": "The loft is a grain exchange. Bins, a tally clerk and farmers who come to haggle and stay for the beer.", "plaque": "Tallied."}}, "mill_pond": {"to_2": {"crier": "The dam is timber. The pond holds through summer and the boys have been told to stay out.", "plaque": "Dammed."}, "to_3": {"crier": "The pond is a mere. Stone dam, a keeper, and swans that nobody ordered.", "plaque": "Stone dam."}}, "bakehouse": {"to_2": {"crier": "The oven is brick. The baker's hands no longer burn and there is a queue at dawn.", "plaque": "Brick oven."}, "to_3": {"crier": "The bakehouse has two ovens and apprentices. The queue is gone. The bread is not.", "plaque": "Two ovens."}}}, "homes_works": {"kitchen_gardens": {"to_2": {"crier": "The gardens are fenced. The hens stay out and the cabbages stay in.", "plaque": "Fenced."}, "to_3": {"crier": "The garden plots are walled. Every house has a fruit tree and every tree has a quarrel.", "plaque": "Walled and planted."}}, "chimneys": {"to_2": {"crier": "The first chimneys are up. The roofs smoke at one end now, and the cooks can see.", "plaque": "Flued."}, "to_3": {"crier": "Brick stacks on every house. The sweep has a route and a boy to send up.", "plaque": "Brick stacks."}}, "drains": {"to_2": {"crier": "The gutters have edges and a culvert. The lanes are dry enough for shoes.", "plaque": "Edged."}, "to_3": {"crier": "The drains are covered. The grates are cleaned on Fridays and the street smells of nothing.", "plaque": "Covered."}}, "shutters": {"to_2": {"crier": "The window gaps have shutters. A house can be shut at night without a rag and a prayer.", "plaque": "Shuttered."}, "to_3": {"crier": "There is glass in the windows. The sun comes in and the draught is shown out.", "plaque": "Glazed."}}}, "street_works": {"bridge": {"to_2": {"crier": "The bridge has rails. The carpenter says they are for carts, not drunks, and nobody argues.", "plaque": "Railed."}, "to_3": {"crier": "Stone piers and an oak deck. The first loaded cart crossed it and the bridge did not creak.", "plaque": "Stone and oak."}}, "docks": {"to_2": {"crier": "Jetties go out from the bank. A rope and a ring, and the boats sit still.", "plaque": "Tie fast."}, "to_3": {"crier": "The quay is paved and bollarded. A boat can moor and a cart can back to it.", "plaque": "Moor here."}}, "lamps": {"to_2": {"crier": "Oil lamps on the main street. The lamplighter does the round at dusk and again at midnight.", "plaque": "Lit at dusk."}, "to_3": {"crier": "Every lane has a lamp and every lamp has a bracket. The town is walked after dark, on purpose.", "plaque": "No dark corner."}}, "signposts": {"to_2": {"crier": "Fingerposts at the crossroads. Three of the four directions are spelled right.", "plaque": "Pointed."}, "to_3": {"crier": "Painted street names on every corner. A stranger can find the inn without asking.", "plaque": "Named and known."}}}, "market_works": {"scales": {"to_2": {"crier": "Market scales bolted to the post. The weights are stamped and the merchant cannot bring his own.", "plaque": "Weighed fair."}, "to_3": {"crier": "The assay post stands. Weights checked at dawn, and the stamps are the same ones the guild uses.", "plaque": "Stamped."}}, "awning": {"to_2": {"crier": "A roof over the stalls. Market day no longer ends when the rain starts.", "plaque": "Dry trade."}, "to_3": {"crier": "The market hall roof covers every stall. The rain falls on the slates and the coin stays dry.", "plaque": "Covered."}}, "loading_yard": {"to_2": {"crier": "Gravel in the yard. The carters no longer push their wheels out of the mud.", "plaque": "Gravelled."}, "to_3": {"crier": "Cobbles and a drain. The loading bay takes three carts side by side and none of them sinks.", "plaque": "Cobbled."}}, "crier_post": {"to_2": {"crier": "A step and a rail for the crier. He stands above the crowd and the crowd can hear him.", "plaque": "Hear ye."}, "to_3": {"crier": "The herald's post has a canopy and a brass bell. The crowd gathers before he speaks.", "plaque": "Bell and voice."}}}, "craft_works": {"forge": {"to_2": {"crier": "The forge has a chimney. The smoke goes up instead of sideways and the lane can breathe.", "plaque": "Chimneyed."}, "to_3": {"crier": "The smithworks has a water-hammer and a slate roof. The first blade came out straight.", "plaque": "True steel."}}, "tannery": {"to_2": {"crier": "The tan yard has a fence. The smell stays in. Mostly.", "plaque": "Fenced."}, "to_3": {"crier": "Stone vats and a drying loft. The leather is worked indoors and the town has stopped complaining.", "plaque": "Worked clean."}}, "potter": {"to_2": {"crier": "The potter has a wheel. The pots are round now, and the potter says they always were.", "plaque": "Turned."}, "to_3": {"crier": "A kiln and a glaze room. The pottery marks its wares and the market knows the stamp.", "plaque": "Fired and stamped."}}, "ropemaker": {"to_2": {"crier": "The ropewalk has a shed. The twist is done under cover and the hemp stays dry.", "plaque": "Under cover."}, "to_3": {"crier": "The cordage works runs the full length of the lane. Ship rope, cart rope, bell rope, all of it.", "plaque": "Rope for the valley."}}}, "garrison_works": {"training_yard": {"to_2": {"crier": "Posts and a rail around the yard. The recruits no longer wander off mid-drill.", "plaque": "Fenced."}, "to_3": {"crier": "Sand floor, weapon racks, and a sergeant's platform. The yard runs at the bell.", "plaque": "Drill ground."}}, "armoury": {"to_2": {"crier": "Racks and a lock. The arms are counted at dawn and again at dusk.", "plaque": "Counted."}, "to_3": {"crier": "The armoury has stone walls and an iron door. The quartermaster sleeps above it.", "plaque": "Sealed and watched."}}, "stockade": {"to_2": {"crier": "A roof over the lockup. The prisoner gets a bucket and a blanket. The guard gets a chair.", "plaque": "Roof and bucket."}, "to_3": {"crier": "Three cells, a yard, and a duty log. The stockade is built to hold, and it does.", "plaque": "Held."}}, "stable_yard": {"to_2": {"crier": "Stalls and a hay rack. The horses have walls between them and have stopped biting.", "plaque": "Stalled."}, "to_3": {"crier": "The stable yard is cobbled and drained. Twelve stalls, a tack room, and a boy who sleeps in the loft.", "plaque": "Twelve stalls."}}}, "harbour_works": {"crane": {"to_2": {"crier": "A proper crane on the bank. Two men can lift what six could not roll.", "plaque": "Hoisted."}, "to_3": {"crier": "The great crane turns on a stone base. It lifts a full load and sets it where the carter points.", "plaque": "Stone and iron."}}, "chandlery": {"to_2": {"crier": "The chandler has a shop. Tar, rope, and tallow behind a counter, not a barrel.", "plaque": "Stocked."}, "to_3": {"crier": "The chandlery runs the length of the wharf. Lamp oil, sailcloth, and pitch by the barrel.", "plaque": "Outfitted."}}, "wharf": {"to_2": {"crier": "Planks on the mud bank. A boat can tie up without sinking into it.", "plaque": "Planked."}, "to_3": {"crier": "Stone wharf, iron bollards, and a harbour master who writes down every keel.", "plaque": "Moored and logged."}}, "boathouse": {"to_2": {"crier": "A proper shed over the boats. The pitch stays on the hull instead of washing off.", "plaque": "Covered."}, "to_3": {"crier": "The boathouse has a slip and a winch. A hull goes in wet and comes out dry and caulked.", "plaque": "Slip and winch."}}}, "commons_works": {"stocks": {"to_2": {"crier": "Proper stocks on the green. The holes fit and the lock works. The first occupant tested both.", "plaque": "Fitted."}, "to_3": {"crier": "The pillory stands in the square. The carpenter who built it measured his own neck, to be safe.", "plaque": "Stood for all."}}, "watering_trough": {"to_2": {"crier": "A stone trough at the crossroads. The horses drink clean and the dogs wait their turn.", "plaque": "Horses first."}, "to_3": {"crier": "The cistern trough is fed from the spring. It runs all day and the overflow waters the green.", "plaque": "Spring-fed."}}, "notice_board": {"to_2": {"crier": "A proper board on the post. Nails go in straight and the notices face outward.", "plaque": "Read here."}, "to_3": {"crier": "The notice board has a frame and a roof over it. The ink does not run and the news stays up.", "plaque": "Posted."}}, "wash_house": {"to_2": {"crier": "A roof over the wash pool. The linens dry inside when it rains and nobody has to start over.", "plaque": "Roofed."}, "to_3": {"crier": "The wash house has a boiler and a mangle. The sheets come out flat and the women come out dry.", "plaque": "Boiled and pressed."}}}, "church_works": {"lych_gate": {"to_2": {"crier": "The gap in the hedge has a roof. The bearers rest dry and the widow stands beside them.", "plaque": "Roofed."}, "to_3": {"crier": "The parish gate is carved and hung. The dead go in through it and the living take off their hats.", "plaque": "Gated."}}, "almshouse": {"to_2": {"crier": "The lean-to is a house. Four beds, a hearth, and the first old man to sleep through the night.", "plaque": "Four beds."}, "to_3": {"crier": "The parish house has a garden and a nurse. The old of Bellmire have somewhere to go.", "plaque": "Housed."}}, "lamp_row": {"to_2": {"crier": "The tallow dips are oil lamps now, on a rail. The sexton trims them at dusk.", "plaque": "Oil, not tallow."}, "to_3": {"crier": "The lamp wall is done. A name under every light, and the sexton has a ladder.", "plaque": "Names on the wall."}}, "tithe_barn": {"to_2": {"crier": "The tithe has a barn. The grain stays dry and the priest stops losing count.", "plaque": "Under a roof."}, "to_3": {"crier": "The great barn is roofed in tile. The winter store is full and the ledger agrees.", "plaque": "Full to the beams."}}}, "tavern_works": {"brew_house": {"to_2": {"crier": "The ale has a copper now. It tastes like something, and somebody has already named it.", "plaque": "Copper in."}, "to_3": {"crier": "The brewery is open. Casks roll out to the road and the carters leave with them.", "plaque": "Brewed in Bellmire."}}, "bench_yard": {"to_2": {"crier": "Benches in the yard and a hedge for shade. The landlord counts the stools twice.", "plaque": "Sit out."}, "to_3": {"crier": "The inn garden is lit. Lanterns on poles and folk who stay past dark.", "plaque": "Lanterns lit."}}, "skittle_alley": {"to_2": {"crier": "The pitch has a plank lane and nine proper pins. The bets are bigger and the arguments shorter.", "plaque": "Nine pins."}, "to_3": {"crier": "The long alley is covered. A league board went up and the watch lost it fairly.", "plaque": "League night."}}, "smokehouse": {"to_2": {"crier": "The smoke pit has walls and a flue. The ham comes out brown and the dog stays at the door.", "plaque": "Walled in."}, "to_3": {"crier": "The cure house hangs three kinds of ham. The larder holds through the thaw.", "plaque": "Hung to cure."}}}, "sites_works": {"log_pond": {"to_2": {"crier": "The logs have a pond. The sawyers stand on the bank with poles and feel useful.", "plaque": "Poles at the ready."}, "to_3": {"crier": "The basin has a boom and a slide. The logs queue up like townsfolk.", "plaque": "Boom shut at dusk."}}, "lamp_shed": {"to_2": {"crier": "The lamps have a shed. Each one has a number and each number has a man.", "plaque": "Numbered lamps."}, "to_3": {"crier": "The lamp room has a trimmer and a board. The count of lamps matches the count of men.", "plaque": "Lamps and men counted."}}, "bow_rack": {"to_2": {"crier": "The bows have a rack and a roof. They stay dry and so does the temper.", "plaque": "Racked and dry."}, "to_3": {"crier": "The store is locked and every bow is marked. Fewer bows walk home with the wrong man.", "plaque": "Marked and locked."}}, "dairy": {"to_2": {"crier": "The milk has a cool room. The cat is moved out and the churn moves in.", "plaque": "Cool room."}, "to_3": {"crier": "The dairy has a spring and a cheese row. The market asks for it by name.", "plaque": "Cheese by name."}}}, "specials_works": {"paddock": {"to_2": {"crier": "The horses have a paddock. The hedge is no longer the stable's front door.", "plaque": "Gate shut."}, "to_3": {"crier": "The riding ground is raked and railed. The Watch rides it every dawn and the neighbours have stopped complaining.", "plaque": "Dawn drill."}}, "signing_book": {"to_2": {"crier": "The guild has a book. The slate is wiped and the names are kept.", "plaque": "Names kept."}, "to_3": {"crier": "The roll has a clerk and a seal. A delver's line is kept up until it is closed.", "plaque": "Line kept."}}, "boiler": {"to_2": {"crier": "The bathhouse has a boiler. The water is hot and the gossip is hotter.", "plaque": "Hot water."}, "to_3": {"crier": "The cisterns are piped. Every tub runs hot and nobody queues at the kettle.", "plaque": "Piped hot."}}, "wards": {"to_2": {"crier": "The tower has door wards. The latch is warm and the postboy leaves the parcel on the step.", "plaque": "Wards set."}, "to_3": {"crier": "The tower is warded from gate to stair. The dogs avoid it and the mage lets them.", "plaque": "Warded all through."}}}}, "special_tiers_see": {"guild": ["One plaster storey on a timber frame, a plank roof, a notice board and a crate by the door.", "A stone ground floor under a plastered upper storey, a tiled roof and glazed windows.", "A two-storey stone hall with a balcony over the door, two chimneys, iron gates and banner poles."], "bathhouse": ["A low plaster hut with a plank roof, one cold chimney and a plain board over the door. No steam.", "A brick bathhouse with a tiled roof, a boiler cask piped to the roof and one tall flue giving off steam.", "A wide brick hall with a stone sign and water-drop panel, twin boilers, two tall flues in full steam and an iron fence."], "mage_tower": ["A two-storey plaster tower with a plank roof, a wooden spyglass at the top sill and a chalk ring on the ground.", "A three-storey brick and plaster tower with a conical roof, a brass spyglass, a rune ring and two standing stones.", "A tall brick tower with a balcony, an iron fence, lit runes, four lettered stones and a crystal over the spire."]}, "quest_starters": {"qs_bucket_line": {"name": "The Bucket Line", "desc": "Carry four buckets from the Trough to the Brew House. Marta counts them.", "reward_text": "Marta pays in ale and a hot supper.", "level_req": 1, "works": "tavern_works.brew_house"}, "qs_log_haul": {"name": "Haul to the Log Pond", "desc": "Drag six logs from the treeline to the Log Heap. Stack them flat.", "reward_text": "The sawyer pays in coin and shows you the saw.", "level_req": 1, "works": "sites_works.log_pond"}, "qs_light_the_row": {"name": "Light the Row", "desc": "Fill and light the lamps down the street at dusk. Do not skip the end one.", "reward_text": "The Reeve pays a night's coin and thanks you at the door.", "level_req": 2, "works": "street_works.lamps"}, "qs_mend_the_gate": {"name": "Mend the Gate", "desc": "Fetch timber for the town gate and hold the beam while the posts go in.", "reward_text": "The Captain pays in coin and a seat by the fire.", "level_req": 3, "works": "wall_works.gate"}, "qs_weigh_it_true": {"name": "Weigh It True", "desc": "Carry the market weights to the Scales and check each one against the beam.", "reward_text": "The market pays in coin and a free hand at the stalls.", "level_req": 4, "works": "market_works.scales"}, "qs_feed_the_almshouse": {"name": "Feed the Almshouse", "desc": "Take a sack of grain from the tithe barn to the almshouse door.", "reward_text": "The parish pays in coin and a blessing.", "level_req": 5, "works": "church_works.almshouse"}, "qs_charcoal_for_the_forge": {"name": "Charcoal for the Forge", "desc": "Bring three loads of charcoal to the Forge Yard before the fire drops.", "reward_text": "Hob pays in coin and makes you a nail.", "level_req": 6, "works": "craft_works.forge"}, "qs_sign_the_roll": {"name": "Sign the Roll", "desc": "Carry the day's names to the Signing Book at the Guild and see them entered.", "reward_text": "The Guildmaster pays in coin and enters your name.", "level_req": 8, "works": "specials_works.signing_book"}}, "quest_board": {"hub_text": {"title": "The Quest Board", "subtitle": "Notes pinned by the Guild and by townsfolk. One at a time.", "rank_note": "You can take notes at your own rank. A higher note stays pinned out of reach."}, "categories": {"gather": "Gather", "survive": "Survive", "deliver": "Deliver", "slay": "Slay", "town": "Town", "social": "Social"}, "posted": [{"id": "q001", "title": "Three Trout", "note": "Three Bellmire trout for the tavern. Fresh. Not the carp. - Marta, Cask & Cup", "category": "gather", "rank": "F", "reward_band": 1}, {"id": "q009", "title": "Come Back Up", "note": "Go down. Come back up. That is the whole job. - Guild Clerk", "category": "survive", "rank": "F", "reward_band": 1}, {"id": "q020", "title": "Coal for the Forge", "note": "One sack of coal from the yard to the forge. Heavy. Honest work. - Hob", "category": "deliver", "rank": "E", "reward_band": 2}, {"id": "q025", "title": "Rats in the Cellar", "note": "Ten rats. They are in the cellar and they are winning. - Marta", "category": "slay", "rank": "F", "reward_band": 1}, {"id": "q033", "title": "Sweep the Square", "note": "Sweep the square. The broom is by the well. - Reeve", "category": "town", "rank": "F", "reward_band": 1}, {"id": "q043", "title": "Bring a Friend", "note": "Muster with one other hero before you go down. - Guild Clerk", "category": "social", "rank": "E", "reward_band": 2}]},"hub_map_text":{"title":"The Town Map","subtitle":"What Bellmire looks like at its present size.","tier_label":"Level {level}: {tier}","loading":"The map is being drawn.","missing":"No map for this size yet.","plan_note":"A plan of the town at this size. It shows the buildings, not where any one house stands.","plan_note_short":"A plan, not a survey.","size_label":"Map size","size_small":"Small","size_large":"Large","open_large":"Open the large map","close_large":"Close the map","legend_title":"On the map","stage_names":{"1":"Huts and Turf","2":"Tile and Timber","3":"Stone and Wall"},"stage_lines":{"1":"Thatch roofs on turf. Patched, and held together by hand.","2":"Terracotta tile over timber. The lanes have a shape now.","3":"Stone, wall and gate. The town is built to last."},"stage_for_levels":{"1":[1,2,3,4],"2":[5,6,7,8],"3":[9,10,11,12]},"level_notes":["Four huts on a river bank. The cookfire is the middle of town.","A well in the middle, and a few more roofs round it.","The guild post stands by the track. It has a lamp.","Homes along the cart-track. A pen shared by all of them.","Stalls on the square. The first traders have come.","The chapel and its tower, and a small yard behind.","Workshops by the water. The mill wheel is turning.","Barracks and a training yard. The wall has a watch.","A paved square, more lanes, and a busy ford.","A low wall round the middle of town, and a gate on the road.","A full wall with corner towers. Each quarter flies its banner.","Dense streets, a ring of homes past the wall, and every gate in use."],"alt":{"1":"Plan view of Bellmire as huts with thatch roofs on turf.","2":"Plan view of Bellmire with tiled roofs and lanes.","3":"Plan view of Bellmire with stone buildings, walls and a gate."},"tooltip_level":"Level {level} of 12","next_hint":"The map changes at levels 5 and 9.","top_hint":"This is the largest the town gets. The map will not change again.","stale_hint":"The town may have grown since this map was drawn. Look again in a moment."},"hub_season_text":{"title":"The Season","subtitle":"Who stood tallest this season, from the town's own records.","empty_all":"No heroes on record this season. Type !enlist in chat to raise one. The standings fill in as the town reports.","boards":{"deep":{"title":"Went deepest","unit":"floor","empty":"Nobody has gone down yet.","note":"Ranked by the deepest point reached."},"rich":{"title":"Earned most","unit":"gold","empty":"Nobody holds any gold yet.","note":"","note_held_only":"The town reports gold in hand only. This ranks what heroes hold, not what they earned."},"hard":{"title":"Died hardest","unit":"floor","empty":"Nobody has fallen yet, or the fallen have not reported a depth.","note":"Ranked by the deepest point reached before the end."},"lived":{"title":"Lived longest","unit":"days","empty":"The town has not recorded how long anyone has lived.","note":"","note_no_data":"No hero has an age on record yet. This fills in by itself once they do."}},"ranked_count":"{n} ranked","top_of":"Top {top} of {n}","place":"#{n}","tags":{"fallen":"Fallen","living":"Still living","held":"Held now","earned":"Earned","fell":"Fell"},"sub_bits":{"level":"Level {n}","killed_by":"Killed by {name}","day":"Day {n}"},"tie_note":"Equal scores share a place.","unnamed":"(no name)","plan_note":"Standings are rebuilt from each snapshot. A season that has ended is not kept here yet.","alt":{"lead":"First place, {name}","bar":"Bar shows the share of first place"}},"hub_party_panel_text":{"title":"Your Band","banner_delving":"Your band is delving. {n} on the road.","banner_idle":"Gather your party before venturing forth.","idle_hint":"A party shows here once it is below. Muster one with !party in chat.","chip_alive":"{n} standing","chip_fallen":"{n} fallen","chip_burning":"{n} burning","classes_label":"Classes","class_count":"{class} x{n}","strength_label":"Band strength","strength_count":"{alive} of {total} standing","strength_grades":{"strong":"The band is whole.","wavering":"The band is thinning.","failing":"The band is near broken."},"manage_title":"Manage your party","invite_label":"Invite","invite_placeholder":"Hero name","invite_button":"Send invite","join_label":"Join","join_placeholder":"Leader's name","join_button":"Join party","leave_label":"Leave","leave_button":"Leave party","leave_armed":"Press again to leave.","leave_stand_down":"Not pressed again. You stay.","recent_title":"Recent requests","recent_empty":"No party requests yet.","status_labels":{"queued":"Queued","done":"Done","refused":"Refused","expired":"Expired"},"request_lines":{"party_invite":"Invite to {name}","party_join":"Join {name}'s party","party_leave":"Leave the party"},"errors":{"need_name":"Type a hero name first.","need_hero":"Enlist first. You have no hero yet.","already_in":"You are already in a party. Leave it first.","not_found":"No hero by that name.","full":"That party is full."},"overlay_idle":"No band below."},"hub_fallen_text":{"title":"The Fallen","subtitle":"Heroes the scar kept. Each one has a stone here.","empty":"No one has fallen. Yet.","labels":{"taken_by":"Taken by","deepest":"Deepest","slain":"Slain","wore":"Wore","sheet":"Read their sheet"},"units":{"floor":"floor {n}","day":"day {n}","level":"level {n}","foe_one":"1 foe","foe_n":"{n} foes"},"class_prefix":"the {class}","no_cause":"Cause not recorded.","count_note":"{n} on the roll of the fallen.","memorial_note":"The stone keeps what the town wrote down. Nothing more is invented."},"hub_shops_text":{"title":"The Shops","subtitle":"Every shop and the smith: level, what that level may sell, and the shelf.","empty_all":"Bellmire has not reported its shops yet. They appear here once the town's records carry them.","unnamed":"(unnamed shop)","level":"Lv {n}","level_unknown":"Lv ?","sells_up_to":"Sells up to {rarity}","shelf_bare":"The shelf is bare.","shelf_not_published":"The shelf has not been published yet.","trader":{"title":"The trader\\u2019s caravan","here":"In town","away":"Away","passing":"Passing through. What it carries is worth a look.","passing_leaves":"Passing through, leaves in {n} min. What it carries is worth a look.","gone":"No caravan is in town. When one arrives its cargo is listed here.","cargo_note":"The caravan is the only place a higher tier shows at a low shop level."},"price_note":"Prices are the Store\\u2019s own. Selling pays less than buying costs."},"hub_bestiary_text":{"title":"The Bestiary","subtitle":"What the town has met, and what it has only heard of.","count":"{met} met, {unmet} not yet met","met":"Met","rumour":"Rumour","rumour_note":"Only a rumour. No line in the chronicle names it yet.","met_note":"The chronicle has named it.","empty_filter":"Nothing under this heading yet.","empty_all":"The book is blank. It fills as the town meets things.","bad_entry":"One page would not read. The rest is here."},"hub_action_text":{"title":"Ask the Town","subtitle":"Your requests go to the clerk. The town answers when the game is running.","groups":{"Hero":"Hero","Party":"Party","Quests":"Quests","Gear":"Gear","Shop":"Shop"},"status":{"queued":"Waiting for the town","done":"Done","refused":"Refused","expired":"Expired"},"status_hint":{"queued":"The clerk has your request. The game picks it up when it next counts.","done":"The town did it. The chat has the word.","refused":"The town said no. The chat line says why.","expired":"Nobody answered in time. Ask again when the game is running."},"buttons":{"send":"Send request","sending":"Sending\u2026","confirm":"Yes, send it","cancel":"Never mind","clear":"Clear finished"},"confirm_prompt":{"specialize":"A path is chosen once and for good. Send it?","respec":"Your points are undone and dealt again. Send it?","reroll":"The old hero is set aside for a new one. Send it?","sell":"Sold is sold. Send it?"},"sent":"Sent. The clerk has it.","queue_full":"You have {n} requests waiting for the town. Let some finish first.","wait_a_moment":"Slow down. One request at a time.","empty_queue":"You have no requests waiting.","game_off":"The game is not running. Requests wait until it is.","game_on":"The town is listening.","signed_out":"Sign in to send requests. Reading the hub needs no sign-in.","needs_hero":"You have no hero. Enlist first.","bad_name":"That name does not look right. Check it and try again.","kinds":{"enlist":{"label":"Enlist","hint":"Raise a hero and take a place in Bellmire.","queued":"Your name is with the clerk.","done":"You are enlisted. Welcome to Bellmire.","refused":"You are already enlisted, or the roll is closed."},"hero":{"label":"Look at your hero","hint":"Ask the town to read out your hero.","queued":"The clerk is looking you up.","done":"The town has read out your hero.","refused":"The town has no hero under your name."},"wear":{"label":"Wear an item","hint":"Put a carried item on. It must fit the slot.","queued":"The armoury hears you.","done":"The item is on.","refused":"That will not go on. Wrong slot, wrong rank, or not carried."},"dye":{"label":"Dye an item","hint":"Colour a worn item from a dye you carry.","queued":"The dyer has your cloth.","done":"The dye has taken.","refused":"No dye, or nothing worn to colour."},"sell":{"label":"Sell an item","hint":"Sell a carried item to the Store.","queued":"The Store has your offer.","done":"Sold. The coin is in your purse.","refused":"The Store will not buy that."},"buy":{"label":"Buy from the Store","hint":"Spend coin on what the road needs.","queued":"The Store has your order.","done":"Bought. It is in your pack.","refused":"Not enough coin, or the pack is full."},"respec":{"label":"Respec","hint":"Undo your points and deal them again.","queued":"The clerk has your request.","done":"Your points are dealt anew.","refused":"Not now. You cannot respec on the road."},"reroll":{"label":"Reroll","hint":"Set your hero aside and raise another.","queued":"The clerk has your request.","done":"A new hero stands where the old one did.","refused":"The town will not reroll that hero."},"specialize":{"label":"Specialize (once, for good)","hint":"Choose a path. It cannot be changed.","queued":"The path is with the clerk.","done":"The path is chosen.","refused":"You cannot take that path yet, or you already have one."},"party_invite":{"label":"Invite to your party","hint":"Ask another hero to ride with you.","queued":"Your invitation is on its way.","done":"The invitation is sent.","refused":"No such hero, or your party is full."},"party_join":{"label":"Join a party","hint":"Ask a leader for a place in their party.","queued":"The leader has your name.","done":"You have joined the party.","refused":"No such leader, or the party is full."},"party_leave":{"label":"Leave your party","hint":"Step out of your party and ride alone.","queued":"The clerk has your request.","done":"You ride alone.","refused":"You are not in a party."},"quest_accept":{"label":"Accept a quest","hint":"Take a note down from the board. One at a time.","queued":"The clerk has your name on the note.","done":"The note is yours.","refused":"You hold a note already, or it is above your rank."}},"rows":{"waiting_one":"1 request waiting.","waiting_n":"{n} requests waiting.","recent":"Your recent requests","nothing_recent":"Nothing yet. Send a request above.","ago_just_now":"just now","ago_minutes":"{n} min ago","ago_hours":"{n} h ago"},"errors":{"network":"The town could not be reached. Try again soon.","timeout":"The town took too long. Try again.","denied":"The clerk would not take that.","unknown":"Something went wrong. Nothing was sent."}},"hub_ladder_text":{"title":"The Guild ladder","subtitle":"Letters are earned. Points come from kills, depth and the dead you outlast.","points":"{n} guild points","ranked_as":"{name} is ranked {letter}-rank","need_more":"{n} more points to {letter}-rank (at {at})","top":"The top of the ladder. There is no higher letter.","band_one":"The open queue puts you with {letter}-rank delvers. Private parties skip the band.","band_range":"The open queue puts you with {lo} to {hi}-rank delvers. Private parties skip the band.","not_listed":"Your pinned hero is not on the ladder right now (fallen, or not raised yet).","pin_prompt":"Pin your hero in the Heroes tab to see your own letter and what it takes to climb.","peers":"Also ranked {letter}","peers_more":"and {n} more.","empty":"The ladder is bare. No one has earned a letter yet.","aria_track":"{n} points to {letter}-rank"},"hub_roll_text":{"title":"The Guild roll","empty":"The roll is empty. Nobody has earned a place yet.","count":"{n} ranked","count_split":"{n} ranked ({living} living, {fallen} fallen)","note":"Standing is earned by kills and depth in the scar.","rank_level":"{rank}, level {level}","fallen_tag":"fallen","sub":"{kills} kills · floor {deepest}"},"hub_bags_text":{"title":"Bags left below","unpublished":"Corpse bags: not published yet.","empty":"No one has left a bag in the dark. The floors are clear.","count_one":"1 bag","count_n":"{n} bags","unknown_name":"Someone","bag_of":"{name}’s bag","floor":"Floor {n}","floor_unknown":"Floor ?","gold":"{n} gold","potion_one":"1 potion","potion_n":"{n} potions","oil":"{n} oil","nothing":"nothing of note","open":"Open to anyone","open_gone":"Open to anyone · gone in {t}","owner_only":"Owner only","owner_open":"Owner only · open in {t}","note":"A bag is the owner’s first. Later it is anyone’s. Later still it is gone."},"hub_bands_text":{"title":"Bands in the scar","empty":"No bands are delving right now. When a party goes down into the scar it appears here, every member, with their health and whether they still stand.","count_one":"1 band","count_n":"{n} bands","delver_one":"1 delver","delver_n":"{n} delvers","note":"{bands} in the scar now, {delvers} in all. The hub shows every active band; the stream no longer has to.","standing":"Standing","down":"Down","private_tag":"Private party","open_tag":"Open queue"},"hub_party_text":{"title":"Your Party","pack_title":"Your Pack","subtitle":"Who rides with you, and what you carry.","no_hero":"You have not enlisted. Enlist in chat or on the Hub.","no_party":"You ride alone. Muster a party in chat to share the road.","party_size":"{n} of {max} places filled","party_full":"The party is full.","leader_tag":"Leader","member_tag":"Member","pack_empty":"Your pack is empty. The Store sells what the road needs.","pack_count":"{n} items carried","equipped_tag":"Worn","carried_tag":"Carried","snapshot_wait":"Waiting on the town\u2019s latest count.","snapshot_stale":"This list is a little old. The town counts again soon.","snapshot_fail":"The town could not be counted just now. Try again soon.","section_gear":"Gear","section_flasks":"Flasks","section_dyes":"Dyes","section_party":"Party","hint_actions":"Wear, dye and sell actions go through the clerk. The game confirms in chat."}};

// chapter tabs: id, label, icon (from ICON_SET), builder.
const LORE_CHAPTERS = [
  { id: "town",    label: "Town life",     icon: "town",  blurb: "What the crier says, and the market", build: loreTownLife },
  { id: "growth",  label: "The town's growth", icon: "town",  blurb: "Every stage the town can reach", build: loreGrowth   },
  { id: "e3po",    label: "Commander E3PO", icon: "shield", blurb: "The Commander, in his own words", build: loreE3po    },
  { id: "lords",   label: "The dark lords", icon: "raid",  blurb: "Who waits at the bottom", build: loreLords   },
  { id: "tales",   label: "Tales of the valley", icon: "lore", blurb: "Stories told about the valley", build: loreTales  },
];
let loreTab = "town";

function loreLines(arr) {
  // Render a list of lore strings as plain paragraphs. Every string goes through
  // el()/textContent - the hostile-name canary in ?mock=lore must render as text.
  const box = el("div", "lore-lines");
  for (const s of (Array.isArray(arr) ? arr : [])) {
    if (typeof s !== "string" || !s) continue;
    box.append(el("p", "lore-line", s));
  }
  return box;
}

function loreSubhead(text, iconId) {
  const h = el("h3", "lore-sub");
  if (iconId) h.append(icon(iconId, "lore-ic"));
  h.append(el("span", "lore-sub-t", text));
  return h;
}

function loreTownLife(box, src) {
  const tl = (src && src.town_life) || {};
  const sets = [
    { key: "crier",  label: "The crier's calls" },
    { key: "market", label: "At the market" },
    { key: "growth", label: "As the town grows" },
  ];
  for (const g of sets) {
    const lines = Array.isArray(tl[g.key]) ? tl[g.key] : [];
    if (!lines.length) continue;
    box.append(loreSubhead(g.label, "town"));
    box.append(loreLines(lines));
  }
}

function loreGrowth(box, src) {
  const tiers = (src && src.growth_tiers && Array.isArray(src.growth_tiers.tiers))
    ? src.growth_tiers.tiers : [];
  if (!tiers.length) { box.append(el("p", "lore-line", "The town has not yet named its stages.")); return; }
  const ol = el("ol", "lore-growth");
  for (const t of tiers) {
    if (!t || typeof t !== "object") continue;
    const li = el("li", "lore-tier");
    const head = el("div", "lore-tier-head");
    head.append(icon("town", "lore-ic"));
    head.append(el("span", "lore-tier-name", t.name || "a stage"));
    li.append(head);
    if (t.crier) li.append(el("p", "lore-line crier", t.crier));
    if (t.see)   li.append(el("p", "lore-line see", t.see));
    ol.append(li);
  }
  box.append(ol);
}

function loreE3po(box, src) {
  const e = (src && src.e3po) || {};
  const sets = [
    { key: "intro",       label: "When the Commander first speaks" },
    { key: "says",        label: "Things the Commander says" },
    { key: "town_talk",   label: "The Commander on the town" },
    { key: "raid",        label: "When a raid comes" },
    { key: "disaster",    label: "When disaster strikes" },
    { key: "festival",    label: "When a festival begins" },
    { key: "night_watch", label: "During the night watch" },
    { key: "recruit",     label: "When a new recruit arrives" },
    { key: "delve_dispatch", label: "When a delve party sets out" },
    { key: "trader_arrives", label: "When a trader comes to town" },
    { key: "drill",       label: "When the town drills" },
    { key: "dispute",     label: "When a dispute breaks out" },
    { key: "hurt",          label: "When the Commander is hurt" },
    { key: "lord_cleared",  label: "When a lord is cleared" },
    { key: "lord_sighted",  label: "When a lord is sighted" },
    { key: "rank_up",       label: "When someone ranks up" },
    { key: "return",        label: "When the Commander returns" },
    { key: "tier_up",       label: "When the town grows" },
    { key: "viewer_cosmetic", label: "When a viewer changes their look" },
    { key: "viewer_down",   label: "When a viewer falls" },
    { key: "viewer_returns", label: "When a viewer returns" },
    { key: "withdraw",      label: "When the Commander withdraws" },
  ];
  for (const g of sets) {
    const lines = Array.isArray(e[g.key]) ? e[g.key] : [];
    if (!lines.length) continue;
    box.append(loreSubhead(g.label, "shield"));
    box.append(loreLines(lines));
  }
  // Dict-based categories: each key maps to an array of lines
  const rollLabels = { crit: "On a critical hit", high: "On a high roll", low: "On a low roll", fumble: "On a fumble" };
  const dictSets = [
    { key: "viewer_roll", label: "When a viewer rolls the die", subLabels: rollLabels },
    { key: "tier_up_alt", label: "More when the town grows" },
    { key: "tier_up_alt2", label: "Even more when the town grows" },
  ];
  for (const d of dictSets) {
    const obj = e[d.key];
    if (!obj || typeof obj !== "object") continue;
    const keys = Object.keys(obj);
    if (!keys.length) continue;
    box.append(loreSubhead(d.label, "shield"));
    for (const k of keys) {
      const arr = Array.isArray(obj[k]) ? obj[k] : [];
      if (!arr.length) continue;
      const subLabel = (d.subLabels && d.subLabels[k]) || k;
      box.append(loreSubhead(subLabel, "scroll"));
      box.append(loreLines(arr));
    }
  }
}

function loreLords(box, src) {
  const li = (src && src.lord_intros) || {};
  const ui = (src && src.unique_intros) || {};
  const groups = [
    { label: "The deep lords", obj: li },
    { label: "The named ones", obj: ui },
  ];
  for (const g of groups) {
    const keys = Object.keys(g.obj || {});
    if (!keys.length) continue;
    box.append(loreSubhead(g.label, "raid"));
    const list = el("div", "lore-lords");
    for (const k of keys) {
      const text = g.obj[k];
      if (typeof text !== "string" || !text) continue;
      const row = el("div", "lore-lord");
      const nm  = el("div", "lore-lord-name");
      nm.append(icon("raid", "lore-ic"));
      // key is a page-owned lookup key, but render as text anyway (never markup).
      nm.append(el("span", "lore-lord-key", String(k).replace(/_/g, " ")));
      row.append(nm);
      row.append(el("p", "lore-line", text));
      list.append(row);
    }
    box.append(list);
  }
}

function loreTaleBlock(name, stages, iconId) {
  const card = el("article", "lore-tale");
  const head = el("h4", "lore-tale-head");
  head.append(icon(iconId || "lore", "lore-ic"));
  head.append(el("span", "lore-tale-name", name));
  card.append(head);
  for (const stg of stages) {
    if (!stg || !stg.text) continue;
    const row = el("p", "lore-line " + stg.cls);
    row.append(el("span", "lore-stage", stg.label + " "));
    row.append(document.createTextNode(stg.text));
    card.append(row);
  }
  return card;
}

function loreTales(box, src) {
  const dis = (src && src.disasters) || {};
  const evs = (src && src.events) || {};
  // Disasters: begin/during/pass/cost.
  const dKeys = Object.keys(dis);
  if (dKeys.length) {
    box.append(loreSubhead("Disasters", "raid"));
    const grid = el("div", "lore-tales");
    for (const k of dKeys) {
      const d = dis[k] || {};
      const during = Array.isArray(d.during) ? d.during.join(" ") : (d.during || "");
      const stages = [
         { label: "Begins:",  text: d.begin,  cls: "stg-begin" },
         { label: "During:",  text: during,   cls: "stg-during" },
         { label: "Passes:",  text: d.pass,   cls: "stg-pass" },
         { label: "Cost:",    text: d.cost,   cls: "stg-cost" },
      ];
      const card = loreTaleBlock(String(k).replace(/_/g, " "), stages, "raid");
      if (Array.isArray(d.begin_alt) && d.begin_alt.length) { card.append(loreSubhead("Other beginnings", "scroll")); card.append(loreLines(d.begin_alt)); }
      if (Array.isArray(d.pass_alt) && d.pass_alt.length) { card.append(loreSubhead("Other endings", "scroll")); card.append(loreLines(d.pass_alt)); }
      grid.append(card);
    }
    box.append(grid);
  }
  // Bandit camps / monster camps: appears/while/cleared.
  for (const [key, label, ic] of [["bandit_camps", "Bandit camps", "raid"], ["monster_camps", "Monster camps", "fight"]]) {
    const list = Array.isArray(evs[key]) ? evs[key] : [];
    if (!list.length) continue;
    box.append(loreSubhead(label, ic));
    const grid = el("div", "lore-tales");
    for (const c of list) {
      if (!c || typeof c !== "object") continue;
      const title = (c.name ? c.name : "a camp") + (c.leader ? " - " + c.leader : "") + (c.of ? " (" + c.of + ")" : "");
      const stages = [
        { label: "Appears:", text: c.appears, cls: "stg-begin" },
        { label: "While:",   text: c["while"], cls: "stg-during" },
        { label: "Cleared:", text: c.cleared, cls: "stg-pass" },
      ];
      grid.append(loreTaleBlock(title, stages, ic));
    }
    box.append(grid);
  }
  // Wandering boss: a single block.
  const wb = evs.wandering_boss;
  if (wb && typeof wb === "object") {
    box.append(loreSubhead("The wandering boss", "death"));
    const stages = [
      { label: "Appears:", text: wb.appears, cls: "stg-begin" },
      { label: "While:",   text: wb["while"], cls: "stg-during" },
      { label: "Cleared:", text: wb.cleared, cls: "stg-pass" },
      { label: "Note:",    text: wb.note,    cls: "stg-cost" },
    ];
    const wbCard = loreTaleBlock(wb.name || "the wanderer", stages, "death");
    if (Array.isArray(wb.appears_alt) && wb.appears_alt.length) { wbCard.append(loreSubhead("Other sightings", "scroll")); wbCard.append(loreLines(wb.appears_alt)); }
    if (Array.isArray(wb.while_alt) && wb.while_alt.length) { wbCard.append(loreSubhead("While it roams", "scroll")); wbCard.append(loreLines(wb.while_alt)); }
    if (Array.isArray(wb.cleared_alt) && wb.cleared_alt.length) { wbCard.append(loreSubhead("How it falls", "scroll")); wbCard.append(loreLines(wb.cleared_alt)); }
    box.append(wbCard);
  }
}

function renderLore() {
  // H128: LORE_TEXT from hub_lore_text. All DOM through el() -- no innerHTML.
  const tt = $("loreTitle"); if (tt) tt.textContent = LORE_TEXT.title || "Lore of the valley";
  const ey = $("loreEyebrow"); if (ey) ey.textContent = LORE_TEXT.eyebrow || "What the town itself says";
  const nt = $("loreNote"); if (nt) nt.textContent = LORE_TEXT.note || "Bundled from the town's own words - no live fetch, refreshed when the hub is republished.";
  const stamp = $("loreStamp");
  if (stamp) {
    if (LORE_SRC_DATE) {
      stamp.textContent = (LORE_TEXT.stamp || "Words as of {time}").replace("{time}", LORE_SRC_DATE);
    } else {
      stamp.textContent = LORE_TEXT.stamp_unknown || "Date unknown";
    }
  }
  const chipBox = $("loreChips");
  if (chipBox) chipBox.setAttribute("aria-label", LORE_TEXT.chapters_label || "Pick a lore chapter");
  if (chipBox && !chipBox.firstChild) {
    for (const c of LORE_CHAPTERS) {
      const btn = el("button", "chip lorecard", "");
      btn.append(icon(c.icon, "lc-ic"), el("span", "lc-t", c.label), el("span", "lc-b", c.blurb || ""));   // page-owned constants
      btn.setAttribute("type", "button");
      btn.setAttribute("role", "tab");
      btn.dataset.tab = c.id;
      if (LORE_TEXT.aria_chapter) btn.setAttribute("aria-label", LORE_TEXT.aria_chapter.replace("{name}", c.label));
      btn.addEventListener("click", () => { loreTab = c.id; renderLore(); });
      chipBox.append(btn);
    }
  }
  // mark selected chip
  if (chipBox) for (const b of chipBox.children) {
    const on = b.dataset && b.dataset.tab === loreTab;
    b.classList.toggle("on", !!on);
    b.setAttribute("aria-selected", on ? "true" : "false");
  }
  // Chapter body
  const body = $("loreBody");
  if (!body) return;
  body.textContent = "";    // wipe; every child below is built with el().
  const src = (MOCK === "lore") ? LORE_FROZEN_MOCK : LORE_FROZEN;
  const ch  = LORE_CHAPTERS.find(c => c.id === loreTab) || LORE_CHAPTERS[0];
  try { ch.build(body, src); }
  catch (e) { body.append(el("p", "lore-line", LORE_TEXT.err_load || "The lore could not be read.")); }
}


// ---------------------------------------------------------------- bestiary (H19)
// What Bellmire has learned about what is down there. Words come ONLY from the frozen
// lore bundle (lord_intros, unique_intros, events.monster_camps) read as-is; this page
// invents no monster text. A sigil is a page-owned roundel: the name is hashed through
// the same FNV + mixer as the crests (crestRecipe) and the hash only picks INDICES into
// the constant whitelists below, so a lord's mark is drawn from a different charge set
// than any hero's crest and a hostile name can never become markup, URL or style.
// A beast is MET only when the browser's own remembered Chronicle names it; until then
// it is a RUMOUR - sigil and name present, everything else veiled. Optional numbers
// (faced, killed, deepest, standing) are read from p.bestiary[<page-owned key>] only
// when the publisher sends them; today it does not, and the page never estimates them.
const SIGIL_TINCT = ["#2a1c10", "#5a2a22", "#1d8f8a", "#c6922f", "#3a352e"];   // ink, oxblood, teal, gold, ash
const SIGIL_RING = "M50 4A46 46 0 1 1 49.99 4Z";
const SIGIL_DIV = [
  null,
  "M50 0H100V100H50Z",                    // per pale
  "M0 50H100V100H0Z",                     // per fess
  "M0 0L100 100H0Z",                      // per bend
  "M50 0L100 50L50 100L0 50Z",            // lozenge field
  "M0 74L50 36L100 74V100H0Z",            // chevron
];
const SIGIL_CHARGE = [
  "M30 28L45 28L38 78Z M55 28L70 28L62 78Z",                                       // fangs
  "M20 68C20 42 34 32 46 24C40 40 40 54 44 68Z M80 68C80 42 66 32 54 24C60 40 60 54 56 68Z",   // horns
  "M12 50C30 24 70 24 88 50C70 76 30 76 12 50Z M38 50a12 12 0 1 0 24 0a12 12 0 1 0 -24 0Z",   // eye
  "M28 22L40 22L52 80L42 80Z M46 18L58 18L70 76L60 76Z M62 22L74 22L84 70L76 70Z",             // claw
  "M50 16C58 36 74 46 70 66C68 80 58 86 50 86C42 86 32 80 30 66C28 52 40 46 42 36C46 44 48 34 50 16Z",   // flame
  "M12 64C26 38 44 30 50 22C56 30 74 38 88 64C76 58 66 60 58 68C54 60 46 60 42 68C34 60 24 58 12 64Z",  // wings
  "M28 28H72V42H42V50H72V74H28V60H58V56H28Z",                                      // coil
  "M24 76L28 36L40 54L50 28L60 54L72 36L76 76Z",                                    // broken crown
  "M24 30L32 22L78 68L70 76Z M76 30L68 22L22 68L30 76Z",                            // crossed bones
];
function sigil(name, size) {
  const r = crestRecipe("sigil|" + String(name == null ? "" : name));
  const dv = r.div % SIGIL_DIV.length, ch = r.ch % SIGIL_CHARGE.length;
  const ta = r.ta % SIGIL_TINCT.length;
  const tb = (ta + 1 + (r.tb % (SIGIL_TINCT.length - 1))) % SIGIL_TINCT.length;
  let tc = (tb + 1 + (r.tc % (SIGIL_TINCT.length - 1))) % SIGIL_TINCT.length;
  if (tc === ta) tc = (tc + 1) % SIGIL_TINCT.length;
  if (tc === tb) tc = (tc + 1) % SIGIL_TINCT.length;
  if (!document.getElementById("sig-clip")) {
    const defs = document.createElementNS(SVGNS, "svg");
    defs.setAttribute("class", "coa-defs"); defs.setAttribute("width", "0"); defs.setAttribute("height", "0");
    defs.setAttribute("aria-hidden", "true"); defs.setAttribute("focusable", "false");
    const clip = document.createElementNS(SVGNS, "clipPath"); clip.setAttribute("id", "sig-clip");
    const cp = document.createElementNS(SVGNS, "path"); cp.setAttribute("d", SIGIL_RING);
    clip.append(cp); defs.append(clip); document.body.append(defs);
  }
  const svg = document.createElementNS(SVGNS, "svg");
  svg.setAttribute("class", "sigil sigil-" + (size === "sm" ? "sm" : "md"));
  svg.setAttribute("viewBox", "0 0 100 100");
  svg.setAttribute("aria-hidden", "true"); svg.setAttribute("focusable", "false");
  const g = document.createElementNS(SVGNS, "g"); g.setAttribute("clip-path", "url(#sig-clip)");
  g.append(crestPath("M0 0H100V100H0Z", SIGIL_TINCT[ta]));
  if (SIGIL_DIV[dv]) g.append(crestPath(SIGIL_DIV[dv], SIGIL_TINCT[tb]));
  const c = crestPath(SIGIL_CHARGE[ch], SIGIL_TINCT[tc], SIGIL_TINCT[0]);
  c.setAttribute("fill-rule", "evenodd");
  g.append(c);
  svg.append(g, crestPath(SIGIL_RING, "none", SIGIL_TINCT[3]));
  return svg;
}

// BEAST_DEX:BEGIN (generated by web/tools/make_bestiary.py - do not edit by hand)
// 67 chamber-holders; thumbnails 112x156 webp, 274896 bytes
const BEAST_DEX = [
  ["almoner", "Dolehand"],
  ["badger", "Forestall"],
  ["beadle", "Ordrik"],
  ["bellman", "Tolburn"],
  ["blower", "Deadair"],
  ["boiler", "Scaldmere"],
  ["changer", "Evenhand"],
  ["collier", "Halfblow"],
  ["comfitmaker", "Brindle"],
  ["cook", "Blisterhand"],
  ["crimp", "Oneshort"],
  ["dauber", "Wetwall"],
  ["dredger", "Finepass"],
  ["drillmaster", "Karvok"],
  ["drover", "Yokebane"],
  ["dyer", "Venomshade"],
  ["fanner", "Blastmere"],
  ["fenman", "Bogwarden"],
  ["ferryman", "Slackwater"],
  ["fuller", "Wrynn"],
  ["gaoler", "Shacklemaw"],
  ["greener", "Corrodan"],
  ["harrowman", "Overturn"],
  ["hooper", "Hoopfast"],
  ["hurdleman", "Bramblejaw"],
  ["iceman", "Hoarback"],
  ["jointer", "Halvrek"],
  ["leech", "Gulworth"],
  ["loader", "Millstone"],
  ["mealman", "Whitedamp"],
  ["moulder", "Ashform"],
  ["nightman", "Nightwork"],
  ["overlooker", "Velrick"],
  ["panner", "Onceround"],
  ["paviser", "Shieldmaw"],
  ["pitman", "Underfoot"],
  ["pledgeman", "Heldfast"],
  ["porter", "Drudgewall"],
  ["pressman", "Crushwright"],
  ["quartermaster", "Wardgrim"],
  ["rammer", "Breachar"],
  ["ratcatcher", "Skivven"],
  ["reeve", "Lockwarden"],
  ["relief", "Watchturn"],
  ["roper", "Drawtight"],
  ["scraper", "Scourstone"],
  ["scrapwright", "Ironhyde"],
  ["sealer", "Leadbite"],
  ["sexton", "Gravrik"],
  ["sluicekeeper", "Rothenwell"],
  ["snarer", "Griplash"],
  ["snuffer", "Duskhollow"],
  ["sower", "Thorncast"],
  ["stackman", "Huskpile"],
  ["stiltman", "Downfast"],
  ["stoker", "Cindrak"],
  ["stopper", "Chokewell"],
  ["straker", "Everyhand"],
  ["strickler", "Murkspit"],
  ["tallyman", "Velmok"],
  ["tanner", "Flenscar"],
  ["tapster", "Dregsallow"],
  ["thatcher", "Lastcourse"],
  ["timberman", "Deadfall"],
  ["tither", "Tenthpart"],
  ["weigher", "Trueweight"],
  ["winder", "Haulback"],
];
// BEAST_DEX:END

// ---- System 41 section 1: the chamber-holders, with PER-VIEWER DISCOVERY. SECURITY: the key and the portrait path come ONLY from
// BEAST_DEX above (page constants, generated); a snapshot value never builds a path - it can only choose which listed key is drawn,
// and every string a snapshot sends (mechanic, drops) is text through el(). Tiers, as Mr. E specified:
//   0 undiscovered: silhouette + "???"   1 faced: name   2 survived: mechanic   3 killed: drops   4 five kills: the full entry
// The viewer's record is read from THEIR pinned hero: hero.beasts = {<key>: {faced, survived, killed}} (publisher contract, read
// defensively; today the publisher sends none). The browser's own remembered Chronicle can lift a beast to tier 1 (named) and no
// further - a headline is not a fight. Global p.bestiary[<key>] numbers/text are shown only at tier 2+.
const BEAST_FULL_KILLS = 5;
function viewerBeastRec(p, key) {
  const mine = getMyHero().toLowerCase();
  if (!mine || !p) return null;
  for (const h of arr(p.heroes)) {
    if (!h || String(h.name || "").toLowerCase() !== mine) continue;
    const bs = h.beasts && typeof h.beasts === "object" ? h.beasts : null;
    if (!bs || !Object.prototype.hasOwnProperty.call(bs, key) || !bs[key] || typeof bs[key] !== "object") return null;
    return bs[key];
  }
  return null;
}
function beastTierFor(b, p, rows) {
  if (b.kind !== "deep") return 4;
  const rec = viewerBeastRec(p, b.mb);
  const f = rec ? beastNum(rec.faced) : null, sv = rec ? beastNum(rec.survived) : null, k = rec ? beastNum(rec.killed) : null;
  let t = 0;
  if (f) t = 1;
  if (sv) t = 2;
  if (k) t = 3;
  if (k >= BEAST_FULL_KILLS) t = 4;
  if (t === 0 && beastMentions(rows || chronMem, b.terms).n) t = 1;
  return t;
}
const BEAST_TIER_FLAG = ["Undiscovered", "Faced", "Survived", "Killed", "Full entry"];
function beastPortrait(b, tier) {
  const img = document.createElement("img");
  img.className = "beast-pic" + (tier ? "" : " beast-sil");
  img.src = "icons/beasts/" + b.mb + ".webp";       // b.mb is a BEAST_DEX constant, never a snapshot value
  img.alt = tier ? b.name : "";
  img.width = 112; img.height = 156; img.loading = "lazy"; img.decoding = "async";
  return img;
}
function deepBeastCard(b, p, rows, stats) {
  const tier = beastTierFor(b, p, rows);
  const card = el("article", "beast deep tier-" + tier + (tier ? " met" : " rumour"));
  card.tabIndex = 0;
  card.append(beastPortrait(b, tier));
  const hb = el("div", "beast-hb");
  hb.append(el("h3", "beast-name", tier ? b.name : "???"));
  hb.append(el("span", "beast-kind", "Chamber-holder"));
  card.append(hb);
  card.append(el("span", "beast-flag" + (tier ? " met" : ""), BEAST_TIER_FLAG[tier]));
  const rec = viewerBeastRec(p, b.mb);
  if (tier === 0) { card.append(el("p", "beast-veil", "A shape in the dark. Face it and the guild learns its name.")); return card; }
  if (tier === 1) { card.append(el("p", "beast-veil", "Named, not understood. Survive an encounter to learn how it fights.")); }
  if (tier >= 2) {
    const m = stats && typeof stats.mechanic === "string" ? stats.mechanic : "";
    card.append(el("p", m ? "beast-intro" : "beast-veil", m || "How it fights has not been written down yet."));
  }
  if (tier >= 3) {
    const d = stats && Array.isArray(stats.drops) ? stats.drops.filter((x) => typeof x === "string").slice(0, 12) : [];
    card.append(el("p", "beast-camp", d.length ? "Drops: " + d.join(", ") : "What it drops has not been written down yet."));
  } else if (tier >= 1) {
    card.append(el("p", "beast-veil", "Its spoils stay hidden until you kill it."));
  }
  const facts = el("dl", "beast-facts");
  const add = (k, v) => { facts.append(el("dt", "", k), el("dd", "", v)); };
  if (rec) {
    const f = beastNum(rec.faced), k = beastNum(rec.killed);
    if (f != null) add("You faced it", num(f) + (f === 1 ? " time" : " times"));
    if (k != null) add("You killed it", num(k) + (k === 1 ? " time" : " times") + (tier < 4 ? " (" + num(Math.max(0, BEAST_FULL_KILLS - k)) + " more for the full entry)" : ""));
  }
  if (tier >= 2 && stats) {
    const k = beastNum(stats.killed), d = beastNum(stats.deepest);
    if (k != null) add("Heroes it has killed", num(k));
    if (d != null) add("Deepest push against it", num(d));
    if (typeof stats.standing === "boolean") add("Today", stats.standing ? "It stands" : "It is down");
  }
  if (facts.firstChild) card.append(facts);
  return card;
}

const BEAST_RUMOURS = [
  "Whispers only. The guild has not stood before it.",
  "Heard of, never met - and the town would keep it so.",
  "A name from the old tales. Nobody here has seen it.",
  "The sigil is all the guild has drawn of it so far.",
  "Spoken of low, behind the hand. Not yet faced.",
];
const BEAST_KINDS = { deep: "A chamber-holder", lord: "A deep lord", named: "A named one", kin: "A kin of the deep" };
let beastFilter = "all";
const BEAST_CHIPS = [["all", "All"], ["deep", "Chamber-holders"], ["lord", "Deep lords"], ["named", "Named ones"], ["kin", "Kin of the deep"]];
const MOCK_BEAST_CHRON = [
  { t: "boss", s: "The Hollow King came up the stair and the guild met it at the door.", at: new Date(Date.now() - 50 * 60000).toISOString() },
  { t: "boss", s: "Heroes fell to the Hollow King before the watch drove it back.", at: new Date(Date.now() - 7 * 3600000).toISOString() },
  { t: "fight", s: "A bog frog the size of a cart was put down at the quarry.", at: new Date(Date.now() - 3 * 3600000).toISOString() },
  { t: "boss", s: "<img src=x onerror=alert(1)> was heard laughing in the dark.", at: new Date(Date.now() - 2 * 3600000).toISOString() },
];
function beastTerms(name) {
  const n = String(name).toLowerCase().replace(/_/g, " ").trim();
  const t = [n];
  if (/[^s]es$/.test(n)) t.push(n.replace(/es$/, ""));
  if (/s$/.test(n)) t.push(n.replace(/s$/, ""));
  return t.filter((x) => x.length >= 4);
}
// how many remembered Chronicle lines name any of the terms, and when the newest did
function beastMentions(rows, terms) {
  let n = 0, newest = 0;
  for (const r of rows) {
    const s = String(r && r.s != null ? r.s : "").toLowerCase();
    if (!s) continue;
    for (const t of terms) if (s.indexOf(t) >= 0) { n++; const ts = histTs(r); if (ts > newest) newest = ts; break; }
  }
  return { n, newest };
}
function beastNum(v) { return Number.isFinite(+v) && +v >= 0 ? Math.min(+v, 1e9) : null; }
function beastTitle(key) {
  return String(key).replace(/_/g, " ").replace(/\b[a-z]/g, (m) => m.toUpperCase());
}
function beastCard(b, rows, stats) {
  const m = beastMentions(rows, b.terms);
  const card = el("article", "beast " + (m.n ? "met" : "rumour"));
  card.tabIndex = 0;
  const head = el("div", "beast-head");
  head.append(sigil(b.name, "md"));
  const hb = el("div", "beast-hb");
  hb.append(el("h3", "beast-name", b.name));
  hb.append(el("span", "beast-kind", BEAST_KINDS[b.kind] || ""));
  head.append(hb);
  card.append(head);
  if (!m.n) {
    card.append(el("span", "beast-flag", BT_TEXT.rumour || "Rumour"));
    let h = 0; for (let i = 0; i < b.name.length; i++) h = (h * 31 + b.name.charCodeAt(i)) >>> 0;
    card.append(el("p", "beast-veil", BEAST_RUMOURS[h % BEAST_RUMOURS.length]));
    return card;
  }
  card.append(el("span", "beast-flag met", BT_TEXT.met || "Met"));
  if (b.intro) card.append(el("p", "beast-intro", "\u201c" + b.intro + "\u201d"));
  for (const camp of arr(b.camps)) {
    const cb = el("p", "beast-camp");
    cb.append(el("strong", "", camp.name + ". "), document.createTextNode(camp.while));
    card.append(cb);
  }
  const facts = el("dl", "beast-facts");
  const add = (k, v) => { facts.append(el("dt", "", k), el("dd", "", v)); };
  add("Named in the Chronicle", num(m.n) + (m.n === 1 ? " remembered line" : " remembered lines"));
  const a = m.newest ? ago(new Date(m.newest).toISOString()) : null;
  if (a) add("Last named", a.text);
  if (stats) {
    const f = beastNum(stats.faced), k = beastNum(stats.killed), d = beastNum(stats.deepest);
    if (f != null) add("Times faced", num(f));
    if (k != null) add("Heroes it has killed", num(k));
    if (d != null) add("Deepest push against it", num(d));
    if (typeof stats.standing === "boolean") add("Today", stats.standing ? "It stands" : "It is down");
  }
  card.append(facts);
  return card;
}
// H24: the whole book as a list (page-owned lore constants), so the Bestiary and the finder agree
function beastBook() {
  const src = (MOCK === "lore" || MOCK === "bestiary") ? LORE_FROZEN_MOCK : LORE_FROZEN;
  const beasts = [];
  const li = (src && src.lord_intros) || {}, ui = (src && src.unique_intros) || {};
  for (const k of Object.keys(li)) if (typeof li[k] === "string") beasts.push({ kind: "lord", key: k, name: beastTitle(k), terms: beastTerms(k), intro: li[k] });
  for (const k of Object.keys(ui)) if (typeof ui[k] === "string") beasts.push({ kind: "named", key: k, name: beastTitle(k), terms: beastTerms(k), intro: ui[k] });
  const fam = new Map();
  for (const c of arr(src && src.events && src.events.monster_camps)) {
    if (!c || typeof c.of !== "string" || typeof c.name !== "string") continue;
    let f = fam.get(c.of);
    if (!f) { f = { kind: "kin", key: "kin:" + c.of, name: beastTitle(c.of), terms: beastTerms(c.of), camps: [] }; fam.set(c.of, f); }
    f.camps.push({ name: c.name, while: typeof c.while === "string" ? c.while : "" });
    for (const t of beastTerms(c.name)) f.terms.push(t);
  }
  for (const f of fam.values()) beasts.push(f);
  for (const d of BEAST_DEX) beasts.push({ kind: "deep", key: "mb:" + d[0], mb: d[0], name: d[1], terms: beastTerms(d[1]), intro: "" });
  return beasts;
}
function renderBestiary(p) {
  const box = $("bestiaryBody");
  if (!box) return;
  const chipBox = $("bestiaryChips");
  if (chipBox && !chipBox.firstChild) {
    for (const [id, label] of BEAST_CHIPS) {
      const btn = el("button", "chip", label);
      btn.setAttribute("type", "button"); btn.dataset.f = id;
      btn.addEventListener("click", () => { beastFilter = id; renderBestiary(lastBeastPayload); });
      chipBox.append(btn);
    }
  }
  lastBeastPayload = p;
  if (chipBox) for (const b of chipBox.children) {
    const on = b.dataset.f === beastFilter;
    b.classList.toggle("on", on); b.setAttribute("aria-pressed", on ? "true" : "false");
  }
  box.textContent = "";
  let rows = chronMem.slice();
  const snap = p && p.bestiary && typeof p.bestiary === "object" ? p.bestiary : null;
  const statOf = (key) => (snap && Object.prototype.hasOwnProperty.call(snap, key) && snap[key] && typeof snap[key] === "object") ? snap[key] : null;
  const beasts = beastBook();
  const shown = beasts.filter((b) => beastFilter === "all" || b.kind === beastFilter);
  const metN = shown.filter((b) => b.kind === "deep" ? beastTierFor(b, p, rows) > 0 : beastMentions(rows, b.terms).n > 0).length;   // same test each card uses for Met/Rumour (a lord is only met if the Chronicle names it)
  const note = el("p", "beast-count", (typeof BT_TEXT.count === "string" ? BT_TEXT.count : "{met} met, {unmet} not yet met").replace("{met}", num(metN)).replace("{unmet}", num(shown.length - metN)));
  box.append(note);
  const grid = el("div", "beast-grid");
  // met first, then rumours; stable inside each group
  const ordered = shown.map((b, i) => ({ b, i, met: beastTierFor(b, p, rows) ? 0 : 1 })).sort((x, y) => x.met - y.met || x.i - y.i);
  for (const o of ordered) {
    try { const bc = o.b.kind === "deep" ? deepBeastCard(o.b, p, rows, statOf(o.b.mb)) : beastCard(o.b, rows, statOf(o.b.key)); bc.dataset.bi = String(beasts.indexOf(o.b)); grid.append(bc); } catch (e) { /* one bad entry never blanks the book */ }
  }
  box.append(grid);
}
let lastBeastPayload = null;

// ---------------------------------------------------------------- H29 the Shops tab
// Every shop and the blacksmith: level, what that level may sell, and - when the publisher
// sends it - the shelf itself. NOTHING is hard-coded: names, levels, prices, cargo and orders
// all come from the snapshot, every string through el()/textContent. Contract (payload v5, read
// defensively so the tab lights up by itself the day the publisher sends it; v<5 shows the shops
// and levels it already has and says plainly that the shelf is not published yet):
//   p.shops[]  = {name, level, sells_to, stock?: [{name, cost, qty?, tier?, rarity?}]}   (D64 + v5)
//   p.caravan  = {present, leaves_in?, cargo: [{name, cost, qty?, rarity?}]}               (v5; p.trader accepted)
//   p.orders[] = {who, item, shop, status?, walker?}                                       (v5)
// A snapshot value only ever chooses WHICH known glyph / rarity frame; it is never a URL, src,
// href, class name or style. Rarity is matched to a page-owned whitelist before it picks a class.
// C-55: the game's ladder is common < uncommon < rare < very rare < legendary < artifact (economy.gd RARITY).
// "very rare" has a space, so the CLASS is a page-owned slug from this map - never the snapshot string.
// "epic" was retired by the game build; it is kept only as a legacy alias so an old snapshot still frames.
// C-61: this reads the STORED rarity key and nothing else - the hub never bands anything by cost.
const SHOP_RARITY = new Map([["common", "common"], ["uncommon", "uncommon"], ["rare", "rare"],
  ["very rare", "very-rare"], ["very-rare", "very-rare"], ["very_rare", "very-rare"], ["epic", "very-rare"],
  ["legendary", "legendary"], ["artifact", "artifact"]]);
function rarityClass(r) { const k = String(r == null ? "" : r).toLowerCase().trim(); return SHOP_RARITY.has(k) ? "rar-" + SHOP_RARITY.get(k) : ""; }
function shopIconFor(name) { return /smith|forge|anvil/i.test(String(name || "")) ? "anvil" : "stall"; }
// ---- H32 pass 4: item pictures. SECURITY: a snapshot item NAME never becomes a URL. itemIconFile() looks the
// control-stripped, lower-cased name up in ITEM_ICONS (a Map GENERATED from web/icons/items/_manifest.json by
// web/tools/make_item_icons.py - never hand-typed); a hit yields a page-constant "slot/key" and the path is built
// from THAT, a miss falls through to the SVG glyph ("loot", a whitelisted ICON_SET id). No onerror handler, no
// snapshot value in src/href/style; alt is set as text. See docs/HUB_SECURITY.md (H32 pass 4).
// ITEM_ICONS:BEGIN (generated by web/tools/make_item_icons.py - do not edit by hand)
// source commit cf28ab6c; 659 names; thumbnails 160px webp, 2966922 bytes
const ITEM_ICONS = new Map([
  ["almoner's mace", "weapons/w_arcane_almoners_mace"],
  ["amulet of the measure", "amulet/measure_amulet"],
  ["apothecary banner (green)", "banner/banner_apothecary"],
  ["apothecary's cap", "hat/apothecary_cap"],
  ["apothecary's gloves", "gloves/physic_gloves"],
  ["apprentice's threadbare robe", "armour/a_kit_mage"],
  ["architect's banner", "banner/banner_architect"],
  ["architect's hat", "hat/architect_hat"],
  ["architect's ring", "ring/architect_ring"],
  ["armourer's gauntlets", "gloves/armourer_gloves"],
  ["armourer's visor", "hat/armourer_visor"],
  ["armourers' banner", "banner/banner_armourer"],
  ["ash-bolt greatbow", "weapons/w_ranged_ashbolt_great"],
  ["ash-drake's rod", "weapons/w_arcane_ashdrake_rod"],
  ["ash-maul greataxe", "weapons/w_axe_ashmaul"],
  ["ash-wood circlet", "hat/crown_of_ash"],
  ["ashen staff", "weapons/w_arcane_ashen_staff"],
  ["ashfoot's boots", "boots/ashfoot_boots"],
  ["backstair cloak", "cloak/backstair_cloak"],
  ["baker's mitts", "gloves/baker_mitts"],
  ["banded quarterstaff", "weapons/w_open_banded_staff"],
  ["barracks banner", "banner/banner_barracks"],
  ["barracks boots", "boots/barracks_boots"],
  ["barracks cap", "hat/barracks_cap"],
  ["barracks key", "amulet/barracks_key"],
  ["barracks watch-cloak", "cloak/barracks_cloak"],
  ["beadle's hat", "hat/beadle_hat"],
  ["beadle's ring", "ring/beadle_ring"],
  ["bearded greataxe", "weapons/w_axe_bearded_greataxe"],
  ["beekeeper's veil", "hat/beekeepers_veil"],
  ["beeswax gloves", "gloves/beeswax_gloves"],
  ["bell-founder's mace", "weapons/w_arcane_bellfounder_mace"],
  ["bell-ringer's gloves", "gloves/bellringer_gloves"],
  ["bell-ringer's hat", "hat/bell_ringer_hat"],
  ["bell-ringer's mitts", "gloves/bellringer_mitts"],
  ["bell-yard greataxe", "weapons/w_axe_bellyard_greataxe"],
  ["bellfounder's coif", "hat/bellfounder_coif"],
  ["bellfounder's ring", "ring/bellfounder_ring"],
  ["bellfounders' banner (bronze)", "banner/banner_bellfounder"],
  ["bellglass staff", "weapons/w_arcane_bellglass_staff"],
  ["bellmire felt", "hat/bellmire_felt"],
  ["bellringer's coif", "hat/bell_coif"],
  ["bellringer's wraps", "gloves/bellrope_wraps"],
  ["bellsteel knife", "weapons/w_blade_bellsteel_knife"],
  ["bellwright's falchion", "weapons/w_blade_bellwright"],
  ["bellwright's mail", "armour/a_bellwright_mail"],
  ["black mourning robes", "armour/a_kit_necromancer"],
  ["blightward charm", "amulet/blight_charm"],
  ["boatwright's charm", "amulet/boatwright_amulet"],
  ["bodger's gloves", "gloves/bodger_gloves"],
  ["bodger's hat", "hat/bodger_hat"],
  ["bodgers' banner", "banner/banner_bodger"],
  ["bolter's boots", "boots/bolter_boots"],
  ["boots of the west road", "boots/road_boots"],
  ["borrowed rapier", "weapons/w_kit_duelist"],
  ["bowyer's cap", "hat/bowyer_cap"],
  ["bowyer's shoulder-cloak", "cloak/bowyer_cloak"],
  ["bowyer's wraps", "gloves/bowyer_wraps"],
  ["bramble-woven cloak", "armour/a_kit_druid"],
  ["brewster's banner", "banner/banner_brewster"],
  ["brewster's charm", "amulet/brewster_amulet"],
  ["brewster's coif", "hat/brewster_coif"],
  ["brickfield banner", "banner/banner_brickmaker"],
  ["brickmaker's boots", "boots/brickmaker_boots"],
  ["brickmaker's cap", "hat/brickmaker_cap"],
  ["bridgeward's helm", "hat/bridgeward_helm"],
  ["bridgeward's ring", "ring/bridgeward_ring"],
  ["brood-iron ring", "ring/chitin_ring"],
  ["bucket-line banner", "banner/banner_bucketline"],
  ["bucket-line cap", "hat/bucketline_cap"],
  ["bucket-line cloak", "cloak/bucketline_cloak"],
  ["bucket-line gloves", "gloves/bucketline_gloves"],
  ["butcher's cap", "hat/butcher_cap"],
  ["butcher's oilcloth", "cloak/butcher_cloak"],
  ["caravan cloak", "cloak/caravan_cloak"],
  ["caravan road banner", "banner/banner_caravan_road"],
  ["carder's gloves", "gloves/carder_gloves"],
  ["carp banner (river-green)", "banner/banner_carp"],
  ["carter's boots", "boots/carter_boots"],
  ["cartwright's cap", "hat/cartwright_cap"],
  ["cartwright's flat cap", "hat/cartwright_flat_cap"],
  ["cartwright's ring", "ring/cartwright_ring"],
  ["chainsmith's coif", "hat/chainsmith_coif"],
  ["chainsmith's mitts", "gloves/chainsmith_gloves"],
  ["chainsmiths' banner", "banner/banner_chainsmith"],
  ["chalker's cap", "hat/chalk_cap"],
  ["chalkline banner (white)", "banner/banner_chalk"],
  ["chalkline gloves", "gloves/chalkline_gloves"],
  ["chandler's amulet", "amulet/chandler_amulet"],
  ["chandler's wick-knife", "weapons/w_blade_chandler_wick_knife"],
  ["chapel bell banner", "banner/banner_chapel_bell"],
  ["chapel candle amulet", "amulet/chapel_amulet"],
  ["chapel clogs", "boots/chapel_clogs"],
  ["chapman's charm", "amulet/chapman_amulet"],
  ["charcoal-burner's greataxe", "weapons/w_axe_charcoal_greataxe"],
  ["chronicle banner (ink)", "banner/banner_chronicle"],
  ["chronicler's cap", "hat/chronicle_cap"],
  ["chronicler's cloak", "cloak/chronicle_cloak"],
  ["clapperless bell amulet", "amulet/clapperless_amulet"],
  ["clapperless bell banner", "banner/banner_clapper"],
  ["clapperless charm", "amulet/bell_amulet"],
  ["clapperless ring", "ring/clapper_ring"],
  ["clogger's cap", "hat/clogger_cap"],
  ["clogger's clogs", "boots/clogger_boots"],
  ["cloggers' banner", "banner/banner_clogger"],
  ["cold-forge banner (char)", "banner/banner_coldforge"],
  ["cold-forge mask", "hat/coldforge_mask"],
  ["cold-forge mitts", "gloves/coldforge_mitts"],
  ["cold-white brand", "weapons/w_blade_coldbrand"],
  ["cold-white wraps", "weapons/w_open_coldfist_wraps"],
  ["coldflame wand", "weapons/w_arcane_coldflame_wand"],
  ["collier's band", "ring/collier_ring"],
  ["collier's banner", "banner/banner_collier"],
  ["collier's hood", "hat/collier_hood"],
  ["commander's banner", "banner/banner_commander"],
  ["commander's cloak", "cloak/commander_cloak"],
  ["commander's crested helm", "hat/commander_helm"],
  ["commander's field mantle", "cloak/commander_mantle"],
  ["constable's cloak", "cloak/constable_cloak"],
  ["cooper's banner", "banner/banner_cooper"],
  ["cooper's cap", "hat/cooper_cap"],
  ["cooper's ring", "ring/cooper_ring"],
  ["cordwainer's boots", "boots/cordwainer_boots"],
  ["cordwainer's cap", "hat/cordwainer_cap"],
  ["cordwainers' banner", "banner/banner_cordwainer"],
  ["craft banner (yellow)", "banner/banner_yellow"],
  ["cranesman's cloak", "cloak/crane_cloak"],
  ["cranesman's helm", "hat/crane_helm"],
  ["cranesmen's banner (rope grey)", "banner/banner_crane"],
  ["crater banner", "banner/banner_crater"],
  ["crater-glass coronet", "hat/crater_coronet"],
  ["crater-glass ring", "ring/crater_ring"],
  ["craterglass boots", "boots/craterglass_boots"],
  ["creeler's boots", "boots/creeler_boots"],
  ["crier's cloak", "cloak/crier_cloak"],
  ["crier's plume", "hat/crier_plume"],
  ["crier's tall hat", "hat/crier_hat"],
  ["crown of carp scales", "hat/carp_crown"],
  ["currier's gloves", "gloves/currier_gloves"],
  ["currier's hood", "hat/currier_hood"],
  ["cutler's ring", "ring/cutler_ring"],
  ["cutler's visor", "hat/cutler_visor"],
  ["cutlers' banner", "banner/banner_cutler"],
  ["dark wool cloak and tunic", "armour/a_kit_rogue"],
  ["dauber's boots", "boots/dauber_boots"],
  ["deep-lamp amulet", "amulet/deeplamp_amulet"],
  ["deepwarden's cloak", "cloak/deep_cloak"],
  ["delver's boots", "boots/delvers_boots"],
  ["delver's lamp cap", "hat/delvers_lamp_cap"],
  ["door-kept banner", "banner/banner_door_kept"],
  ["doorkeeper's amulet", "amulet/doorkeep_amulet"],
  ["doorkeeper's band", "ring/doorkeeper_ring"],
  ["doorkeeper's helm", "hat/doorkeeper_helm"],
  ["dragonsilk robe", "armour/a_dragonsilk_robe"],
  ["dragontooth arbalest", "weapons/w_ranged_dragontooth_arbalest"],
  ["dragontooth axe", "weapons/w_axe_dragontooth_axe"],
  ["dragontooth hauberk", "armour/a_dragontooth_hauberk"],
  ["dragontooth mace", "weapons/w_arcane_dragontooth_mace"],
  ["dragontooth quarterstaff", "weapons/w_open_dragontooth_staff_open"],
  ["dragontooth staff", "weapons/w_arcane_dragontooth_staff"],
  ["drover's boots", "boots/drover_boots"],
  ["drover's flat cap", "hat/drover_cap"],
  ["drover's spurs", "boots/drover_spurs"],
  ["e3po's signet", "ring/e3po_signet"],
  ["e3po's standard (guard blue)", "banner/banner_e3po"],
  ["eeler's cap", "hat/eeler_cap"],
  ["eeler's waders", "boots/eeler_boots"],
  ["emberbolt crossbow", "weapons/w_ranged_emberbolt"],
  ["emberhaft", "weapons/w_axe_emberhaft"],
  ["emberleather coat", "armour/a_emberleather"],
  ["emberline sword", "weapons/w_blade_emberline"],
  ["emberstaff quarterstaff", "weapons/w_open_emberstaff"],
  ["emberwand", "weapons/w_arcane_emberwand"],
  ["falconer's hood", "hat/falconer_hood"],
  ["falconer's vervel", "amulet/falconer_amulet"],
  ["falconers' banner", "banner/banner_falconer"],
  ["farrier's mitts", "gloves/farrier_mitts"],
  ["farrier's nail", "amulet/farrier_amulet"],
  ["farrier's visor", "hat/farrier_visor"],
  ["farriers' banner (anvil black)", "banner/banner_farrier"],
  ["feast-night banner", "banner/banner_feast_night"],
  ["feast-night cloak", "cloak/feast_cloak"],
  ["feathered cap", "hat/feather_cap"],
  ["fen-strider's boots", "boots/fen_boots"],
  ["fencing shirt and waistcoat", "armour/a_kit_duelist"],
  ["fenwalker's hood", "hat/fen_hood"],
  ["ferry banner", "banner/banner_ferry"],
  ["ferrybell amulet", "amulet/ferrybell_amulet"],
  ["ferrybell circlet", "hat/ferrybell_circlet"],
  ["ferryman's heavy crossbow", "weapons/w_ranged_ferryman_bow"],
  ["ferryman's hood", "hat/ferry_hood"],
  ["ferryman's plate", "armour/a_ferryman_plate"],
  ["ferryman's ring", "ring/ferryman_ring"],
  ["ferryman's rune-blade", "weapons/w_blade_ferryman_rune"],
  ["ferryman's wand", "weapons/w_arcane_ferryman_wand"],
  ["ferrystep boots", "boots/ferrystep_boots"],
  ["ferrywarden's axe", "weapons/w_axe_ferrywarden"],
  ["ferrywatch knuckles", "weapons/w_open_ferry_knuckles"],
  ["ferrywife's locket", "amulet/ferry_locket"],
  ["festival garland", "hat/festival_garland"],
  ["first light boots", "boots/firstlight_boots"],
  ["first light circlet", "hat/firstlight_circlet"],
  ["first wall banner", "banner/banner_wall_first"],
  ["fisher's oilskin hood", "hat/fisher_hood"],
  ["fishwife's knife", "weapons/w_blade_fishwife_knife"],
  ["flask-count banner", "banner/banner_flask_count"],
  ["flask-count pendant", "amulet/flask_amulet"],
  ["flask-counter's amulet", "amulet/flaskcount_amulet"],
  ["flask-counter's cap", "hat/flaskcounter_cap"],
  ["flask-counter's coif", "hat/flask_coif"],
  ["fletcher's gloves", "gloves/archer_gloves"],
  ["fletcher's hood", "hat/fletcher_hood"],
  ["fletcher's tabs", "gloves/fletcher_tabs"],
  ["fletcher's thumb-ring", "ring/fletcher_ring"],
  ["fletchers' banner (goose grey)", "banner/banner_fletcher"],
  ["fog-run banner (fog)", "banner/banner_fogrun"],
  ["fog-run cloak", "cloak/fogrun_cloak"],
  ["fog-run hood", "hat/fogrun_hood"],
  ["ford banner (river)", "banner/banner_ford"],
  ["ford circlet", "hat/ford_circlet"],
  ["ford crossing banner", "banner/banner_ford_crossing"],
  ["ford cutlass", "weapons/w_blade_ford_cutlass"],
  ["ford leathers", "armour/a_ford_leathers"],
  ["ford-stalker's crossbow", "weapons/w_ranged_ford_stalker"],
  ["ford-wader's boots", "boots/ford_boots"],
  ["ford-wader's hat", "hat/ford_wader_hat"],
  ["ford-wader's tarred boots", "boots/fordwader_boots"],
  ["fordwarden boots", "boots/fordwarden_boots"],
  ["forgemaster's grips", "gloves/forge_grips"],
  ["fuller's coif", "hat/fuller_coif"],
  ["fuller's grips", "gloves/fuller_grips"],
  ["fuller's token", "amulet/fuller_amulet"],
  ["fullers' banner (cloth white)", "banner/banner_fuller"],
  ["gaoler's coif", "hat/gaoler_coif"],
  ["gaoler's keyring", "amulet/gaoler_amulet"],
  ["garrison banner (steel)", "banner/banner_garrison"],
  ["gatehouse whistle", "amulet/gate_whistle"],
  ["gatekeeper's hatchet", "weapons/w_kit_warden"],
  ["gatewarden's boots", "boots/gate_boots"],
  ["glazier's gloves", "gloves/glazier_gloves"],
  ["glazier's visor", "hat/glazier_visor"],
  ["glaziers' banner (glass blue)", "banner/banner_glazier"],
  ["grain-measure banner", "banner/banner_grain_measured"],
  ["grainmeasure charm", "amulet/grainmeasure_charm"],
  ["grainmeasurer's hat", "hat/grainmeasure_hat"],
  ["grainward amulet", "amulet/grainward_amulet"],
  ["grainward charm", "amulet/grain_amulet"],
  ["grave-wood stick", "weapons/w_kit_necromancer"],
  ["gravewyrm helm", "hat/gravewyrm_helm"],
  ["gravewyrm hide cloak", "cloak/gravewyrm_cloak"],
  ["grinning carp charm", "amulet/carp_charm"],
  ["grubmother banner (pale)", "banner/banner_grubmother"],
  ["guard's helm", "hat/guard_helm"],
  ["guild arbalest", "weapons/w_ranged_guild_arbalest"],
  ["guild banner (grey)", "banner/banner_guild"],
  ["guild cloak", "cloak/guild_cloak"],
  ["guild hood", "hat/guild_hood"],
  ["guild post banner", "banner/banner_guild_post"],
  ["guild scribe's seal", "amulet/scribe_amulet"],
  ["guild vestments", "armour/a_guild_vestments"],
  ["guild-marked longsword", "weapons/w_blade_guildmarked"],
  ["guild-stamped dagger", "weapons/w_blade_guild_stamped_dagger"],
  ["gutterlord's axe", "weapons/w_axe_gutterlord"],
  ["harvest crown", "hat/harvest_crown"],
  ["harvest gloves", "gloves/harvest_gloves"],
  ["harvest-cart banner", "banner/banner_harvest_cart"],
  ["harvest-saved banner", "banner/banner_harvest"],
  ["hayward's boots", "boots/hayward_boots"],
  ["hazel gnarlstick", "weapons/w_kit_druid"],
  ["hazel wand", "weapons/w_arcane_hazel_wand"],
  ["hearthstone amulet", "amulet/hearth_amulet"],
  ["hearthwarden's hat", "hat/hearthwarden_hat"],
  ["hearthwarden's ring", "ring/hearth_ring"],
  ["hedge-witch's staff", "weapons/w_arcane_walking_staff"],
  ["hedgeward's cloak", "cloak/hedgeward_cloak"],
  ["hero-home banner", "banner/banner_hero_home"],
  ["heron-folded blade", "weapons/w_blade_heron_fold"],
  ["hewer's axe", "weapons/w_axe_hewers_axe"],
  ["hide scraps", "armour/a_kit_barbarian"],
  ["hollowbone ring", "ring/hollow_ring"],
  ["homecomer's boots", "boots/hero_home_boots"],
  ["homes banner (green)", "banner/banner_green"],
  ["horner's hood", "hat/horner_hood"],
  ["horner's pendant", "amulet/horner_amulet"],
  ["horners' banner", "banner/banner_horner"],
  ["hunter's crossbow", "weapons/w_ranged_hunters_crossbow"],
  ["hunting crossbow", "weapons/w_kit_ranger"],
  ["hurdler's cap", "hat/hurdler_cap"],
  ["hurdler's cloak", "cloak/hurdler_cloak"],
  ["hurdlers' banner", "banner/banner_hurdler"],
  ["ink-stained wand", "weapons/w_kit_mage"],
  ["ironmonger's blade", "weapons/w_blade_ironmonger"],
  ["joiner's cap", "hat/joiner_cap"],
  ["joiner's gloves", "gloves/joiner_gloves"],
  ["joiners' banner", "banner/banner_joiner"],
  ["keep banner (blue)", "banner/banner_blue"],
  ["keep the door banner", "banner/banner_keepdoor"],
  ["kennelman's boots", "boots/kennel_boots"],
  ["kindling amulet", "amulet/kindling_amulet"],
  ["kindling banner (first-beam gold)", "banner/banner_kindling"],
  ["kindling crown", "hat/kindling_crown"],
  ["lamp-chased mace", "weapons/w_arcane_lamp_chased_mace"],
  ["lamp-etched dagger", "weapons/w_blade_lamp_etched_dagger"],
  ["lamp-etched greataxe", "weapons/w_axe_lamp_etched_greataxe"],
  ["lampfast ring", "ring/lampfast_ring"],
  ["lamplight banner (amber)", "banner/banner_lamplight"],
  ["lamplighter's amulet", "amulet/lamplight_amulet"],
  ["lamplighter's cloak", "cloak/lamp_cloak"],
  ["lamplighter's staff", "weapons/w_arcane_lamplighter_staff"],
  ["lamplit runeblade", "weapons/w_blade_lamplit"],
  ["lampwright's cap", "hat/lampwright_cap"],
  ["lampwright's ring", "ring/lampwright_ring"],
  ["lanternman's amulet", "amulet/lanternman_amulet"],
  ["lanternman's cap", "hat/lanternman_cap"],
  ["last coin ring", "ring/lastcoin_ring"],
  ["ledger banner", "banner/banner_ledger_black"],
  ["ledger-keeper's cowl", "hat/ledger_cowl"],
  ["ledger-keeper's gloves", "gloves/ledger_gloves"],
  ["ledger-keeper's ring", "ring/ledger_ring"],
  ["lighterman's mantle", "cloak/lighterman_cloak"],
  ["limeburner's mantle", "cloak/limeburner_cloak"],
  ["limeburner's mask", "hat/limeburner_mask"],
  ["limeburners' banner", "banner/banner_limeburner"],
  ["limner's ring", "ring/limner_ring"],
  ["lockkeeper's cap", "hat/lockkeep_cap"],
  ["lockkeeper's gloves", "gloves/lockkeep_gloves"],
  ["lockkeeper's oilcloth", "cloak/lockkeep_cloak"],
  ["lockkeeper's ring", "ring/lockkeep_ring"],
  ["lockkeeper's waders", "boots/lockkeep_waders"],
  ["lockkeepers' banner (weir green)", "banner/banner_lockkeep"],
  ["long count banner (iron)", "banner/banner_longcount"],
  ["long count boots", "boots/longcount_boots"],
  ["long count hood", "hat/longcount_hood"],
  ["lookout's light arbalest", "weapons/w_ranged_lookout_arbalest"],
  ["lord-felled banner", "banner/banner_lord_felled"],
  ["lorimer's cap", "hat/lorimer_cap"],
  ["lorimer's ring", "ring/lorimer_ring"],
  ["lorimers' banner", "banner/banner_lorimer"],
  ["lye-boiler's gloves", "gloves/soaper_gloves"],
  ["lye-boiler's wrap", "hat/soaper_wrap"],
  ["lye-yard banner", "banner/banner_soaper"],
  ["maltster's banner", "banner/banner_maltster"],
  ["maltster's cap", "hat/maltster_cap"],
  ["maltster's ring", "ring/maltster_ring"],
  ["market banner (red)", "banner/banner_red"],
  ["market day banner (saffron)", "banner/banner_marketday"],
  ["market seal", "ring/market_ring"],
  ["mason's band", "ring/mason_ring"],
  ["mason's dust cap", "hat/mason_dustcap"],
  ["mason's mitts", "gloves/mason_mitts"],
  ["memorial banner (grey-violet)", "banner/banner_memorial"],
  ["memorial veil", "hat/memorial_veil"],
  ["mender's coif", "hat/mender_coif"],
  ["mender's wraps", "gloves/mender_wraps"],
  ["menders' banner (pale green)", "banner/banner_mender"],
  ["militia hauberk", "armour/a_militia_hauberk"],
  ["militia sabre", "weapons/w_blade_militia_sabre"],
  ["mill banner (wheat)", "banner/banner_mill"],
  ["miller's cap", "hat/miller_cap"],
  ["miller's clogs", "boots/miller_clogs"],
  ["miller's felt", "hat/miller_felt"],
  ["millhand's mitts", "gloves/mill_mitts"],
  ["millrace boots", "boots/millrace_boots"],
  ["millstone axe", "weapons/w_axe_millstone_axe"],
  ["millwright's amulet", "amulet/millwright_amulet"],
  ["millwright's cap", "hat/millwright_cap"],
  ["miner's grips", "gloves/miner_grips"],
  ["mire hood", "hat/mire_hood"],
  ["mire-walker's cloak", "cloak/mire_cloak"],
  ["mortarman's gloves", "gloves/mortar_gloves"],
  ["mossy hunting leathers", "armour/a_kit_ranger"],
  ["motley jerkin", "armour/a_kit_bard"],
  ["mourncoil banner", "banner/banner_mourncoil"],
  ["mourncoil scale", "amulet/mourncoil_amulet"],
  ["mourner's black veil", "hat/mourners_black_veil"],
  ["mourner's grey", "cloak/mourner_cloak"],
  ["mourner's veil", "hat/mourner_veil"],
  ["mudplank boots", "boots/mudplank_boots"],
  ["nailer's hood", "hat/nailer_hood"],
  ["nailer's ring", "ring/nailer_ring"],
  ["nailers' banner", "banner/banner_nailer"],
  ["netmender's ring", "ring/netmender_ring"],
  ["nightwing banner", "banner/banner_nightwing"],
  ["nightwing boots", "boots/nightwing_boots"],
  ["nightwing hood", "hat/nightwing_hood"],
  ["ninth bell amulet", "amulet/ninthbell_amulet"],
  ["ninth bell banner (bronze)", "banner/banner_ninthbell"],
  ["ninth bell coif", "hat/ninthbell_coif"],
  ["oar-maker's boots", "boots/oarmaker_boots"],
  ["oath-sworn longsword", "weapons/w_kit_paladin"],
  ["oathkeeper's amulet", "amulet/oath_amulet"],
  ["oathkeeper's ring", "ring/oath_ring"],
  ["orchard banner", "banner/banner_orchard"],
  ["orchard ring", "ring/orchard_ring"],
  ["orchard straw hat", "hat/orchard_straw"],
  ["orchardman's cloak", "cloak/orchard_cloak"],
  ["osier-cutter's cloak", "cloak/osier_cloak"],
  ["osier-cutter's hat", "hat/osier_hat"],
  ["ossuary banner", "banner/banner_ossuary"],
  ["ossuary circlet", "hat/ossuary_circlet"],
  ["ossuary mantle", "cloak/ossuary_cloak"],
  ["ostler's amulet", "amulet/ostler_amulet"],
  ["pact-scratched wand", "weapons/w_kit_warlock"],
  ["padded gambeson", "armour/a_padded_gambeson"],
  ["pale duchess's gloves", "gloves/duchess_gloves"],
  ["pale veil", "hat/pale_veil"],
  ["parish iron mace", "weapons/w_kit_cleric"],
  ["parish vestments", "armour/a_kit_cleric"],
  ["patched gambeson", "armour/a_kit_knight"],
  ["patchwork cloak", "armour/a_kit_warlock"],
  ["paver's boots", "boots/pavers_boots"],
  ["paver's cap", "hat/paver_cap"],
  ["pavers' banner (stone)", "banner/banner_paver"],
  ["pawn-shop shortknife", "weapons/w_kit_rogue"],
  ["peat-cutter's cloak", "cloak/turbary_cloak"],
  ["peat-cutter's hood", "hat/turbary_hood"],
  ["pewterer's cap", "hat/pewterer_cap"],
  ["pewterer's ring", "ring/pewterer_ring"],
  ["pewterers' banner", "banner/banner_pewterer"],
  ["pickman's gloves", "gloves/pick_gloves"],
  ["pieman's banner", "banner/banner_pieman"],
  ["pieman's hood", "hat/pieman_hood"],
  ["pilgrim's ash staff", "weapons/w_kit_sage"],
  ["pilgrim's cloak", "cloak/pilgrim_cloak"],
  ["pilgrim's hood", "hat/pilgrim_hood"],
  ["pilgrim's quarterstaff", "weapons/w_open_walking_quarterstaff"],
  ["pilgrim's ring", "ring/pilgrim_ring"],
  ["pilgrim's wide hat", "hat/pilgrims_wide"],
  ["pilgrims' banner (road brown)", "banner/banner_pilgrim"],
  ["pinder's hat", "hat/pinder_hat"],
  ["pinder's ring", "ring/pinder_ring"],
  ["pitwalker's boots", "boots/pitwalk_boots"],
  ["pitwalker's hood", "hat/pitwalk_hood"],
  ["plain quarterstaff", "weapons/w_kit_monk"],
  ["plasterer's gloves", "gloves/plaster_gloves"],
  ["plate of the wall", "armour/a_plate_of_the_wall"],
  ["plumed helm", "hat/plumed_helm"],
  ["potter's headwrap", "hat/potter_wrap"],
  ["potter's kiln boots", "boots/kiln_boots"],
  ["potter's thumbmark", "amulet/potter_amulet"],
  ["potters' banner (kiln red)", "banner/banner_potter"],
  ["quarreller's cap", "hat/quarreller_cap"],
  ["quarreller's tabs", "gloves/quarreller_gloves"],
  ["quarrellers' banner", "banner/banner_quarreller"],
  ["quarry banner (slate)", "banner/banner_quarry"],
  ["quarryman's cap", "hat/quarry_cap"],
  ["quarryman's gloves", "gloves/quarry_gloves"],
  ["quarryman's helm", "hat/quarry_helm"],
  ["quarryman's ring", "ring/quarryman_ring"],
  ["quarrymen's banner (dust)", "banner/banner_quarryman"],
  ["raftsman's cloak", "cloak/raftsman_cloak"],
  ["raid-held banner", "banner/banner_raid_held"],
  ["raidbreaker's gauntlets", "gloves/raidbreaker_gloves"],
  ["raidbreaker's helm", "hat/raiders_bane_helm"],
  ["raider's trophy cloak", "cloak/raid_cloak"],
  ["rattling coif", "hat/host_coif"],
  ["rattling gauntlets", "gloves/rattling_gauntlets"],
  ["rattling host amulet", "amulet/host_amulet"],
  ["red harl's cloak", "cloak/harl_cloak"],
  ["reed-cloth robe", "armour/a_reed_robe"],
  ["reed-singer's wand", "weapons/w_arcane_reed_wand"],
  ["reedcutter", "weapons/w_ranged_reedcutter"],
  ["reedcutter's boots", "boots/reedcutter_boots"],
  ["reedcutter's hat", "hat/reedcutter_hat"],
  ["reedcutters' banner", "banner/banner_reedcutter"],
  ["reeve's banner", "banner/banner_reeve"],
  ["reeve's hat", "hat/reeve_hat"],
  ["reeve's signet", "ring/reeve_ring"],
  ["retter's gloves", "gloves/retter_gloves"],
  ["ring of the night watch", "ring/nightwatch_ring"],
  ["ring of the scar-guard", "ring/scar_guard_ring"],
  ["ring of the thaw", "ring/thaw_ring"],
  ["rivet mitts", "gloves/rivet_mitts"],
  ["road-weathered wraps", "weapons/w_open_hand_wraps"],
  ["roll-keeper's ring", "ring/rollkeeper_ring"],
  ["rope-burn cap", "hat/ropeburn_cap"],
  ["rope-burn gloves", "gloves/ropeburn_gloves"],
  ["ropecutter's knife", "weapons/w_blade_ropecutter_knife"],
  ["ropewalk gloves", "gloves/ropewalk_gloves"],
  ["ropeworks banner (hemp)", "banner/banner_ropeworks"],
  ["rotwarden's mask", "hat/rot_mask"],
  ["rough wood-axe", "weapons/w_kit_barbarian"],
  ["rune-banded mace", "weapons/w_arcane_rune_banded_mace"],
  ["rune-cut hewer", "weapons/w_axe_runed_hewer"],
  ["rune-hemmed vestment", "armour/a_runed_vestment"],
  ["rune-stitched wraps", "weapons/w_open_runed_wraps"],
  ["rune-wrapped staff", "weapons/w_arcane_runewrapped_staff"],
  ["runed arbalest", "weapons/w_ranged_runed_arbalest"],
  ["saddler's gloves", "gloves/saddler_gloves"],
  ["saddler's hood", "hat/saddler_hood"],
  ["saddlers' banner", "banner/banner_saddler"],
  ["sallow-gate dagger", "weapons/w_blade_sallow_gate_dagger"],
  ["saltboiler's cap", "hat/saltboiler_cap"],
  ["saltboiler's cloak", "cloak/saltboiler_cloak"],
  ["saltline amulet", "amulet/saltline_amulet"],
  ["saltline banner (pale blue)", "banner/banner_saltline"],
  ["saltline hood", "hat/saltline_hood"],
  ["saltworks banner", "banner/banner_saltline_works"],
  ["sawyer's token", "amulet/sawyer_amulet"],
  ["scar banner (violet)", "banner/banner_scar"],
  ["scar-grown quarterstaff", "weapons/w_open_scarstaff_open"],
  ["scar-marked hood", "hat/scarmarked_hood"],
  ["scar-mouth banner", "banner/banner_scar_mouth"],
  ["scarbow", "weapons/w_ranged_scarbow"],
  ["scarcleaver", "weapons/w_axe_scarcleaver"],
  ["scarfang", "weapons/w_blade_scarfang"],
  ["scarforged banner", "banner/banner_scarforged"],
  ["scarforged ring", "ring/scarforged_ring"],
  ["scarglass circlet", "hat/scarglass_circlet"],
  ["scarglass ring", "ring/scar_ring"],
  ["scarlamp staff", "weapons/w_arcane_scarlamp_staff"],
  ["scarwand", "weapons/w_arcane_scarwand"],
  ["scarward ring", "ring/scarward_ring"],
  ["scarwatch cloak", "cloak/scarwatch_cloak"],
  ["scarwatch hood", "hat/scarwatch_hood"],
  ["scarweave cloak", "cloak/scarweave_cloak"],
  ["scarwoven hauberk", "armour/a_scarwoven_hauberk"],
  ["scout's boots", "boots/scout_boots"],
  ["scribe's plain habit", "armour/a_kit_sage"],
  ["seam-edge", "weapons/w_blade_seamedge"],
  ["seam-parting dagger", "weapons/w_blade_seam_parting_dagger"],
  ["seamsplitter", "weapons/w_axe_seamsplitter"],
  ["seamstring", "weapons/w_ranged_seamstring"],
  ["seamwoven vestment", "armour/a_seamwoven_vestment"],
  ["second flask amulet", "amulet/secondflask_amulet"],
  ["sedge's toll-ring", "ring/sedge_ring"],
  ["sexton's banner (grave black)", "banner/banner_sexton"],
  ["sexton's black", "cloak/sexton_cloak"],
  ["sexton's hobnails", "boots/gravepath_boots"],
  ["sexton's low hat", "hat/sexton_hat"],
  ["sexton's ring", "ring/sexton_ring"],
  ["shambles banner", "banner/banner_butcher"],
  ["shepherd's banner", "banner/banner_shepherd"],
  ["shepherd's charm", "amulet/shepherd_charm"],
  ["shepherd's hood", "hat/shepherd_hood"],
  ["shepherd's staff", "weapons/w_arcane_shepherd_staff"],
  ["shingler's cloak", "cloak/shingler_cloak"],
  ["skepward's charm", "amulet/skep_amulet"],
  ["skepward's gloves", "gloves/hive_gloves"],
  ["skepward's soft boots", "boots/hive_boots"],
  ["skepward's veil", "hat/skep_veil"],
  ["skepwards' banner (wax gold)", "banner/banner_skep"],
  ["sluicekeeper's amulet", "amulet/sluice_amulet"],
  ["smith's gauntlets", "gloves/smith_gloves"],
  ["smith's mark banner", "banner/banner_smiths_mark"],
  ["soft boots", "boots/quiet_boots"],
  ["spare wall cloak", "cloak/sparewall_cloak"],
  ["spinner's gloves", "gloves/spinner_gloves"],
  ["splint-wrap gloves", "gloves/splintwrap_gloves"],
  ["spurrier's cap", "hat/spurrier_cap"],
  ["spurrier's ring", "ring/spurrier_ring"],
  ["spurriers' banner", "banner/banner_spurrier"],
  ["squire's tabard and padding", "armour/a_kit_paladin"],
  ["staff of the open seam", "weapons/w_arcane_seam_staff"],
  ["stage dagger", "weapons/w_kit_bard"],
  ["stair-walker's boots", "boots/stairwalker_boots"],
  ["stairhold banner (grey-blue)", "banner/banner_stair"],
  ["stairhold boots", "boots/stairhold_boots"],
  ["stairholder's helm", "hat/stairhold_helm"],
  ["stitchwound sabre", "weapons/w_blade_stitchwound"],
  ["stonewick backsword", "weapons/w_blade_stonewick"],
  ["straw hat", "hat/straw_hat"],
  ["studded brigandine", "armour/a_studded_brigandine"],
  ["sunderfang", "weapons/w_blade_sunderfang"],
  ["tallow-wrapped rod", "weapons/w_arcane_tallow_rod"],
  ["tallykeeper's ring", "ring/tally_ring"],
  ["tanner's apron-cloak", "cloak/tanner_cloak"],
  ["tanner's cap", "hat/tanner_cap"],
  ["tanner's gloves", "gloves/tanner_gloves"],
  ["tanner's jerkin", "armour/a_tanners_jerkin"],
  ["tanner's ring", "ring/tanner_ring"],
  ["tanners' banner (hide brown)", "banner/banner_tanner"],
  ["tanyard boots", "boots/tanyard_boots"],
  ["tavern banner", "banner/banner_taverner"],
  ["tavern banner (ale)", "banner/banner_tavern"],
  ["taverner's cap", "hat/taverner_cap"],
  ["taverner's token", "amulet/taverner_amulet"],
  ["temple banner (white)", "banner/banner_temple"],
  ["thatcher's cap", "hat/thatcher_cap"],
  ["thatcher's cloak", "cloak/thatcher_cloak"],
  ["thatchers' banner (reed gold)", "banner/banner_thatch"],
  ["thaw banner", "banner/banner_thaw"],
  ["thaw circlet", "hat/thaw_circlet"],
  ["thaw hood", "hat/thaw_hood"],
  ["thaw-bell amulet", "amulet/thawbell_amulet"],
  ["the weasel's gloves", "gloves/weasel_gloves"],
  ["thresher's gloves", "gloves/thresher_gloves"],
  ["threshing charm", "amulet/threshing_amulet"],
  ["tiler's hood", "hat/tiler_hood"],
  ["tiler's shoulder-cloak", "cloak/tiler_cloak"],
  ["tilers' banner", "banner/banner_tiler"],
  ["tinker's boots", "boots/tinker_boots"],
  ["tithe banner (wax-white)", "banner/banner_tithe"],
  ["tithe cap", "hat/tithe_cap"],
  ["tithe ring", "ring/tithe_ring"],
  ["tithe-collector's hat", "hat/tithe_collector_hat"],
  ["toll banner", "banner/banner_toll"],
  ["toll cleaver", "weapons/w_axe_toll_cleaver"],
  ["toll ring", "ring/toll_ring"],
  ["toll-gate boots", "boots/tollgate_boots"],
  ["toll-keeper's cap", "hat/toll_cap"],
  ["toll-taker's hood", "hat/toll_hood"],
  ["tollkeep's ring", "ring/tollkeep_ring"],
  ["tooth of the ash drake", "weapons/w_blade_ashdrake"],
  ["towpath banner (bank green)", "banner/banner_towpath"],
  ["towpath boots", "boots/towpath_boots"],
  ["towpath hood", "hat/towpath_hood"],
  ["turbary banner", "banner/banner_turbary"],
  ["twin-staved crossbow", "weapons/w_ranged_twin_stave"],
  ["undyed linen wrap", "armour/a_kit_monk"],
  ["vestry mace", "weapons/w_arcane_vestry_mace"],
  ["votive amulet", "amulet/votive_amulet"],
  ["votive veil", "hat/votive_veil"],
  ["wake-ward banner (slate)", "banner/banner_wakeward"],
  ["wake-ward cloak", "cloak/wakeward_cloak"],
  ["wake-ward veil", "hat/wakeward_veil"],
  ["wall banner (stone)", "banner/banner_wall"],
  ["wall-duty jerkin", "armour/a_kit_warden"],
  ["wall-walker's cap", "hat/wall_walker_cap"],
  ["wall-walker's cloak", "cloak/wall_cloak"],
  ["wallbreaker", "weapons/w_axe_wallbreaker"],
  ["wardplate of the ash gate", "armour/a_warded_plate_a"],
  ["wardstone pendant", "amulet/ward_pendant"],
  ["warhorn mantle", "cloak/warhorn_mantle"],
  ["warren's thrum", "weapons/w_ranged_warrens_thrum"],
  ["warrener's boots", "boots/warrener_boots"],
  ["watch banner (black)", "banner/banner_watch"],
  ["watchfire banner (ember)", "banner/banner_watchfire"],
  ["watchfire helm", "hat/watchfire_helm"],
  ["watchfire hood", "hat/watchfire_hood"],
  ["watchfire ring", "ring/watchfire_ring"],
  ["watchman's dagger", "weapons/w_blade_watchman_dagger"],
  ["watchman's kettle-helm", "hat/watch_helm"],
  ["watchman's mantle", "cloak/watch_mantle"],
  ["weaver's long cloak", "cloak/weaver_cloak"],
  ["weighstone amulet", "amulet/weighstone_amulet"],
  ["weir banner", "banner/banner_weirkeep"],
  ["weir-keeper's charm", "amulet/weirkeep_amulet"],
  ["weir-keeper's hood", "hat/weirkeep_hood"],
  ["wellhead banner", "banner/banner_wellhead"],
  ["wellhead ring", "ring/wellhead_ring"],
  ["wellkeeper's coif", "hat/wellkeep_coif"],
  ["wheelwright's gloves", "gloves/wheelwright_gloves"],
  ["wide-brimmed hat", "hat/wide_hat"],
  ["winterwatch banner", "banner/banner_winterwatch"],
  ["winterwatch cloak", "cloak/winterwatch_cloak"],
  ["winterwatch helm", "hat/winterwatch_helm"],
  ["withy-bed banner", "banner/banner_osier"],
  ["woodsman's hatchet", "weapons/w_axe_woodsman"],
  ["woodward's banner", "banner/banner_woodward"],
  ["woodward's green", "cloak/woodward_cloak"],
  ["woodward's hood", "hat/woodward_hood"],
  ["woodyard greataxe", "weapons/w_axe_woodyard_greataxe"],
  ["worn arming sword", "weapons/w_kit_knight"],
  ["wrong-hand ring", "ring/oathwrong_ring"],
  ["wyrmfang longsword", "weapons/w_blade_wyrmfang"],
  ["wyrmhide coat", "armour/a_wyrmhide_coat"],
  ["wyrmsplitter", "weapons/w_axe_wyrmsplitter"],
  ["wyrmstring", "weapons/w_ranged_wyrmstring"]
]);
// ITEM_ICONS:END
// PET_ICONS:BEGIN (H98 - 36 pets from data/items.json cosmetics; keys = items.json icon keys)
const PET_ICONS = new Map([
  ["a young boar", "pet_boar"], ["a bullock", "pet_bullock"], ["a calf", "pet_calf"],
  ["a carthorse", "pet_carthorse"], ["a colt", "pet_colt"], ["a corgi", "pet_corgi"],
  ["a corgi pup", "pet_corgi_pup"], ["a llama cria", "pet_cria"], ["a fox cub", "pet_cub"],
  ["a dog fox", "pet_dogfox"], ["a drake", "pet_drake"], ["a duck", "pet_duck"],
  ["a duckling", "pet_duckling"], ["a yearling ewe", "pet_ewe"],
  ["a festival llama", "pet_festivalllama"], ["a foal", "pet_foal"], ["a fox", "pet_fox"],
  ["a gander", "pet_gander"], ["a gate hound", "pet_gatehound"],
  ["a guild pup", "pet_guildpup"], ["a heifer", "pet_heifer"], ["a lamb", "pet_lamb"],
  ["a full-grown llama", "pet_llama_full"], ["a mare", "pet_mare"], ["an ox", "pet_ox"],
  ["a pack llama", "pet_packllama"], ["a piglet", "pet_piglet"], ["a pug", "pet_pug"],
  ["a pug pup", "pet_pug_pup"], ["a ram", "pet_ram"],
  ["a scar-sniffing pug", "pet_scarpug"], ["a shoat", "pet_shoat"], ["a sow", "pet_sow"],
  ["a stout pug", "pet_stoutpug"], ["a vixen", "pet_vixen"], ["a wether", "pet_wether"],
  // bare names (no article) for shop-stock matching
  ["young boar", "pet_boar"], ["bullock", "pet_bullock"], ["calf", "pet_calf"],
  ["carthorse", "pet_carthorse"], ["colt", "pet_colt"], ["corgi", "pet_corgi"],
  ["corgi pup", "pet_corgi_pup"], ["llama cria", "pet_cria"], ["fox cub", "pet_cub"],
  ["dog fox", "pet_dogfox"], ["drake", "pet_drake"], ["duck", "pet_duck"],
  ["duckling", "pet_duckling"], ["yearling ewe", "pet_ewe"],
  ["festival llama", "pet_festivalllama"], ["foal", "pet_foal"], ["fox", "pet_fox"],
  ["gander", "pet_gander"], ["gate hound", "pet_gatehound"],
  ["guild pup", "pet_guildpup"], ["heifer", "pet_heifer"], ["lamb", "pet_lamb"],
  ["full-grown llama", "pet_llama_full"], ["mare", "pet_mare"], ["ox", "pet_ox"],
  ["pack llama", "pet_packllama"], ["piglet", "pet_piglet"], ["pug", "pet_pug"],
  ["pug pup", "pet_pug_pup"], ["ram", "pet_ram"],
  ["scar-sniffing pug", "pet_scarpug"], ["shoat", "pet_shoat"], ["sow", "pet_sow"],
  ["stout pug", "pet_stoutpug"], ["vixen", "pet_vixen"], ["wether", "pet_wether"]
]);
// PET_ICONS:END
function petIconFile(name) {
  const k = ctrlStrip(name).replace(/\s+/g, " ").toLowerCase();
  const v = PET_ICONS.get(k);
  return v ? "icons/pets/" + v + ".png" : "";
}
function petPic(name, cls) {
  const box = el("span", "ppic " + (cls || ""));
  const f = petIconFile(name);
  if (f) {
    const img = document.createElement("img");
    img.className = "ppic-img";
    img.src = f;                                  // page-constant path chosen by whitelist, never snapshot text
    img.alt = ctrlStrip(name).slice(0, 60);      // alt is text, not a URL
    img.loading = "lazy"; img.decoding = "async"; img.width = 64; img.height = 64; img.draggable = false;
    box.append(img);
  } else {
    box.classList.add("nopic");
    box.append(icon("paw", "ppic-fb"));
  }
  return box;
}
function itemIconFile(name) {
  const k = ctrlStrip(name).replace(/\s+/g, " ").toLowerCase();
  const v = ITEM_ICONS.get(k);
  if (v) return "icons/items/" + v + ".webp";
  return petIconFile(k);                          // H98: pets in shop stock get their picture too
}
function itemPic(name, cls) {
  const box = el("span", "ipic " + (cls || ""));
  const f = itemIconFile(name);
  if (f) {
    const img = document.createElement("img");
    img.className = "ipic-img";
    img.src = f;                                  // a page-constant path chosen by the whitelist, never snapshot text
    img.alt = ctrlStrip(name).slice(0, 60);      // alt is text, not a URL
    img.loading = "lazy"; img.decoding = "async"; img.width = 80; img.height = 80; img.draggable = false;
    box.append(img);
  } else {
    box.classList.add("nopic");
    box.append(icon("loot", "ipic-fb"));
  }
  return box;
}
let lastShopP = null;
// H32 pass 4: a stock item as a CARD (picture, name, category pill, price) with a hover/focus PREVIEW that
// reveals more without a click - the way Twitch previews a stream. The preview is an overlay INSIDE the card's
// fixed box, so nothing reflows. Every string goes through el()/textContent; the picture is itemPic() (a
// whitelist lookup, never a snapshot URL); rarity picks a page-owned frame class via SHOP_RARITY.
function shopCard(g, passing, shopName) {
  const li = el("li", "gcard" + (passing ? " passing" : ""));
  const rc = rarityClass(g && g.rarity);
  if (rc) li.classList.add(rc);
  const nm = g && g.name != null && String(g.name).trim() ? ctrlStrip(g.name).slice(0, 60) : "(unnamed)";
  const rar = g && g.rarity ? ctrlStrip(g.rarity).slice(0, 16) : "";
  const cost = g && Number.isFinite(+g.cost) ? num(g.cost) : "-";
  li.tabIndex = 0;
  li.append(itemPic(nm));
  li.append(el("span", "gc-name", nm));
  const foot = el("span", "gc-foot");
  if (rar) foot.append(el("span", "gc-pill", rar));
  const price = el("span", "gcost");
  price.append(icon("coin"), document.createTextNode(" " + cost));
  foot.append(price);
  li.append(foot);
  const peek = el("span", "gc-peek");
  peek.append(itemPic(nm, "big"));
  peek.append(el("span", "gc-pname", nm));
  peek.append(el("span", "gc-pline", "Costs " + cost + " gold" + (g && g.qty != null && Number.isFinite(+g.qty) ? "  \u00b7  " + num(g.qty) + " on the shelf" : "")));
  if (rar) peek.append(el("span", "gc-pline", cap(rar) + (rc ? "" : "")));
  if (passing) peek.append(el("span", "gc-pline", "Passing through with the caravan"));
  else if (shopName) peek.append(el("span", "gc-pline", "At " + ctrlStrip(shopName).slice(0, 40)));
  li.append(peek);
  return li;
}
function renderShops(p) {
  const box = $("shopsBody");
  if (!box) return;
  lastShopP = p;
  box.textContent = "";
  const shops = arr(p && p.shops).filter((s) => s && typeof s === "object");
  { const nb = $("nShops"); if (nb) nb.textContent = shops.length ? shops.length : ""; }
  const caravan = p && (p.caravan || p.trader);
  const orders = arr(p && p.orders).filter((o) => o && typeof o === "object");
  if (!shops.length && !caravan) {
    box.append(el("p", "shop-empty", SH_TEXT.empty_all || "Bellmire has not reported its shops yet. They appear here once the town's records carry them."));
    return;
  }
  const grid = el("div", "shop-grid");
  for (const s of shops) {
    const card = el("article", "shop-card");
    const head = el("header", "shop-head");
    head.append(icon(shopIconFor(s.name)));
    head.append(el("h3", "shop-name", s.name != null && String(s.name).trim() ? ctrlStrip(s.name).slice(0, 48) : (SH_TEXT.unnamed || "(unnamed shop)")));
    head.append(el("span", "shop-lvl", Number.isFinite(+s.level) ? (typeof SH_TEXT.level === "string" ? SH_TEXT.level : "Lv {n}").replace("{n}", num(s.level)) : (SH_TEXT.level_unknown || "Lv ?")));
    card.append(head);
    if (s.sells_to != null && String(s.sells_to).trim()) {
      const sellParts = (typeof SH_TEXT.sells_up_to === "string" ? SH_TEXT.sells_up_to : "Sells up to {rarity}").split("{rarity}"); const st = el("p", "shop-sells", sellParts[0] || "");
      const rc = rarityClass(s.sells_to);
      st.append(el("b", rc, ctrlStrip(s.sells_to).slice(0, 20)));
      card.append(st);
    }
    const stock = Array.isArray(s.stock) ? s.stock.filter((g) => g && typeof g === "object") : null;
    if (stock && stock.length) {
      const ul = el("ul", "shop-stock good-grid");
      stock.slice().sort((a, b) => (+a.cost || 0) - (+b.cost || 0)).slice(0, 80).forEach((g) => ul.append(shopCard(g, false, s.name)));
      card.append(ul);
    } else if (stock) {
      card.append(el("p", "shop-empty", SH_TEXT.shelf_bare || "The shelf is bare."));
    } else {
      card.append(el("p", "shop-empty", SH_TEXT.shelf_not_published || "The shelf has not been published yet."));
    }
    grid.append(card);
  }
  box.append(grid);
  // the trader: marked as passing through - the only place a higher tier shows at a low level
  const tr = el("section", "shop-card shop-trader");
  const th = el("header", "shop-head");
  th.append(icon("coin"), el("h3", "shop-name", SH_TRADER.title || "The trader's caravan"));
  const here = !!(caravan && caravan.present);
  th.append(el("span", "shop-lvl", here ? (SH_TRADER.here || "In town") : (SH_TRADER.away || "Away")));
  tr.append(th);
  if (here) {
    tr.append(el("p", "shop-sells", caravan.leaves_in != null && Number.isFinite(+caravan.leaves_in) ? (typeof SH_TRADER.passing_leaves === "string" ? SH_TRADER.passing_leaves : "Passing through, leaves in {n} min. What it carries is worth a look.").replace("{n}", num(caravan.leaves_in)) : (SH_TRADER.passing || "Passing through. What it carries is worth a look.")));
    const cargo = arr(caravan.cargo).filter((g) => g && typeof g === "object");
    if (cargo.length) { const ul = el("ul", "shop-stock good-grid"); cargo.slice(0, 80).forEach((g) => ul.append(shopCard(g, true))); tr.append(ul); }
    else tr.append(el("p", "shop-empty", "The cargo list has not been published yet."));
  } else {
    tr.append(el("p", "shop-empty", SH_TRADER.gone || "No caravan is in town. When one arrives its cargo is listed here."));
  }
  box.append(tr);
  // orders: public, drawn as text; the signed-in viewer's own are marked
  const ord = el("section", "shop-card shop-orders");
  const oh = el("header", "shop-head");
  oh.append(icon("loot"), el("h3", "shop-name", "Orders waiting to be collected"));
  oh.append(el("span", "shop-lvl", num(orders.length)));
  ord.append(oh);
  if (orders.length) {
    const ul = el("ul", "shop-stock");
    for (const o of orders.slice(0, 60)) {
      const li = el("li", "shop-good");
      const mine = !!(twLogin && String(o.who || "").toLowerCase() === twLogin);
      if (mine) li.classList.add("mine");
      li.append(el("span", "gname", ctrlStrip(o.item).slice(0, 60) || "(an order)"));
      li.append(el("span", "gqty", (mine ? "yours - " : "") + (ctrlStrip(o.who).slice(0, 30) || "someone")));
      li.append(el("span", "grar", (ctrlStrip(o.shop).slice(0, 40) || "a shop") + (o.walker ? " - " + ctrlStrip(o.walker).slice(0, 30) + " walking" : o.status ? " - " + ctrlStrip(o.status).slice(0, 20) : "")));
      ul.append(li);
    }
    ord.append(ul);
  } else ord.append(el("p", "shop-empty", "No orders are waiting."));
  box.append(ord);
}

// ---------------------------------------------------------------- H30 the Satchel tab
// A signed-in viewer's OWN things: what the hero carries (weight against capacity, shown as a
// bar), the vault at the Adventurer Hall, the viewer's outstanding orders, and where the hero is
// walking. Sort by slot / weight / value / VALUE-PER-POUND (the sort that teaches the game: the
// party drops the lowest value-per-pound first, D80). Every action is a button that sends the
// CHAT COMMAND over the IRC socket H6 already opened - no backend, no new scope, no CSP change.
//
// Who is the viewer: ONLY the Twitch login from H6's sign-in (twLogin). A hero is the viewer's
// only if its name equals that login exactly. Signed out the tab shows nothing personal and the
// page never guesses (the H11 "my hero" pin is a browser convenience and is deliberately NOT used).
//
// Contract, read defensively so the tab lights up by itself when the publisher sends it (v5+):
//   hero.satchel[] = {name, qty?, weight? (per unit, lb), sell|value? (per unit), slot|kind?, rarity?, worn?}
//   hero.carry     = {weight?, cap|capacity?, band?}   (or hero.encumbrance = ""/"encumbered"/"heavily encumbered")
//   hero.vault     = [items] | {items: [...], slots?}
//   hero.where | hero.doing   - where the hero is walking / what they are doing (free text)
//   p.orders[]     - the same list H29 shows; the viewer's own are the rows whose `who` is their login
// Missing weight / capacity / band are shown as "not published" - never faked. Capacity falls back
// to 5e's STR x 15 lb ONLY when the hero's STR is published, and says it is derived.
//
// SECURITY: every snapshot string reaches the DOM through el()/textContent. A snapshot value never
// becomes a URL, src, href, class name or style: slot/rarity only choose a known glyph / frame
// class; the bar is a CSSOM number. The ONE place a snapshot string leaves the page is the chat
// command a viewer presses a button for, and it is built by satCommand() from a fixed verb table
// plus ONE argument with every control / line-separator character removed, so an item name can
// never carry a second IRC line or a second command.
const SAT_VERBS = { use: "!use", sell: "!sell", store: "!store", wear: "!wear", take: "!withdraw" };
const SAT_STONE = "!stone";                    // the teleportation stone (1,000 channel points): fixed, takes no argument
const SAT_NAME_MAX = 80;
let lastSatP = null, satSort = "vpp", satDesc = true, satSlot = "all", satText = "", satLastAt = 0, satStoneArm = 0;
function satArg(s) {
  return String(s == null ? "" : s).replace(/[\u0000-\u001f\u007f-\u009f\u2028\u2029]/g, " ").replace(/\s+/g, " ").trim().slice(0, SAT_NAME_MAX);
}
// The ONLY way a command string is made. verb must be a key of SAT_VERBS; returns "" otherwise.
function satCommand(verb, name) {
  if (verb === "stone") return SAT_STONE;
  const v = Object.prototype.hasOwnProperty.call(SAT_VERBS, verb) ? SAT_VERBS[verb] : "";
  const a = satArg(name);
  return v && a ? v + " " + a : "";
}
function satSay(text, cls) {
  const s = $("satStatus"); if (!s) return;
  s.className = "chatstatus" + (cls ? " " + cls : "");
  s.textContent = text;                         // page-authored text + the (already stripped) command
}
function satIsMock() { return !!(MOCK && /^satchel/.test(MOCK)); }
function satViewer() {                          // the signed-in login, or "" - never a guess
  if (MOCK === "satchelout") return "";
  if (satIsMock()) return "mockviewer";
  // The Room bridge (bridgeLogin) sets twLogin from the hub session but never twToken, so gating on both left every
  // Room-signed-in viewer looking signed out here. twLogin alone is the identity; sending to chat still needs twToken.
  return twLogin ? twLogin : "";
}
// Set by the My Room module (H33): files a `wear` REQUEST in the hub queue and resolves to true when the inn took it.
// Returns false at once (no network) when the viewer has no hub session or the desk is not open - the chat line is then the fallback.
let satQueueWear = null;
// Set by the My Room module (H33): files a `quest_accept` REQUEST in the hub queue.
// Returns false at once when the viewer has no hub session or the desk is not open.
let questQueueAccept = null;
// Set by the My Room module (H33): files an `enlist` REQUEST in the hub queue.
// Returns false at once when the viewer has no hub session or the desk is not open.
let hubQueueEnlist = null;
// Set by the My Room module (H110): files an `errand_accept` REQUEST in the hub queue.
// Returns false at once when the viewer has no hub session or the desk is not open.
let errandQueueAccept = null;
// H142: rally join / leave from the Rally panel. Arg-less fire-and-forget.
let hubRallyJoin = null;
let hubRallyLeave = null;
function satSend(verb, name) {
  const cmd = satCommand(verb, name);
  if (!cmd) { satSay("That item has no name the game could be told.", "warn"); return false; }
  if (satIsMock()) { satSay("Mock - would send: " + cmd, ""); return true; }
  if (verb === "wear" && satQueueWear && satQueueWear(satArg(name))) return true;   // hub first, chat is the fallback (sup-nov27-2340)
  if (!(twToken && twLogin)) { satSay("The page cannot type into Twitch chat for you yet. Type this in chat instead: " + cmd, "warn"); return false; }
  if (!chatWS || chatWS.readyState !== 1) {
    if (!chatOpened) openGuildChat();           // opens the socket H6/H8 already use; nothing new is contacted
    satSay("Connecting to the guild hall - press it again in a moment.", "warn");
    return false;
  }
  const now = Date.now();
  if (now - satLastAt < 1200) { satSay("Easy - one command a breath.", "warn"); return false; }
  satLastAt = now;
  chatWS.send("PRIVMSG #" + TWITCH_CHANNEL + " :" + cmd);
  chatLine(twLogin, cmd, "me", "", twLogin);    // Twitch does not echo your own line back
  satSay("Sent: " + cmd + " - your hero acts on it when they can; the Chronicle will say.", "ok");
  return true;
}
function satN(v) { if (v == null || v === "") return null; const n = +v; return Number.isFinite(n) ? n : null; }
function satLb(n) { return (Math.round(n * 10) / 10).toLocaleString("en"); }
function satBandKey(s) {                        // -> "" | "encumbered" | "heavily encumbered" | null (unknown); constants only
  if (s == null) return null;
  const k = String(s).toLowerCase().replace(/[^a-z ]/g, "").trim();
  if (k === "heavily encumbered" || k === "heavy") return "heavily encumbered";
  if (k === "encumbered") return "encumbered";
  if (k === "" || k === "none" || k === "light" || k === "unencumbered" || k === "normal") return "";
  return null;
}
function satRow(it) {
  if (typeof it === "string") it = { name: it };
  if (!it || typeof it !== "object") return null;
  const name = ctrlStrip(firstStr(it.name, it.item)).slice(0, SAT_NAME_MAX) || "(unnamed)";
  const qty = Math.max(1, Math.floor(satN(it.qty) || 1));
  const weight = satN(it.weight != null ? it.weight : it.wt != null ? it.wt : it.lb);
  const value = satN(it.sell != null ? it.sell : it.value != null ? it.value : it.worth);
  const slot = ctrlStrip(firstStr(it.slot, it.kind, it.type, it.cat)).toLowerCase().slice(0, 16) || "other";
  let vpp = null;
  if (value != null && weight != null) vpp = weight > 0 ? value / weight : (value > 0 ? Infinity : null);
  return { name, qty, weight, value, slot, vpp, rarity: it.rarity, worn: !!(it.worn || it.equipped), raw: it };
}
function satRows(list) { const out = []; for (const it of arr(list)) { const r = satRow(it); if (r) out.push(r); } return out; }
// capacity + band + carried, with an honest note about where each number came from
function satCarry(h, rows) {
  const c = h && typeof h.carry === "object" && h.carry ? h.carry : {};
  const str = satN(h && h.stats && h.stats.str);
  let weight = satN(c.weight != null ? c.weight : c.carried != null ? c.carried : h && h.carried), wnote = "";
  if (weight == null) {
    const known = rows.filter((r) => r.weight != null);
    if (known.length) { weight = known.reduce((a, r) => a + r.weight * r.qty, 0); wnote = known.length < rows.length ? "from the items that publish a weight" : "summed from the items below"; }
  }
  let cap = satN(c.cap != null ? c.cap : c.capacity != null ? c.capacity : h && h.capacity), cnote = "";
  if (cap == null && str != null) { cap = str * 15; cnote = "STR " + num(str) + " x 15 lb (5e), worked out here"; }
  let band = satBandKey(c.band != null ? c.band : h && h.encumbrance), bnote = "";
  if (band == null && weight != null && str != null) {
    band = weight > str * 10 ? "heavily encumbered" : weight > str * 5 ? "encumbered" : "";
    bnote = "worked out from STR";
  }
  return { weight, cap, band, wnote, cnote, bnote, str };
}
function satCmp(a, b) {
  const key = (r) => satSort === "slot" ? r.slot : satSort === "weight" ? (r.weight == null ? null : r.weight * r.qty)
    : satSort === "value" ? (r.value == null ? null : r.value * r.qty) : satSort === "name" ? r.name.toLowerCase() : r.vpp;
  const x = key(a), y = key(b);
  if (x == null && y == null) return a.name.localeCompare(b.name);
  if (x == null) return 1;                       // unknowns last, whichever way it sorts
  if (y == null) return -1;
  if (x === y) return a.name.localeCompare(b.name);
  const d = x < y ? -1 : 1;
  return satDesc ? -d : d;
}
function satBtn(label, verb, name, title) {
  const b = el("button", "sat-btn", label); b.type = "button";
  b.title = title;
  b.addEventListener("click", () => satSend(verb, name));
  return b;
}
function satItemRow(r, where, dropFirst) {
  const li = el("li", "sat-item");
  const rc = rarityClass(r.rarity); if (rc) li.classList.add(rc);
  if (r.worn) li.classList.add("worn");
  li.append(icon(satchelIconId(r.slot)));
  const nm = el("span", "sat-name", r.name);
  if (r.qty > 1) nm.append(el("small", "sat-qty", " x" + num(r.qty)));
  if (r.worn) nm.append(el("small", "sat-tag", " " + (typeof PARTY_TEXT.equipped_tag === "string" ? cleanName(PARTY_TEXT.equipped_tag).trim().slice(0, 30) : "worn")));
  if (dropFirst) nm.append(el("small", "sat-tag drop", " drop first"));
  li.append(nm, el("span", "sat-slot", r.slot));
  li.append(el("span", "sat-num", r.weight == null ? "- lb" : satLb(r.weight * r.qty) + " lb"));
  const v = el("span", "sat-num"); v.append(icon("coin"), document.createTextNode(" " + (r.value == null ? "-" : num(r.value * r.qty)))); li.append(v);
  li.append(el("span", "sat-num sat-vpp", r.vpp == null ? "- /lb" : r.vpp === Infinity ? "free" : (Math.round(r.vpp * 10) / 10).toLocaleString("en") + " /lb"));
  const act = el("span", "sat-acts");
  if (where === "vault") act.append(satBtn("Take out", "take", r.name, "Sends: " + satCommand("take", r.name)));
  else {
    act.append(satBtn("Use", "use", r.name, "Sends: " + satCommand("use", r.name)));
    if (!r.worn) act.append(satBtn("Wear", "wear", r.name, "Sends: " + satCommand("wear", r.name)));
    act.append(satBtn("Store", "store", r.name, "Sends: " + satCommand("store", r.name)));
    act.append(satBtn("Sell", "sell", r.name, "Sends: " + satCommand("sell", r.name)));
  }
  li.append(act);
  return li;
}
function satCard(title, glyph, count) {
  const card = el("section", "shop-card sat-card");
  const hd = el("header", "shop-head");
  hd.append(icon(glyph), el("h3", "shop-name", title));
  if (count != null) hd.append(el("span", "shop-lvl", count));
  card.append(hd);
  return card;
}
function satNote(box, text) { box.append(el("p", "shop-empty", text)); }
function renderSatchel(p) {
  const box = $("satBody"), ctl = $("satControls");
  if (!box) return;
  lastSatP = p;
  box.textContent = "";
  const viewer = satViewer();
  if (ctl) ctl.classList.add("hide");
  if (!viewer) {
    const c = satCard(SATCHEL_TEXT.sign_in || "Sign in to see your satchel", "loot", null);
    satNote(c, "This tab is only ever about YOUR hero, so it shows nothing until you sign in with Twitch. Nothing here is guessed from a name you typed.");
    c.append(el("p", "shop-sells", "Once signed in you will see what you carry, how heavy it is against what you can bear, your vault at the Adventurer Hall, and your orders - and every button sends the chat command you could have typed yourself."));
    const go = el("button", "sat-btn", SATCHEL_TEXT.sign_in_link || "Sign in (under Heroes)"); go.type = "button";
    go.addEventListener("click", () => setActiveTab("heroes"));
    c.append(go);
    box.append(c);
    return;
  }
  const hero = arr(p && p.heroes).find((h) => h && String(h.name || "").toLowerCase() === viewer);
  if (!hero) {
    const c = satCard(SATCHEL_TEXT.no_hero || "No hero under your name yet", "loot", null);
    satNote(c, "You are signed in as " + viewer + ", but no living hero carries that name. Type !enlist in chat to raise one; if your hero has fallen, what they carried is gone, but the vault is not.");
    box.append(c);
    return;
  }
  if (ctl) ctl.classList.remove("hide");
  const rows = satRows(hero.satchel != null ? hero.satchel : hero.inventory != null ? hero.inventory : hero.items);
  const cy = satCarry(hero, rows);
  // ---- who, where, and the weight bar
  const top = satCard((SATCHEL_TEXT.owner || "{name}'s satchel").replace("{name}", ctrlStrip(hero.name).slice(0, 40)), "loot", rows.length === 1 ? (SATCHEL_TEXT.count_one || "1 item") : (SATCHEL_TEXT.count_n || "{n} items").replace("{n}", num(rows.length)));
  const where = firstStr(hero.where, hero.walking_to, hero.doing);
  if (where) top.append(el("p", "shop-sells", "Right now: " + ctrlStrip(where).slice(0, 120)));
  if (cy.weight != null && cy.cap != null && cy.cap > 0) {
    const ratio = Math.max(0.02, Math.min(1, cy.weight / cy.cap));
    const grade = cy.band === "heavily encumbered" ? "low" : cy.band === "encumbered" ? "mid" : cy.band === "" ? "ok" : "flat";
    const bar = el("div", "hpbar sat-bar " + grade);
    bar.setAttribute("role", "img");
    bar.setAttribute("aria-label", "Carrying " + satLb(cy.weight) + " of " + satLb(cy.cap) + " pounds");
    const track = el("div", "hptrack");
    const fill = el("span", "hpfill"); fill.style.setProperty("--hp", ratio);      // CSSOM number only
    track.append(fill);
    for (const t of [1 / 3, 2 / 3]) { const tk = el("i", "sat-tick"); tk.style.setProperty("--at", t); track.append(tk); }
    bar.append(el("span", "hpk", "Carry"), track, el("span", "hpv", satLb(cy.weight) + " of " + satLb(cy.cap) + " lb"));
    top.append(bar);
    const bandName = cy.band === "heavily encumbered" ? "Heavily encumbered" : cy.band === "encumbered" ? "Encumbered" : cy.band === "" ? "Unencumbered" : "Band not published";
    const bp = el("p", "sat-band " + (cy.band === "heavily encumbered" ? "b2" : cy.band === "encumbered" ? "b1" : "b0"));
    bp.append(el("b", null, bandName));
    bp.append(document.createTextNode(cy.band === "heavily encumbered" ? " - speed -20 ft, disadvantage on attacks and on STR, DEX and CON checks and saves."
      : cy.band === "encumbered" ? " - speed -10 ft." : cy.band === "" ? " - no penalty." : "."));
    top.append(bp);
    const notes = [cy.wnote && "weight " + cy.wnote, cy.cnote && "capacity " + cy.cnote, cy.bnote && "band " + cy.bnote].filter(Boolean);
    if (notes.length) top.append(el("p", "sat-src", notes.join("; ") + "."));
    top.append(el("p", "sat-src", "Encumbered past a third of capacity, heavily past two thirds (the ticks on the bar). Stored items weigh nothing."));
  } else {
    satNote(top, "Carry weight is not published yet - the bar appears when the game reports weight and capacity (or your STR, from which capacity is worked out).");
  }
  box.append(top);
  // ---- the list, filtered and sorted
  const slots = []; for (const r of rows) if (slots.indexOf(r.slot) < 0) slots.push(r.slot);
  slots.sort();
  if (satSlot !== "all" && slots.indexOf(satSlot) < 0) satSlot = "all";
  const chips = $("satChips");
  if (chips) {
    chips.textContent = "";
    for (const s of ["all"].concat(slots)) {
      const b = el("button", "chip" + (satSlot === s ? " on" : ""), s === "all" ? "All" : s); b.type = "button";
      b.setAttribute("aria-pressed", satSlot === s ? "true" : "false");
      b.addEventListener("click", () => { satSlot = s; if (lastSatP) renderSatchel(lastSatP); });
      chips.append(b);
    }
  }
  const q = satText.toLowerCase();
  const shown = rows.filter((r) => (satSlot === "all" || r.slot === satSlot) && (!q || r.name.toLowerCase().indexOf(q) >= 0)).sort(satCmp);
  // the "drop first" hint: the lowest value-per-pound carried item, only when the hero is over a band
  let dropRow = null;
  if (cy.band) for (const r of rows) if (!r.worn && r.vpp != null && r.vpp !== Infinity && r.weight > 0 && (!dropRow || r.vpp < dropRow.vpp)) dropRow = r;
  const list = satCard(typeof PARTY_TEXT.carried_tag === "string" ? cleanName(PARTY_TEXT.carried_tag).trim().slice(0, 30) : "Carried", "loot", rows.length ? (typeof PARTY_TEXT.pack_count === "string" ? cleanName(PARTY_TEXT.pack_count).trim().slice(0, 40).replace("{n}", num(rows.length)) : num(rows.length)) : null);
  list.classList.add("sat-list-card");
  if (!rows.length) satNote(list, SATCHEL_TEXT.empty || "Your satchel is empty. Buy something at a shop (it is an order - your hero walks to collect it) or bring something up from the delve.");
  else if (!shown.length) satNote(list, "Nothing matches that filter.");
  else {
    const ul = el("ul", "sat-list");
    shown.slice(0, 120).forEach((r) => ul.append(satItemRow(r, "satchel", r === dropRow)));
    list.append(ul);
    if (dropRow && shown.indexOf(dropRow) >= 0) list.append(el("p", "sat-src", "When a band is over capacity at the stairs, it drops the lowest value-per-pound first - that is the row marked \"drop first\"."));
  }
  box.append(list);
  // ---- the vault
  const vraw = hero.vault;
  const vrows = satRows(Array.isArray(vraw) ? vraw : vraw && typeof vraw === "object" ? vraw.items : null);
  const vslots = vraw && typeof vraw === "object" && !Array.isArray(vraw) ? satN(vraw.slots != null ? vraw.slots : vraw.cap) : null;
  const vc = satCard("Your vault at the Adventurer Hall", "tower", vraw == null ? null : num(vrows.length) + (vslots != null ? " of " + num(vslots) : ""));
  if (vraw == null) satNote(vc, "The vault is not published yet.");
  else if (!vrows.length) satNote(vc, "Your vault is empty. Store something and your hero walks it to the Hall; stored items weigh nothing and survive a death.");
  else { const ul = el("ul", "sat-list"); vrows.slice(0, 120).sort(satCmp).forEach((r) => ul.append(satItemRow(r, "vault", false))); vc.append(ul); }
  box.append(vc);
  // ---- orders
  const mine = arr(p && p.orders).filter((o) => o && typeof o === "object" && String(o.who || "").toLowerCase() === viewer);
  const oc = satCard("Your outstanding orders", "stall", num(mine.length));
  if (!mine.length) satNote(oc, "No orders are waiting for you.");
  else {
    const ul = el("ul", "shop-stock");
    for (const o of mine.slice(0, 40)) {
      const li = el("li", "shop-good mine");
      li.append(el("span", "gname", ctrlStrip(o.item).slice(0, 60) || "(an order)"));
      li.append(el("span", "grar", (ctrlStrip(o.shop).slice(0, 40) || "a shop") + (o.walker ? " - " + ctrlStrip(o.walker).slice(0, 30) + " walking" : o.status ? " - " + ctrlStrip(o.status).slice(0, 20) : "")));
      ul.append(li);
    }
    oc.append(ul);
  }
  box.append(oc);
  // ---- the stone: a panic button, one deliberate double-press, never an argument
  const sc = satCard("The teleportation stone", "flask", "1,000 points");
  sc.append(el("p", "shop-sells", "Cashed in with channel points; this sends " + SAT_STONE + " to chat. Press twice to be sure - the second press must come within four seconds."));
  const stone = el("button", "sat-btn stone", "Use the stone"); stone.type = "button";
  stone.addEventListener("click", () => {
    const now = Date.now();
    if (now - satStoneArm < 4000) { satStoneArm = 0; stone.textContent = "Use the stone"; satSend("stone", ""); }
    else { satStoneArm = now; stone.textContent = "Really? Press again"; setTimeout(() => { if (satStoneArm === now) { satStoneArm = 0; stone.textContent = "Use the stone"; } }, 4000); }
  });
  sc.append(stone);
  box.append(sc);
}

// ---------------------------------------------------------------- wiring
$("find").addEventListener("input", (e) => {
  heroFilter = e.target.value; heroShown = HERO_PAGE;
  if (last) renderHeroes(arr((MOCK ? withMock(last.payload) : last.payload).heroes));
});
$("boardFind").addEventListener("input", (e) => {
  boardFind = e.target.value;
  if (last) { const p = MOCK ? withMock(last.payload) : last.payload; renderBoards(arr(p.heroes), arr(p.fallen)); }
});
$("chronFind").addEventListener("input", (e) => { chronText = e.target.value; chronFocusKeep = 0; paintChronicle(); });
{
  const th = $("chronTopic");
  for (const t of CHRON_TOPICS) { const o = el("option", null, t.label); o.value = t.k; th.append(o); }
  th.addEventListener("change", () => { chronTopic = CHRON_TOPICS.some((x) => x.k === th.value) ? th.value : "all"; chronFocusKeep = 0; chronFiltSave(); paintChronicle(); });
  $("chronHero").addEventListener("change", (e) => { chronHero = ctrlStrip(e.target.value).slice(0, 40); chronFocusKeep = 0; chronFiltSave(); paintChronicle(); });
  $("chronClear").addEventListener("click", () => {
    chronHero = ""; chronTopic = "all"; chronOff = new Set(); chronText = ""; const f = $("chronFind"); if (f) f.value = "";
    chronFiltSave(); paintChronicle();
  });
}
// pause-on-hover: a poll that lands while the viewer is reading the feed is held,
// then applied when they move away, so lines don't reshuffle under the pointer.
(function () {
  const sec = $("chronicle");
  const enter = () => { chronHover = true; };
  const leave = () => { chronHover = false; if (chronPending) { chronPending = false; paintChronicle(); } };
  sec.addEventListener("mouseenter", enter);
  sec.addEventListener("mouseleave", leave);
  sec.addEventListener("focusin", enter);
  sec.addEventListener("focusout", (e) => { if (!sec.contains(e.relatedTarget)) leave(); });
})();

// ============================================================ SEASON (H31)
// The Season tab: standings over the whole season, from the snapshot only - who went deepest, who
// earned most, who died hardest, who kept a hero alive longest. Heroes + fallen are the data; nothing
// is stored or invented. Fields are read DEFENSIVELY and the tab says plainly which board has no data:
//   earned   : hero.earned | gold_earned | total_gold | lifetime_gold   (else current gold, labelled "held")
//   lifespan : hero.days_alive | age_days | lived_days | age            (else day - born_day for the fallen,
//              town.day - born_day for the living)
//   hardest  : fallen only - deepest floor reached, then level, then kills; killed_by / day shown
// Every name/killer/epitaph goes through el()/textContent; the bar width is a CSSOM number.
// H90: Season tab content text from LORE_FROZEN.hub_season_text (C-332).
// Security: LORE_FROZEN text is page-owned and treated the same as hardcoded strings.
// Every snapshot value still reaches DOM ONLY through el()/textContent.
// H93: Fallen/shops/bestiary text from LORE_FROZEN (C-334).
const FL_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_fallen_text && typeof LORE_FROZEN.hub_fallen_text === "object") ? LORE_FROZEN.hub_fallen_text : {};
const FL_LABELS = (FL_TEXT.labels && typeof FL_TEXT.labels === "object") ? FL_TEXT.labels : {};
const FL_UNITS = (FL_TEXT.units && typeof FL_TEXT.units === "object") ? FL_TEXT.units : {};
const LAD_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_ladder_text && typeof LORE_FROZEN.hub_ladder_text === "object") ? LORE_FROZEN.hub_ladder_text : {};
const ROLL_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_roll_text && typeof LORE_FROZEN.hub_roll_text === "object") ? LORE_FROZEN.hub_roll_text : {};
const BAG_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_bags_text && typeof LORE_FROZEN.hub_bags_text === "object") ? LORE_FROZEN.hub_bags_text : {};
const BAND_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_bands_text && typeof LORE_FROZEN.hub_bands_text === "object") ? LORE_FROZEN.hub_bands_text : {};
// H100: C-339 text dicts (hub_town_text, hub_heroes_text, hub_boards_text, hub_satchel_text).
const TOWN_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_town_text && typeof LORE_FROZEN.hub_town_text === "object") ? LORE_FROZEN.hub_town_text : {};
const HEROES_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_heroes_text && typeof LORE_FROZEN.hub_heroes_text === "object") ? LORE_FROZEN.hub_heroes_text : {};
const BOARDS_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_boards_text && typeof LORE_FROZEN.hub_boards_text === "object") ? LORE_FROZEN.hub_boards_text : {};
const SATCHEL_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_satchel_text && typeof LORE_FROZEN.hub_satchel_text === "object") ? LORE_FROZEN.hub_satchel_text : {};
// H101: C-340 text dict (hub_bank_text) for the Bank panel (System 25).
const BANK_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_bank_text && typeof LORE_FROZEN.hub_bank_text === "object") ? LORE_FROZEN.hub_bank_text : {};
// H102: C-340 text dict (hub_inn_text) for the Inn panel (System 37).
const INN_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_inn_text && typeof LORE_FROZEN.hub_inn_text === "object") ? LORE_FROZEN.hub_inn_text : {};
const SH_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_shops_text && typeof LORE_FROZEN.hub_shops_text === "object") ? LORE_FROZEN.hub_shops_text : {};
const SH_TRADER = (SH_TEXT.trader && typeof SH_TEXT.trader === "object") ? SH_TEXT.trader : {};
const BT_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_bestiary_text && typeof LORE_FROZEN.hub_bestiary_text === "object") ? LORE_FROZEN.hub_bestiary_text : {};
const SEA_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_season_text && typeof LORE_FROZEN.hub_season_text === "object") ? LORE_FROZEN.hub_season_text : {};
// H103: C-340 text dict (hub_party_text) for party roster + pack summary.
const PARTY_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_party_text && typeof LORE_FROZEN.hub_party_text === "object") ? LORE_FROZEN.hub_party_text : {};
// H104: C-342 text dict (hub_daily_text) for the Daily check-in panel (System 22).
const DAILY_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_daily_text && typeof LORE_FROZEN.hub_daily_text === "object") ? LORE_FROZEN.hub_daily_text : {};
// H104: C-342 text dict (hub_scout_text) for the Scouting panel (System 27).
const SCOUT_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_scout_text && typeof LORE_FROZEN.hub_scout_text === "object") ? LORE_FROZEN.hub_scout_text : {};
// H106: C-346 text dict (hub_craft_text) for the Smithy panel (System 26).
const CRAFT_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_craft_text && typeof LORE_FROZEN.hub_craft_text === "object") ? LORE_FROZEN.hub_craft_text : {};
// H106: C-346 text dict (hub_rally_text) for the Rally panel (System 23).
const RALLY_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_rally_text && typeof LORE_FROZEN.hub_rally_text === "object") ? LORE_FROZEN.hub_rally_text : {};
// H107: C-347 text dict (hub_notices_text) for the Notices panel (System 36).
const NOT_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_notices_text && typeof LORE_FROZEN.hub_notices_text === "object") ? LORE_FROZEN.hub_notices_text : {};
// H107: C-347 text dict (hub_training_text) for the Training panel (Systems 14/17).
const TRAIN_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_training_text && typeof LORE_FROZEN.hub_training_text === "object") ? LORE_FROZEN.hub_training_text : {};

const BETS_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_bets_text && typeof LORE_FROZEN.hub_bets_text === "object") ? LORE_FROZEN.hub_bets_text : {};

const RET_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_retreat_text && typeof LORE_FROZEN.hub_retreat_text === "object") ? LORE_FROZEN.hub_retreat_text : {};
// H110: C-347 text dict (hub_errand_text) for the Town Jobs panel (System 15).
const ERRAND_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_errand_text && typeof LORE_FROZEN.hub_errand_text === "object") ? LORE_FROZEN.hub_errand_text : {};
// H111: C-342 text dict (hub_achievements_text) for the Deeds panel (System 32).
const DEEDS_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_achievements_text && typeof LORE_FROZEN.hub_achievements_text === "object") ? LORE_FROZEN.hub_achievements_text : {};
// H112: C-342 text dict (hub_bounty_text) for the Bounty Board panel (System 28).
const BOUNTY_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_bounty_text && typeof LORE_FROZEN.hub_bounty_text === "object") ? LORE_FROZEN.hub_bounty_text : {};
// H113: C-353 text dict (hub_morality_text) for the Name in Town panel (System 44).
const MORALITY_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_morality_text && typeof LORE_FROZEN.hub_morality_text === "object") ? LORE_FROZEN.hub_morality_text : {};
// H114: C-352 text dict (hub_commands_text) for the Commands reference panel.
const CMD_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_commands_text && typeof LORE_FROZEN.hub_commands_text === "object") ? LORE_FROZEN.hub_commands_text : {};
// H115: C-342 text dict (hub_dropbag_text) for the Dropped Bags panel (System 19).
const DROPBAG_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_dropbag_text && typeof LORE_FROZEN.hub_dropbag_text === "object") ? LORE_FROZEN.hub_dropbag_text : {};
// H116: text dict (hub_events_text) for the Town Events panel.
const EVENTS_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_events_text && typeof LORE_FROZEN.hub_events_text === "object") ? LORE_FROZEN.hub_events_text : {};
    // H117: text dict (hub_dice_text) for the Dice Table panel.
    const DICE_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_dice_text && typeof LORE_FROZEN.hub_dice_text === "object") ? LORE_FROZEN.hub_dice_text : {};
    // H118: text dict (hub_guild_text) for the Guild panel.
    const GUILD_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_guild_text && typeof LORE_FROZEN.hub_guild_text === "object") ? LORE_FROZEN.hub_guild_text : {};
    // H119: text dict (hub_prestige_text) for the Prestige panel.
    const PRES_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_prestige_text && typeof LORE_FROZEN.hub_prestige_text === "object") ? LORE_FROZEN.hub_prestige_text : {};
    // H120: text dict (hub_shadow_text) for the Shadow Hall panel.
    const SHADOW_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_shadow_text && typeof LORE_FROZEN.hub_shadow_text === "object") ? LORE_FROZEN.hub_shadow_text : {};
    // H121: text dict (hub_encyclopedia_text) for the Encyclopedia panel.
    const ENCY_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_encyclopedia_text && typeof LORE_FROZEN.hub_encyclopedia_text === "object") ? LORE_FROZEN.hub_encyclopedia_text : {};
    const SHOP_VS_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_viewershop_text && typeof LORE_FROZEN.hub_viewershop_text === "object") ? LORE_FROZEN.hub_viewershop_text : {};
    // H123: text dict (hub_starter_text) for the Starter Kit panel.
    const STARTER_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_starter_text && typeof LORE_FROZEN.hub_starter_text === "object") ? LORE_FROZEN.hub_starter_text : {};
    // H124: text dict (hub_reputation_text) for the Reputation panel.
    const REP_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_reputation_text && typeof LORE_FROZEN.hub_reputation_text === "object") ? LORE_FROZEN.hub_reputation_text : {};
    // H125: text dict (hub_gold_sinks_text) for the Gold Sinks panel.
    const GOLDSINKS_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_gold_sinks_text && typeof LORE_FROZEN.hub_gold_sinks_text === "object") ? LORE_FROZEN.hub_gold_sinks_text : {};
    // H126: text dict (hub_fishing_text) for the Fishing panel.
    const FISHING_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_fishing_text && typeof LORE_FROZEN.hub_fishing_text === "object") ? LORE_FROZEN.hub_fishing_text : {};
    // H127: text dict (hub_specialize_text) for the Specialize panel.
    const SPECIALIZE_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_specialize_text && typeof LORE_FROZEN.hub_specialize_text === "object") ? LORE_FROZEN.hub_specialize_text : {};
    // H128: text dict (hub_lore_text) for the Lore panel.
    const LORE_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_lore_text && typeof LORE_FROZEN.hub_lore_text === "object") ? LORE_FROZEN.hub_lore_text : {};
    // H129: text dict (hub_shadow_extras_text) for the Hall Business panel.
    const SHADOW_EXTRAS_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_shadow_extras_text && typeof LORE_FROZEN.hub_shadow_extras_text === "object") ? LORE_FROZEN.hub_shadow_extras_text : {};
// H105: C-7 text dict (hub_equipment_text) for equipment descriptions.
// Keyed by lowercase display name. Source: data/items.json hub_equipment_text +
// equipment.weapons/.armour .name fields. el()-only: descriptions reach DOM
// exclusively via textContent through equipDesc().
const EQUIP_TEXT = Object.freeze({"ironmonger's blade": "Plain grey steel. Cut from the town's hinge bar.", "ford cutlass": "Short, plain blade. Common on the Ford.", "militia sabre": "Guild-issue sabre. Straight and dull-grey.", "guild-marked longsword": "Longsword with the guild stamp at the hilt.", "heron-folded blade": "Folded steel, thin and well made. Forge only.", "bellwright's falchion": "Heavy falchion. Struck from old bell-bronze scrap.", "stonewick backsword": "Backsword from the Stonewick road. Looted, not sold.", "emberline sword": "Red line along the edge. Warm after use.", "lamplit runeblade": "Rune-cut blade. Glows faintly in the dark.", "stitchwound sabre": "Sabre with a seam down the flat. Found on the floors.", "ferryman's rune-blade": "Rune-blade. Only the caravans carry it.", "wyrmfang longsword": "Longsword drawn from wyrm bone. Floor drop.", "tooth of the ash drake": "A tooth, ground to an edge. Ash still in the grain.", "cold-white brand": "White blade. Cold to hold. Caravan stock only.", "sunderfang": "Fang-edged sword. The forge can make it.", "scarfang": "Found only. Scar-grained, toothed, old.", "seam-edge": "Found only. The edge follows a seam in the metal.", "fishwife's knife": "Gutting knife. Short, wet-handled, sharp.", "watchman's dagger": "Watch-issue dagger. Plain and kept clean.", "ropecutter's knife": "Hooked at the tip for rope and net.", "guild-stamped dagger": "Dagger stamped with the guild mark.", "chandler's wick-knife": "Fine knife for wicks. Forge work.", "sallow-gate dagger": "Dagger from the Sallow Gate. Looted only.", "lamp-etched dagger": "Lamp pattern etched along the flat.", "bellsteel knife": "Knife of bell-steel. Rings if you tap it.", "seam-parting dagger": "Thin dagger. Slides into seams and cracks.", "woodsman's hatchet": "Small hatchet. Cuts wood first, then trouble.", "hewer's axe": "Broad axe for the woodyard.", "toll cleaver": "Toll-keeper's cleaver. Shop stock.", "woodyard greataxe": "Two-hander from the woodyard.", "charcoal-burner's greataxe": "Blackened greataxe. Smells of smoke.", "millstone axe": "Heavy head, ground like a millstone.", "bearded greataxe": "Bearded greataxe. Hooks and pulls.", "ferrywarden's axe": "Ferrywarden's axe. Sold in the shop.", "rune-cut hewer": "Hewer with runes cut in the head.", "emberhaft": "Haft kept warm by an ember core.", "wallbreaker": "Made to split gates. Looted only.", "gutterlord's axe": "Heavy axe of the gutter lords. Caravan only.", "lamp-etched greataxe": "Greataxe with lamp pattern on the blade.", "bell-yard greataxe": "Greataxe from the bell yard. Heavy, plain.", "dragontooth axe": "Axe head cut from dragon tooth.", "wyrmsplitter": "Built to split a wyrm. Floor drop.", "ash-maul greataxe": "Ash-black greataxe. Caravan stock only.", "scarcleaver": "Found only. Scarred head, huge and old.", "seamsplitter": "Found only. Splits what has a seam.", "hazel wand": "Hazel twig, trimmed straight.", "hedge-witch's staff": "Hedge-witch's staff. Knotted and plain.", "tallow-wrapped rod": "Rod wrapped in tallow cloth. Smells of candles.", "shepherd's staff": "Crook staff. Calms nerves, mostly.", "lamplighter's staff": "Staff with a lamp hook at the top.", "ashen staff": "Ash-wood staff, pale and straight.", "reed-singer's wand": "Reed wand. Hums in a wind.", "bellglass staff": "Staff with a bell-glass head.", "rune-wrapped staff": "Staff wrapped in rune-stitched cord.", "emberwand": "Wand with a coal-red tip.", "scarlamp staff": "Staff of the scarred lamp. Looted only.", "ferryman's wand": "Ferryman's wand. Caravan stock only.", "dragontooth staff": "Staff capped with a dragon tooth.", "coldflame wand": "White flame at the tip, no heat. Caravan only.", "ash-drake's rod": "Rod from the Ash Drake's hoard.", "scarwand": "Found only. Wand with a scar for a grain.", "staff of the open seam": "Found only. The staff has a seam that opens.", "vestry mace": "Mace from the vestry cupboard.", "almoner's mace": "Almoner's mace. Never meant for alms.", "bell-founder's mace": "Mace cast by the bell-founders.", "lamp-chased mace": "Mace with lamp pattern chased on the head.", "rune-banded mace": "Mace with rune bands around the head.", "dragontooth mace": "Mace with dragon teeth set in the head.", "hunter's crossbow": "Plain hunting crossbow.", "ford-stalker's crossbow": "Light crossbow for the Ford marsh.", "lookout's light arbalest": "Light arbalest from the watchtower.", "guild arbalest": "Guild arbalest. Stamped and true.", "twin-staved crossbow": "Two staves, one stock. Slow to span.", "reedcutter": "Crossbow named for the reeds it clears.", "runed arbalest": "Arbalest with runes along the stock.", "emberbolt crossbow": "Crossbow that lights its own bolts.", "warren's thrum": "Hums when drawn. Found in the warrens.", "ferryman's heavy crossbow": "Heavy crossbow. Caravan stock only.", "dragontooth arbalest": "Arbalest with a dragon-tooth latch.", "wyrmstring": "Strung with wyrm sinew. Caravan only.", "ash-bolt greatbow": "Greatbow, ash-black. Floor drop.", "scarbow": "Found only. Scar-grained bow, long draw.", "seamstring": "Found only. Strung along an open seam.", "pilgrim's quarterstaff": "Pilgrim's quarterstaff. Worn smooth.", "road-weathered wraps": "Road-worn hand wraps. Frayed.", "banded quarterstaff": "Quarterstaff with iron bands.", "ferrywatch knuckles": "Knuckles from the ferrywatch.", "rune-stitched wraps": "Hand wraps stitched with runes.", "emberstaff quarterstaff": "Quarterstaff, warm along its length.", "dragontooth quarterstaff": "Quarterstaff tipped with dragon tooth.", "cold-white wraps": "White wraps. Cold on the knuckles. Caravan only.", "scar-grown quarterstaff": "Found only. Scar-grown quarterstaff.", "worn arming sword": "Worn arming sword. Old but sound.", "gatekeeper's hatchet": "Gatekeeper's hatchet. Starting kit.", "rough wood-axe": "Rough wood-axe. Starting kit.", "pawn-shop shortknife": "Pawn-shop shortknife. Starting kit.", "borrowed rapier": "Borrowed rapier. Starting kit.", "hunting crossbow": "Hunting crossbow. Starting kit.", "ink-stained wand": "Ink-stained wand. Starting kit.", "pilgrim's ash staff": "Pilgrim's ash staff. Starting kit.", "parish iron mace": "Parish iron mace. Starting kit.", "oath-sworn longsword": "Oath-sworn longsword. Starting kit.", "grave-wood stick": "A stick from a grave. Starting kit.", "plain quarterstaff": "Plain quarterstaff. Starting kit.", "hazel gnarlstick": "Hazel gnarlstick. Starting kit.", "pact-scratched wand": "Pact-scratched wand. Starting kit.", "stage dagger": "Stage dagger. Starting kit.", "reed-cloth robe": "Woven reed-cloth robe. Light and cheap.", "tanner's jerkin": "Stiff leather jerkin. Smells of the tannery.", "ford leathers": "Oiled leathers. Damp-proof, creaky.", "padded gambeson": "Thick padded coat. Plain and warm.", "guild vestments": "Guild-marked robes. Neat and well kept.", "studded brigandine": "Leather studded with rivets.", "militia hauberk": "Militia mail shirt. Heavy, patched.", "bellwright's mail": "Mail rings from bell-bronze. Looted only.", "rune-hemmed vestment": "Vestment hemmed with rune-thread.", "emberleather coat": "Dark leather coat. Stays warm in cold air.", "plate of the wall": "Wall-guard plate. Dented and trusted.", "ferryman's plate": "Ferryman's plate. Caravan stock only.", "dragonsilk robe": "Robe of dragon silk. Caravan or floor drop.", "wyrmhide coat": "Coat of wyrm hide. Tough and scaled.", "wardplate of the ash gate": "Plate warded at the Ash Gate.", "dragontooth hauberk": "Mail hung with dragon-tooth scales.", "scarwoven hauberk": "Found only. Hauberk woven around old scars.", "seamwoven vestment": "Found only. Vestment sewn with an open seam.", "patched gambeson": "Patched gambeson. Starting kit.", "wall-duty jerkin": "Wall-duty jerkin. Starting kit.", "hide scraps": "Hide scraps. Starting kit.", "dark wool cloak and tunic": "Dark wool cloak and tunic. Starting kit.", "fencing shirt and waistcoat": "Fencing shirt and waistcoat. Starting kit.", "mossy hunting leathers": "Mossy hunting leathers. Starting kit.", "apprentice's threadbare robe": "Threadbare apprentice robe. Starting kit.", "scribe's plain habit": "Scribe's plain habit. Starting kit.", "parish vestments": "Parish vestments. Starting kit.", "squire's tabard and padding": "Squire's tabard and padding. Starting kit.", "black mourning robes": "Black mourning robes. Starting kit.", "undyed linen wrap": "Undyed linen wrap. Starting kit.", "bramble-woven cloak": "Bramble-woven cloak. Starting kit.", "patchwork cloak": "Patchwork cloak. Starting kit.", "motley jerkin": "Motley jerkin. Starting kit."});
// H105: look up equipment flavour text by display name. Returns "" if unknown.
function equipDesc(name) { const d = EQUIP_TEXT[String(name || "").toLowerCase()]; return d ? String(d).slice(0, 120) : ""; }
const SEA_BOARDS = (SEA_TEXT.boards && typeof SEA_TEXT.boards === "object") ? SEA_TEXT.boards : {};
const SEA_TAGS = (SEA_TEXT.tags && typeof SEA_TEXT.tags === "object") ? SEA_TEXT.tags : {};
const SEA_SUB = (SEA_TEXT.sub_bits && typeof SEA_TEXT.sub_bits === "object") ? SEA_TEXT.sub_bits : {};
const SEA_ALT = (SEA_TEXT.alt && typeof SEA_TEXT.alt === "object") ? SEA_TEXT.alt : {};
const SEA_UNNAMED = typeof SEA_TEXT.unnamed === "string" ? SEA_TEXT.unnamed : "(no name)";
const SEASON_TOP = 10;
function seaPick(r, keys) { for (const k of keys) { const v = r && r[k]; if (v != null && v !== "" && Number.isFinite(+v)) return +v; } return null; }
function seaName(r) { const n = r && r.name != null ? ctrlStrip(r.name).slice(0, 40) : ""; return n || SEA_UNNAMED; }
function seaBoards(heroes, fallen, townDay) {
  const live = heroes.filter((h) => h && typeof h === "object").map((r) => ({ r, dead: false }));
  const gone = fallen.filter((f) => f && typeof f === "object").map((r) => ({ r, dead: true }));
  const all = live.concat(gone);
  const rank = (rows, tie) => {
    rows.sort((a, b) => b.v - a.v || tie(b) - tie(a) || seaName(a.r).localeCompare(seaName(b.r), "en", { sensitivity: "base" }));
    let place = 0, prev = null;
    rows.forEach((e, i) => { if (e.v !== prev) { place = i + 1; prev = e.v; } e.place = place; });
    return rows;
  };
  const deep = rank(all.map((e) => Object.assign({}, e, { v: n0(e.r.deepest) })).filter((e) => e.v > 0), (e) => n0(e.r.level));
  let earnedReal = false;
  const rich = rank(all.map((e) => {
    const x = seaPick(e.r, ["earned", "gold_earned", "total_gold", "lifetime_gold"]);
    if (x != null) earnedReal = true;
    return Object.assign({}, e, { v: x != null ? x : n0(e.r.gold), held: x == null });
  }).filter((e) => e.v > 0), (e) => n0(e.r.level));
  const hard = rank(gone.map((e) => Object.assign({}, e, { v: n0(e.r.deepest) })).filter((e) => e.v > 0), (e) => n0(e.r.level) * 1000 + n0(e.r.kills));
  let lifeData = false;
  const lived = rank(all.map((e) => {
    let d = seaPick(e.r, ["days_alive", "age_days", "lived_days", "age"]);
    if (d == null) {
      const born = seaPick(e.r, ["born_day", "joined_day", "enlisted_day"]);
      const end = e.dead ? seaPick(e.r, ["day"]) : (Number.isFinite(+townDay) ? +townDay : null);
      if (born != null && end != null) d = Math.max(0, end - born);
    }
    if (d != null) lifeData = true;
    return Object.assign({}, e, { v: d == null ? 0 : d });
  }).filter((e) => e.v > 0), (e) => n0(e.r.level));
  return { deep, rich, hard, lived, earnedReal, lifeData, total: all.length };
}
function seaRow(e, max, unit, sub) {
  const li = el("li", "sea-row" + (e.dead ? " gone" : "") + (e.place === 1 ? " lead" : ""));
  li.style.setProperty("--fill", max > 0 ? Math.max(0, Math.min(1, e.v / max)) : 0);
  if (e.place === 1) li.setAttribute("aria-label", (typeof SEA_ALT.lead === "string" ? SEA_ALT.lead : "First place, {name}").replace("{name}", seaName(e.r)));
  li.append(el("span", "sea-rank", (typeof SEA_TEXT.place === "string" ? SEA_TEXT.place : "#{n}").replace("{n}", String(e.place))));
  const mid = el("span", "sea-mid");
  const nm = el("span", "sea-name");
  if (e.place <= 5) nm.append(coat(seaName(e.r), "sm"));
  nm.append(document.createTextNode(seaName(e.r)));
  if (e.dead) nm.append(el("span", "tag", SEA_TAGS.fallen || "Fallen"));
  mid.append(nm);
  if (sub) mid.append(el("span", "sea-sub", sub));
  li.append(mid);
  const val = el("span", "sea-val");
  val.append(el("b", null, num(e.v)), el("span", "bunit", unit));
  li.append(val);
  return li;
}
function seaCard(title, ic, rows, unit, subFn, emptyMsg, note) {
  const card = el("article", "shop-card sea-card");
  const head = el("header", "shop-head");
  head.append(icon(ic), el("h3", "shop-name", title));
  if (rows.length) head.append(el("span", "shop-lvl", rows.length > SEASON_TOP ? (typeof SEA_TEXT.top_of === "string" ? SEA_TEXT.top_of : "Top {top} of {n}").replace("{top}", String(SEASON_TOP)).replace("{n}", num(rows.length)) : (typeof SEA_TEXT.ranked_count === "string" ? SEA_TEXT.ranked_count : "{n} ranked").replace("{n}", num(rows.length))));
  card.append(head);
  if (note) card.append(el("p", "shop-empty", note));
  if (!rows.length) { card.append(el("p", "shop-empty", emptyMsg)); return card; }
  const ol = el("ol", "sea-list");
  const max = rows[0].v;
  rows.slice(0, SEASON_TOP).forEach((e) => ol.append(seaRow(e, max, unit, subFn(e))));
  card.append(ol);
  return card;
}
function renderSeason(p) {
  const box = $("seasonBody");
  if (!box) return;
  box.textContent = "";
  // H90: subtitle from content text
  const seaSub = typeof SEA_TEXT.subtitle === "string" ? SEA_TEXT.subtitle : "";
  if (seaSub) box.append(el("p", "sea-subtitle", seaSub));
  const heroes = arr(p && p.heroes), fallen = arr(p && p.fallen);
  const day = p && p.town ? seaPick(p.town, ["day"]) : null;
  const b = seaBoards(heroes, fallen, day);
  const sub = (e) => {
    const r = e.r, bits = [];
    if (r.class) bits.push(cap(ctrlStrip(r.class).slice(0, 16)));
    if (r.level != null && Number.isFinite(+r.level)) bits.push((typeof SEA_SUB.level === "string" ? SEA_SUB.level : "Level {n}").replace("{n}", num(r.level)));
    return bits.join(", ");
  };
  if (!b.total) {
    box.append(el("p", "shop-empty", typeof SEA_TEXT.empty_all === "string" ? SEA_TEXT.empty_all : "No heroes on record this season. Type !enlist in chat to raise one."));
    return;
  }
  const grid = el("div", "shop-grid sea-grid");
  grid.append(seaCard((SEA_BOARDS.deep || {}).title || "Went deepest", "delve", b.deep, (SEA_BOARDS.deep || {}).unit || "floor", (e) => sub(e), (SEA_BOARDS.deep || {}).empty || "Nobody has gone down yet.", (SEA_BOARDS.deep || {}).note || ""));
  grid.append(seaCard((SEA_BOARDS.rich || {}).title || "Earned most", "coin", b.rich, (SEA_BOARDS.rich || {}).unit || "gold",
    (e) => (e.held ? (SEA_TAGS.held || "Held now") : (SEA_TAGS.earned || "Earned")) + (sub(e) ? "  ·  " + sub(e) : ""),
    (SEA_BOARDS.rich || {}).empty || "Nobody holds any gold yet.",
    b.earnedReal ? "" : ((SEA_BOARDS.rich || {}).note_held_only || "The town reports gold in hand only. This ranks what heroes hold, not what they earned.")));
  grid.append(seaCard((SEA_BOARDS.hard || {}).title || "Died hardest", "death", b.hard, (SEA_BOARDS.hard || {}).unit || "floor", (e) => {
    const bits = [];
    if (e.r.killed_by != null && String(e.r.killed_by).trim()) bits.push((typeof SEA_SUB.killed_by === "string" ? SEA_SUB.killed_by : "Killed by {name}").replace("{name}", ctrlStrip(e.r.killed_by).slice(0, 40)));
    if (e.r.day != null && Number.isFinite(+e.r.day)) bits.push((typeof SEA_SUB.day === "string" ? SEA_SUB.day : "Day {n}").replace("{n}", num(e.r.day)));
    const s = sub(e); if (s) bits.push(s);
    return bits.join("  \u00b7  ");
  }, (SEA_BOARDS.hard || {}).empty || "Nobody has fallen yet, or the fallen have not reported a depth.", (SEA_BOARDS.hard || {}).note || "Ranked by the deepest point reached before the end."));
  grid.append(seaCard((SEA_BOARDS.lived || {}).title || "Lived longest", "town", b.lived, (SEA_BOARDS.lived || {}).unit || "days", (e) => (e.dead ? (SEA_TAGS.fell || "Fell") : (SEA_TAGS.living || "Still living")) + (sub(e) ? "  ·  " + sub(e) : ""),
    (SEA_BOARDS.lived || {}).empty || "The town has not recorded how long anyone has lived.",
    b.lifeData ? "" : ((SEA_BOARDS.lived || {}).note_no_data || "No hero has an age on record yet. This fills in by itself once they do.")));
  box.append(grid);
  // H90: tie note, plan note from content text
  const seaTie = typeof SEA_TEXT.tie_note === "string" ? SEA_TEXT.tie_note : "";
  if (seaTie) box.append(el("p", "note sea-tie", seaTie));
  const seaPlan = typeof SEA_TEXT.plan_note === "string" ? SEA_TEXT.plan_note : "";
  if (seaPlan) box.append(el("p", "note sea-plan", seaPlan));
}

(function () {   // H30 controls: the select / direction / filter live outside the re-rendered body so typing keeps focus
  const sel = $("satSort"), dir = $("satDir"), find = $("satFind");
  const again = () => { if (lastSatP) renderSatchel(lastSatP); };
  if (sel) sel.addEventListener("change", () => { satSort = ["vpp", "value", "weight", "slot", "name"].indexOf(sel.value) >= 0 ? sel.value : "vpp"; again(); });
  if (dir) dir.addEventListener("click", () => { satDesc = !satDesc; dir.textContent = satDesc ? "Highest first" : "Lowest first"; again(); });
  if (find) find.addEventListener("input", () => { satText = find.value.slice(0, 40); again(); });
})();
// ---------------------------------------------------------------- H13 tabs
// Every nav// No-scroll, tabbed layout: one section at a time. The viewer picks with a nav
// button and the chosen panel's `.active` class makes it visible (see style.css).
//
// Storage is per-browser and best-effort: the last-picked tab id is kept in
// localStorage under TAB_KEY. Every READ goes through ctrlStrip + a 25-char cap
// and must match TABS (a page-authored whitelist) before it decides anything.
// The stored value is NEVER used as a URL, href, src, selector, query parameter
// or style - only to look up a known id in TABS. In a private window (storage
// throws) the page silently falls back to the default tab. (docs/HUB_SECURITY.md, H13.)
// ============================================================ H32: THE RAIL AND THE LIVE STAGE
// Mr. E, 16 Nov: "make the hub feel like you are navigating on twitch". The page borrows Twitch's
// NAVIGATION GRAMMAR: a persistent left rail of LIVE THINGS (a hero mid-delve is a live channel: a
// sigil for the avatar, a name, one line of what they are doing, a LIVE dot, and a number where
// Twitch puts the viewer count). Picking one puts it on the STAGE with an info row beneath it.
// Layout only: the rail is built from the snapshot the page already holds (p.heroes, p.parties),
// no new fetch, no new data, no CSP change. SECURITY: every name and line below reaches the DOM
// through el()/textContent; sigil() only HASHES a name to choose a known drawing; no snapshot
// value is ever a URL, src, href, selector or style (the HP fills are CSSOM numbers). The selection
// is held in a JS variable and compared against names - never put in a selector.
// The number on a LIVE hero is FLOOR DEPTH (it moves, and it is what the delve is about); a band's
// is its head-count; an idle hero shows level, dimmed. The fallen are not on the rail (they have
// their own tab): a hero who is not breathing is not "live".
const RAIL_KEY = "bellmire.rail.v1";            // "min" | "full" - whitelist-checked on read
const RAIL_IDLE_CAP = 60;
let railItems = [];                              // the built model, newest snapshot
let railSel = null;                              // {k: "hero"|"band", n: lower-cased name} or null (auto)
let railAutoPick = null;
function railGetMode() { try { return localStorage.getItem(RAIL_KEY) === "min" ? "min" : "full"; } catch (e) { return "full"; } }
function railSetMode(m, keep) {
  const app = $("app"); if (!app) return;
  app.setAttribute("data-rail", m === "min" ? "min" : "full");
  const b = $("railToggle");
  if (b) {
    b.setAttribute("aria-expanded", m === "min" ? "false" : "true");
    b.setAttribute("aria-label", m === "min" ? "Expand the rail" : "Collapse the rail to sigils only");
    b.title = m === "min" ? "Expand the rail" : "Collapse the rail";
  }
  if (keep !== false) { try { localStorage.setItem(RAIL_KEY, m === "min" ? "min" : "full"); } catch (e) {} }
}
function railBuild(p) {
  const parties = normalizeParties(p && p.parties != null ? p.parties : (p && p.bands));
  const heroes = arr(p && p.heroes).filter((h) => h && typeof h === "object");
  const inBand = new Map();
  parties.forEach((b, bi) => b.members.forEach((m) => {
    if (m.name && m.status !== "fallen") inBand.set(m.name.toLowerCase(), { bi, floor: b.floor, band: b.name });
  }));
  const bands = parties.map((b) => {
    const alive = b.members.filter((m) => m.status !== "fallen").length;
    return { kind: "band", live: true, name: b.name || "A band", key: (b.name || "a band").toLowerCase(),
      what: (b.floor != null ? "Floor " + num(b.floor) + " · " : "") + alive + (alive === 1 ? " delver" : " delvers"),
      num: alive, numLab: alive === 1 ? "delver" : "delvers", floor: b.floor, party: b };
  }).sort((a, b) => n0(b.floor) - n0(a.floor));
  const hs = heroes.map((h) => {
    const key = nameOf(h).toLowerCase();
    const bd = inBand.get(key);
    const own = firstStr(h.status, h.state, h.activity, h.where).toLowerCase().trim();
    const live = !!bd || own === "delving" || own === "active" || PARTY_STATUS[own] === "burning";
    const max = pickNum(h.max_hp, h.hp_max, h.maxhp, h.hpmax), hp = pickNum(h.hp);
    const lv = pickNum(h.level);
    const floor = bd && bd.floor != null ? bd.floor : null;
    const cls = (cap(h.species) + " " + cap(h.class)).trim();
    let what, numTxt, numLab;
    if (live) {
      what = floor != null ? "Floor " + num(floor) + (bd.band ? " · " + bd.band : "") : "Delving now";
      numTxt = floor != null ? num(floor) : "—"; numLab = "floor";
    } else {
      what = (cls || "Adventurer") + (lv != null && lv > 0 ? ", level " + num(lv) : "");
      numTxt = lv != null && lv > 0 ? "Lv " + num(lv) : ""; numLab = "level";
    }
    return { kind: "hero", live, name: nameOf(h) || "(no name)", key, what, num: numTxt, numLab,
      floor, hp, max, lv: lv || 0, h, band: bd ? bd.band : "" };
  });
  const liveH = hs.filter((x) => x.live).sort((a, b) => (b.floor != null ? b.floor : -1) - (a.floor != null ? a.floor : -1));
  const idleH = hs.filter((x) => !x.live).sort((a, b) => b.lv - a.lv);
  return { bands, liveH, idleH };
}
function railSame(it, sel) { return !!sel && it.kind === sel.k && it.key === sel.n; }
function railCurrent() {
  if (railSel) { const f = railItems.find((it) => railSame(it, railSel)); if (f) return f; }
  const live = railItems.find((it) => it.kind === "band") || railItems.find((it) => it.kind === "hero" && it.live);
  return live || null;
}
function railItemEl(it, idx, selected) {
  const d = el("div", "rail-item" + (it.live ? " live" : " idle") + (it.kind === "band" ? " isband" : ""));
  d.setAttribute("role", "option");
  d.setAttribute("aria-selected", selected ? "true" : "false");
  d.tabIndex = selected ? 0 : -1;
  d.dataset.ri = String(idx);                      // an integer the page owns
  d.title = it.name;
  const av = el("span", "rail-av");
  av.append(sigil(it.name, "sm"));
  const txt = el("span", "rail-txt");
  txt.append(el("span", "rail-name", it.name));
  txt.append(el("span", "rail-what", it.what));
  if (it.kind === "hero" && it.live && it.hp != null && it.max != null && it.max > 0) {
    const tr = el("span", "rail-hp"); tr.setAttribute("aria-hidden", "true");
    const f = el("span", "rail-hpf");
    f.style.setProperty("--hp", Math.max(0.03, Math.min(1, it.hp / it.max)));   // CSSOM number only
    tr.append(f); txt.append(tr);
  }
  const right = el("span", "rail-num");
  if (it.live) { const dot = el("span", "live-dot"); dot.setAttribute("aria-hidden", "true"); right.append(dot); }
  if (it.num !== "" && it.num != null) {
    const n = el("span", "rail-n", it.num);
    right.append(n);
    if (it.numLab) right.append(el("span", "rail-nl", it.numLab));
  }
  if (it.live) right.append(el("span", "rail-live-sr", "live"));
  d.append(av, txt, right);
  return d;
}
function renderRail(p) {
  const box = $("railList");
  if (!box) return;
  const hadFocus = box.contains(document.activeElement);
  const focusKey = hadFocus && document.activeElement.dataset ? document.activeElement.dataset.ri : null;
  const prevFocus = focusKey != null && railItems[+focusKey] ? railItems[+focusKey] : null;
  const m = railBuild(p || {});
  const idleShown = m.idleH.slice(0, RAIL_IDLE_CAP);
  railItems = [].concat(m.bands, m.liveH, idleShown);
  const cur = railCurrent();
  railAutoPick = cur;
  box.replaceChildren();
  const group = (label, list, startIdx) => {
    if (!list.length) return;
    const g = el("div", "rail-group");
    g.setAttribute("role", "group");
    g.setAttribute("aria-label", label);
    g.append(el("span", "rail-h", label));
    list.forEach((it, i) => g.append(railItemEl(it, startIdx + i, cur === it)));
    box.append(g);
  };
  group(BAND_TEXT.title || "Bands in the scar", m.bands, 0);
  group("Heroes delving now", m.liveH, m.bands.length);
  group("Heroes in town", idleShown, m.bands.length + m.liveH.length);
  if (m.idleH.length > idleShown.length) {
    const more = el("button", "rail-more", "+" + (m.idleH.length - idleShown.length) + " more in Heroes");
    more.type = "button";
    more.addEventListener("click", () => setActiveTab("heroes"));
    box.append(more);
  }
  if (!railItems.length) box.append(el("p", "rail-empty", "Nobody is on the roll yet. When a hero enlists - or a band goes down into the scar - they appear here, live."));
  // exactly one item is in the tab order
  if (!box.querySelector('[tabindex="0"]')) { const f = box.querySelector(".rail-item"); if (f) f.tabIndex = 0; }
  const nl = $("nLive");
  const liveN = m.liveH.length + m.bands.length;
  if (nl) nl.textContent = liveN ? liveN : "";
  const cnt = $("railCount"); if (cnt) cnt.textContent = liveN ? liveN + " live" : "";
  if (prevFocus) {
    const again = railItems.findIndex((it) => it.kind === prevFocus.kind && it.key === prevFocus.key);
    if (again >= 0) { const e = box.querySelector('[data-ri="' + again + '"]'); if (e) { e.tabIndex = 0; try { e.focus({ preventScroll: true }); } catch (x) {} } }
  }
  try { renderStage(); } catch (e) { /* the stage must never break the rest of the page */ }
}
function railPick(idx) {
  const it = railItems[idx]; if (!it) return;
  railSel = { k: it.kind, n: it.key };
  const box = $("railList");
  if (box) for (const e of box.querySelectorAll(".rail-item")) {
    const on = e.dataset.ri === String(idx);
    e.setAttribute("aria-selected", on ? "true" : "false");
  }
  setActiveTab("watch");
  try { renderStage(); } catch (e) {}
  const st = $("stageScroll"); if (st) st.scrollTop = 0;
}
// ---- the stage: what the rail selected, with an info row beneath it the way Twitch puts the
// title, the streamer and the tags under the player. Reuses the sheet and band card the page
// already has; adds only layout and the "Follow" toggle (the existing pinned-hero setting).
function stageTag(text, cls) { return el("span", "sw-tag" + (cls ? " " + cls : ""), text); }
function stageInfo(it) {
  const info = el("div", "sw-info");
  const av = el("span", "sw-av"); av.append(sigil(it.name, "md"));
  const mid = el("div", "sw-infomid");
  const title = it.kind === "band"
    ? (it.floor != null ? "Delving on floor " + num(it.floor) : "Delving in the scar")
    : (it.live ? (it.floor != null ? "On floor " + num(it.floor) + (it.band ? " with " + it.band : "") : "Delving now") : "In town, between delves");
  mid.append(el("div", "sw-title", title));
  const who = el("div", "sw-who");
  who.append(el("span", "sw-whoname", it.name));
  if (it.kind === "hero" && it.h.title) who.append(el("span", "sw-whotitle", String(it.h.title)));
  mid.append(who);
  const tags = el("div", "sw-tags");
  if (it.kind === "band") {
    tags.append(stageTag(it.num + (it.num === 1 ? " delver" : " delvers")));
    if (it.floor != null) tags.append(stageTag("Floor " + num(it.floor)));
    const fl = it.party.members.filter((x) => x.status === "fallen").length;
    if (fl) tags.append(stageTag(fl + " fallen", "bad"));
  } else {
    const h = it.h;
    if (h.class) tags.append(stageTag(cap(h.class)));
    if (h.species) tags.append(stageTag(cap(h.species)));
    if (it.lv) tags.append(stageTag("Level " + num(it.lv)));
    if (h.rank) tags.append(stageTag(String(h.rank)));
    if (it.band) tags.append(stageTag(it.band, "inband"));
  }
  mid.append(tags);
  info.append(av, mid);
  if (it.kind === "hero") {
    const mine = isMyHero(it.h);
    const f = el("button", "sw-follow" + (mine ? " on" : ""), mine ? "Following" : "Follow");
    f.type = "button";
    f.setAttribute("aria-pressed", mine ? "true" : "false");
    f.title = mine ? "This is your pinned hero. Click to unpin." : "Pin this hero as yours - it floats to the top of Heroes.";
    f.addEventListener("click", () => { setMyHero(mine ? "" : nameOf(it.h)); renderStage(); });
    info.append(f);
  }
  return info;
}
function stagePlayer(it) {
  const pl = el("div", "sw-player" + (it.live ? " live" : ""));
  const art = el("div", "sw-art");
  art.append(it.kind === "hero" ? coat(it.name, "lg") : sigil(it.name, "md"));
  const mid = el("div", "sw-pmid");
  const badge = el("span", "sw-badge" + (it.live ? " live" : ""));
  if (it.live) badge.append(el("span", "live-dot"));
  badge.append(document.createTextNode(it.live ? "LIVE" : "IN TOWN"));
  mid.append(badge);
  if (it.live) {
    const f = it.floor;
    const big = el("div", "sw-depth");
    big.append(el("span", "sw-depth-k", it.kind === "band" ? "Delving on floor" : "On floor"), el("span", "sw-depth-n", f != null ? num(f) : "—"));
    mid.append(big);
  } else {
    mid.append(el("div", "sw-depth-k", "Not in the scar right now"));
    const deep = it.kind === "hero" ? pickNum(it.h.deepest) : null;
    if (deep != null && deep > 0) mid.append(el("div", "sw-depth-k", "Deepest so far: floor " + num(deep)));
  }
  if (it.kind === "hero" && it.hp != null) {
    const bar = hpBar(it.h); bar.classList.add("sw-hp"); mid.append(bar);
  }
  pl.append(art, mid);
  return pl;
}
function renderStage() {
  const box = $("watchBody");
  if (!box) return;
  box.replaceChildren();
  const it = railCurrent();
  if (!it) {
    const e = el("div", "sw-empty");
    e.append(el("h2", "sw-empty-h", "Nobody is delving right now"));
    e.append(el("p", null, "When a hero goes down into the scar, or a band does, they appear on the rail on the left and the stage fills with them. Until then, the Chronicle, the Boards and the rest are along the tabs above."));
    box.append(e);
    return;
  }
  box.append(stagePlayer(it), stageInfo(it));
  const sheet = el("div", "panel sw-sheet");
  if (it.kind === "hero") {
    sheet.append(heroSheet(it.h));
  } else {
    const btns = el("div", "sw-members");
    btns.append(el("p", "eyebrow", "Pick a delver to watch"));
    const row = el("div", "sw-memberrow");
    const heroByName = new Map(); railItems.forEach((x, i) => { if (x.kind === "hero") heroByName.set(x.key, i); });
    for (const m of it.party.members) {
      const idx = heroByName.get(String(m.name || "").toLowerCase());
      const b = el("button", "chip", m.name || "(no name)");
      b.type = "button";
      if (idx == null) { b.disabled = true; b.title = "No sheet published for this delver"; }
      else b.addEventListener("click", () => railPick(idx));
      row.append(b);
    }
    btns.append(row);
    sheet.append(btns, partyCard(it.party));
  }
  box.append(sheet);
}
(function wireRail() {
  const box = $("railList"), tog = $("railToggle");
  if (tog) tog.addEventListener("click", () => railSetMode((($("app") && $("app").getAttribute("data-rail")) === "min") ? "full" : "min"));
  railSetMode(railGetMode(), false);
  if (!box) return;
  box.addEventListener("click", (e) => {
    const t = e.target && e.target.closest ? e.target.closest(".rail-item") : null;
    if (!t || !box.contains(t)) return;
    railPick(+t.dataset.ri);
  });
  box.addEventListener("keydown", (e) => {
    const t = e.target && e.target.closest ? e.target.closest(".rail-item") : null;
    if (!t) return;
    const all = Array.from(box.querySelectorAll(".rail-item"));
    const i = all.indexOf(t);
    let j = -1;
    if (e.key === "Enter" || e.key === " ") { e.preventDefault(); railPick(+t.dataset.ri); return; }
    if (e.key === "ArrowDown" || e.key === "ArrowRight") j = Math.min(all.length - 1, i + 1);
    else if (e.key === "ArrowUp" || e.key === "ArrowLeft") j = Math.max(0, i - 1);
    else if (e.key === "Home") j = 0;
    else if (e.key === "End") j = all.length - 1;
    if (j < 0) return;
    e.preventDefault();
    all.forEach((x) => { x.tabIndex = -1; });
    all[j].tabIndex = 0; all[j].focus();
  });
})();

// ---- H32 pass 3: the guild chat column. The chat that used to be tab fourteen now sits beside the
// stage, always present (the H8 native chat, unchanged and still OPT-IN: nothing contacts Twitch until
// the viewer presses "Open the guild chat"). Collapsible to a thin strip on a wide screen; on a narrow
// one the column is hidden and a top-bar button opens it full-screen. Layout only: no snapshot value
// is involved; the only stored state is one whitelisted localStorage value (bellmire.chatcol.v1).
const CHATCOL_KEY = "bellmire.chatcol.v1";
const NARROW = window.matchMedia ? window.matchMedia("(max-width: 900px)") : { matches: false };
function chatColGetMode() { try { return localStorage.getItem(CHATCOL_KEY) === "min" ? "min" : "full"; } catch (e) { return "full"; } }
function chatColSet(mode, keep) {
  const app = $("app"); if (!app) return;
  app.setAttribute("data-chat", mode === "min" ? "min" : "full");
  const b = $("chatToggle");
  if (b) {
    b.setAttribute("aria-expanded", mode === "min" ? "false" : "true");
    b.setAttribute("aria-label", mode === "min" ? "Expand the chat column" : "Collapse the chat column");
    b.title = mode === "min" ? "Show the chat" : "Collapse the chat";
  }
  if (keep !== false) { try { localStorage.setItem(CHATCOL_KEY, mode === "min" ? "min" : "full"); } catch (e) {} }
}
function chatNarrowOpen(on) {
  const app = $("app"); if (!app) return;
  app.setAttribute("data-chatopen", on ? "1" : "0");
  const nb = $("chatNarrowBtn"); if (nb) nb.setAttribute("aria-expanded", on ? "true" : "false");
  const tg = $("chatToggle");
  if (tg && NARROW.matches) { tg.setAttribute("aria-label", on ? "Close the chat" : "Collapse the chat column"); tg.setAttribute("aria-expanded", on ? "true" : "false"); }
}
(function wireChatCol() {
  const tog = $("chatToggle"), nb = $("chatNarrowBtn");
  chatColSet(chatColGetMode(), false);
  chatNarrowOpen(false);
  if (tog) tog.addEventListener("click", () => {
    if (NARROW.matches) { chatNarrowOpen(false); if (nb) nb.focus(); return; }
    chatColSet((($("app") && $("app").getAttribute("data-chat")) === "min") ? "full" : "min");
  });
  if (nb) nb.addEventListener("click", () => { chatNarrowOpen(true); const f = $("chatLoad") && !$("chatLoad").classList.contains("hide") ? $("chatLoad") : $("chatInput"); if (f && f.focus) { try { f.focus(); } catch (e) {} } });
  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape" && NARROW.matches && $("app") && $("app").getAttribute("data-chatopen") === "1") { chatNarrowOpen(false); if (nb) nb.focus(); }
  });
  if (NARROW.addEventListener) NARROW.addEventListener("change", () => chatNarrowOpen(false));
})();

const TABS = ["watch","boards","state","map","heroes","bands","chronicle","dice","roll","fallen","lore","bestiary","shops","satchel","bank","daily","scout","craft","rally","notices","train","bets","retreat","errand","deeds","bounty","morality","dropbag","events","guild","prestige","shadow","shadowextras","ency","viewershop","starter","reputation","goldsinks","fishing","specialize","room","season","commands"];
const TAB_KEY = "bellmire.tab";
function cleanTab(s) { return ctrlStrip(s).slice(0, 25); }
function getStoredTab() {
  try { const v = cleanTab(localStorage.getItem(TAB_KEY) || ""); return TABS.indexOf(v) >= 0 ? v : ""; }
  catch (e) { return ""; }
}
function storeTab(id) {
  try { if (TABS.indexOf(id) >= 0) localStorage.setItem(TAB_KEY, id); } catch (e) {}
}
function setActiveTab(id) {
  if (TABS.indexOf(id) < 0) id = TABS[0];
  for (const t of TABS) {
    const tab = $("tab-" + t);
    const panel = $(t);
    const on = (t === id);
    if (tab) { tab.setAttribute("aria-selected", on ? "true" : "false"); tab.tabIndex = on ? 0 : -1; }
    if (panel) { if (on) panel.classList.add("active"); else panel.classList.remove("active"); }
  }
  storeTab(id);
  // H32 pass 5: keep the chosen tab inside the (horizontally scrolling) section bar
  const cur = $("tab-" + id);
  if (cur && cur.scrollIntoView) { try { cur.scrollIntoView({ block: "nearest", inline: "nearest" }); } catch (e) {} }
}
(function wireTabs() {
  const navEl = $("tabs");
  if (!navEl) return;
  navEl.addEventListener("click", (e) => {
    const b = e.target && e.target.closest ? e.target.closest("button[role='tab']") : null;
    if (!b || !navEl.contains(b)) return;
    e.preventDefault();
    const id = cleanTab(b.getAttribute("data-tab") || "");
    if (TABS.indexOf(id) >= 0) setActiveTab(id);
  });
  navEl.addEventListener("keydown", (e) => {
    const cur = e.target;
    if (!cur || cur.getAttribute == null || cur.getAttribute("role") !== "tab") return;
    const i = TABS.indexOf(cleanTab(cur.getAttribute("data-tab") || ""));
    if (i < 0) return;
    let j = -1;
    if (e.key === "ArrowRight" || e.key === "ArrowDown") j = (i + 1) % TABS.length;
    else if (e.key === "ArrowLeft" || e.key === "ArrowUp") j = (i - 1 + TABS.length) % TABS.length;
    else if (e.key === "Home") j = 0;
    else if (e.key === "End") j = TABS.length - 1;
    if (j < 0) return;
    e.preventDefault();
    setActiveTab(TABS[j]);
    const next = $("tab-" + TABS[j]);
    if (next) next.focus();
  });
  // ?open=1 opens the first hero's sheet; land on Heroes so the opened sheet is visible.
  // H21.4: "#moment-<n>" opens the Chronicle on a remembered line. n is an integer the PAGE
  // assigned to that line; it is only ever compared to the ids on rendered rows - never put
  // in a URL, src, href, selector or style - and the tab chosen is a constant from TABS.
  const momentFrom = () => { const m = /^moment-(\d{1,9})$/.exec(String(location.hash || "").replace(/^#/, "")); return m && +m[1] > 0 ? +m[1] : 0; };
  const mid = momentFrom();
  if (mid) chronFocusId = mid;
  const initial = (mid ? "chronicle" : "") || (heroLinkFrom() >= 0 ? "heroes" : "") || (params.get("open") ? "heroes" : "") || getStoredTab() || TABS[0];
  setActiveTab(initial);
  window.addEventListener("hashchange", () => {
    const n = momentFrom();
    if (!n) return;
    chronFocusId = n; setActiveTab("chronicle"); if (chronData) paintChronicle();
  });
})();

// ---------------------------------------------------------------- H25 night watch
// A long-session mode for a page left open beside the stream: a dimmed palette and an ambient
// layout (town strip, status line, Chronicle and Bands side by side; the finder, tabs, filters and
// footer fold away). It is ONE class on <html> (CSS does all the work) - no snapshot value is
// involved, nothing is fetched, and nothing about it touches the DOM the renderers build.
// The choice is per-browser: localStorage under a page-owned key, and the value read back is
// compared to a two-item whitelist before it decides anything (private windows throw: then the
// page simply starts in the full layout). ?watch=1 turns it on for a visit without storing it.
const WATCH_KEY = "bellmire.watch.v1";
const WATCH_LABEL = { on: "Back to the full page", off: "Night watch" };
const WATCH_HINT  = { on: "Dim and quiet: the town, the Chronicle and who is below.", off: "A dim, quiet page for a second screen." };
function getStoredWatch() {
  try { return ctrlStrip(localStorage.getItem(WATCH_KEY) || "").slice(0, 12) === "watch" ? "watch" : ""; }
  catch (e) { return ""; }
}
function applyWatch(on, keep) {
  const root = document.documentElement;
  root.classList.toggle("watch", !!on);
  const btn = $("watchBtn"), hint = $("watchHint");
  if (btn) btn.textContent = on ? WATCH_LABEL.on : WATCH_LABEL.off;
  if (hint) hint.textContent = on ? WATCH_HINT.on : WATCH_HINT.off;
  if (keep) { try { if (on) localStorage.setItem(WATCH_KEY, "watch"); else localStorage.removeItem(WATCH_KEY); } catch (e) {} }
}
(function wireWatch() {
  const btn = $("watchBtn");
  if (!btn) return;
  btn.addEventListener("click", () => applyWatch(!document.documentElement.classList.contains("watch"), true));
  applyWatch(params.get("watch") === "1" || getStoredWatch() === "watch", false);
})();

// ---------------------------------------------------------------- H22 the first minute
// A short welcome for someone who arrives mid-raid knowing nothing. The copy is static markup in
// index.html. The ONE live line is built here from the snapshot the page already holds: no new
// fetch, no new origin, no write path. Every value reaches the DOM through el()/textContent; the
// three doors carry a page-owned data-door id that is matched against TABS before it does anything.
// Honest by construction: it reads the same `last` / lastError / STALE_MIN the status line reads, so
// an empty, stale or failed snapshot says so here too instead of showing numbers as if they were live.
// Dismissal is per-browser: localStorage under a page-owned key, compared to a one-item whitelist.
const WELCOME_KEY = "bellmire.welcome.v1";
let welcomeP = null;       // the payload render() last drew (internal only)
let welcomeShow = true;
function getWelcomeSeen() {
  try { return ctrlStrip(localStorage.getItem(WELCOME_KEY) || "").slice(0, 8) === "seen" ? "seen" : ""; }
  catch (e) { return ""; }
}
function setWelcome(show, keep) {
  welcomeShow = !!show;
  const box = $("welcome"), btn = $("welcomeBtn");
  if (box) box.classList.toggle("hide", !welcomeShow);
  if (btn) btn.classList.toggle("hide", welcomeShow);
  if (keep) { try { if (!welcomeShow) localStorage.setItem(WELCOME_KEY, "seen"); } catch (e) {} }
}
function paintWelcome() {
  const box = $("welcomeLive");
  if (!box) return;
  box.replaceChildren();
  box.classList.remove("stale");
  if (!last) {
    box.classList.add("stale");
    box.append(el("p", null, lastError
      ? "The town's records are out of reach just now, so there are no live numbers here yet. The page asks again every minute."
      : "Bellmire has not reported in yet, so there are no live numbers to show. They appear here the moment the game is running."));
    return;
  }
  if (!welcomeP || typeof welcomeP !== "object") {     // the version gate refused the payload: say so, show no numbers
    box.classList.add("stale");
    box.append(el("p", null, "The town's latest report is in a format this page does not understand yet, so there are no live numbers here."));
    return;
  }
  const p = welcomeP;
  const t = p.town && typeof p.town === "object" ? p.town : {};
  const a = ago(last.updated_at);
  const age = a ? a.text : "at an unknown time";
  const stale = TEST === "stale" || !a || a.s > STALE_MIN * 60;
  const tiers = arr(LORE_FROZEN && LORE_FROZEN.growth_tiers && LORE_FROZEN.growth_tiers.tiers).filter((x) => x && typeof x === "object" && x.name);
  const lvl = t.level != null && t.level !== "" && Number.isFinite(+t.level) && tiers.length ? Math.max(1, Math.min(tiers.length, Math.floor(+t.level))) : 0;
  const bits = [];
  if (lvl) bits.push("The town stands at stage " + lvl + " of " + tiers.length + " - " + String(tiers[lvl - 1].name) + ".");
  const heroes = arr(p.heroes).filter((h) => h && typeof h === "object").length;
  const hasBands = p.parties != null || p.bands != null;
  const bands = hasBands ? normalizeParties(p.parties != null ? p.parties : p.bands) : [];
  const abroad = bands.reduce((n, b) => n + b.members.length, 0);
  if (heroes > 0) {
    let s = num(heroes) + (heroes === 1 ? " hero is" : " heroes are") + " on the roll";
    if (hasBands) s += abroad > 0 ? ", " + num(abroad) + " abroad in " + bands.length + (bands.length === 1 ? " band." : " bands.") : ", none abroad just now.";
    else s += ".";
    bits.push(s);
  } else if (Array.isArray(p.heroes)) bits.push("No hero has signed the guild post yet.");
  if (!bits.length) bits.push("The town has not sent its numbers yet.");
  let lead;
  if (lastError) { lead = "Couldn't reach the town just now; as of " + age + ":"; box.classList.add("stale"); }
  else if (stale) { lead = "As of " + age + " (the game is probably not running now):"; box.classList.add("stale"); }
  else lead = "Live, updated " + age + ":";
  const line = el("p", "wl-line");
  line.append(el("b", "wl-lead", lead + " "), el("span", null, bits.join(" ")));
  box.append(line);
  const first = chronEntries(p.chronicle)[0];
  if (first) box.append(el("p", "wl-last", "The latest word in the Chronicle: \u201c" + first.s.slice(0, 140) + (first.s.length > 140 ? "\u2026" : "") + "\u201d"));
}
(function wireWelcome() {
  const box = $("welcome");
  if (!box) return;
  box.addEventListener("click", (e) => {
    const b = e.target && e.target.closest ? e.target.closest("button[data-door]") : null;
    if (!b || !box.contains(b)) return;
    const id = cleanTab(b.getAttribute("data-door") || "");
    if (TABS.indexOf(id) < 0) return;
    setActiveTab(id);
    const tab = $("tab-" + id);
    if (tab) { try { tab.scrollIntoView({ block: "start" }); tab.focus({ preventScroll: true }); } catch (err) {} }
  });
  const d = $("welcomeDismiss");
  if (d) d.addEventListener("click", () => setWelcome(false, true));
  const r = $("welcomeBtn");
  if (r) r.addEventListener("click", () => setWelcome(true, false));
  setWelcome(params.get("welcome") === "1" || !getWelcomeSeen(), false);
})();

load();
setInterval(load, REFRESH_MS);
setInterval(showStatus, 15000);

// ---------------------------------------------------------------- test hooks
// Local only (?mock=...), harmless: they stand in for data the town has not
// published yet. The hostile name is deliberate - it must render as literal text.
// ?mock=lore: the hostile-name canary at the start of the crier list. The lore
// bundle is page-authored, but lore_lines.json CAN carry future viewer-shaped text,
// so this proves renderLore() escapes an attacker string before it reaches the DOM.
const LORE_FROZEN_MOCK = (function () {
  // shallow clone + splice in a hostile line; LORE_FROZEN itself is untouched.
  const c = Object.assign({}, LORE_FROZEN);
  c.town_life = Object.assign({}, LORE_FROZEN.town_life);
  c.town_life.crier = ["<img src=x onerror=alert(1)>"].concat(LORE_FROZEN.town_life.crier || []);
  c.lord_intros = Object.assign({}, LORE_FROZEN.lord_intros, {
    "<img src=x onerror=alert(1)>": "A hostile key must render as text in the lord list.",
  });
  return c;
})();

const MOCK_CHRONICLE = [
  { t: "death", s: "Grimhollow the Knight fell on floor 7, run through by a bone-knight.", at: new Date(Date.now() - 2 * 60000).toISOString() },
  { t: "fight", s: "<img src=x onerror=alert(1)> struck a cave troll for 14 and lived to say so.", at: new Date(Date.now() - 9 * 60000).toISOString() },
  { t: "loot", s: "A teal-dyed cloak and 230 gold came up out of the scar.", at: new Date(Date.now() - 24 * 60000).toISOString() },
  { t: "raid", s: "Bandits tested the west gate and were turned back by the watch.", at: new Date(Date.now() - 95 * 60000).toISOString() },
  { t: "town", s: "Bellmire reached town level 4; the treasury stands at 1,280 gold.", at: new Date(Date.now() - 3 * 3600000).toISOString() },
  { t: "delve", s: "Four delvers went down together and three came back up.", at: new Date(Date.now() - 5 * 3600000).toISOString() },
  { t: "lore", s: "The guild writes that the scar was a well before it was a wound.", at: new Date(Date.now() - 26 * 3600000).toISOString() },
  { t: "wat", s: "A kind the page has never heard of, which must still render.", at: new Date(Date.now() - 30 * 3600000).toISOString() },
  { t: "fight", s: "A stat line with no stamp at all.", at: "" },
];
// ?mock=roll: stand-in town rolls (the publisher sends no rolls yet). Exercises every
// tier, a cost-less entry, and - deliberately - the hostile name as the roller, which
// must render as literal text. The hostile entry is NOT the newest, so the die's
// announcement shows a safe name while the feed proves the escape on the hostile one.
const MOCK_ROLLS = [
  { n: 20, by: "Brum the Cooper", what: "Raise the watchtower on the west wall", tier: "crit", cost: "800 channel points",
    result: "A natural twenty — the tower is up in a day and the masons sing. The west wall has never been safer.", at: new Date(Date.now() - 1 * 60000).toISOString() },
  { n: 3, by: "<img src=x onerror=alert(1)>", what: "Lower the gate toll on outsiders", tier: "bad", cost: "500 bits",
    result: "It goes badly: smugglers slip in among the merchants and the treasury is lighter by morning.", at: new Date(Date.now() - 6 * 60000).toISOString() },
  { n: 11, by: "Sedge the Toll", what: "Call a harvest festival", tier: "mixed", cost: "300 channel points",
    result: "A mixed result — the ale flows and spirits lift, but three delvers are too merry to go down the next day.", at: new Date(Date.now() - 22 * 60000).toISOString() },
  { n: 1, by: "Cob Ashfoot", what: "Conscript the farmhands into the militia", tier: "fumble", cost: "650 bits",
    result: "A fumble. The recruits drill into each other, a hayrick catches fire, and the fields stand untended.", at: new Date(Date.now() - 55 * 60000).toISOString() },
  { n: 17, by: "The Weasel", what: "Bless the delvers before the descent", tier: "good",
    result: "It goes well: the party goes down under a good omen and all four come home whole.", at: new Date(Date.now() - 3 * 3600000).toISOString() },
];
// ?mock=bands: stand-in delving parties (the publisher sends no p.parties yet, D46).
// Exercises a healthy member, an injured member (hp/max -> real depletion), a member
// with hp but no max (flat vitality bar), a member with NO hp (name only, no bar), a
// burning member, a fallen member, and an UNKNOWN status (rendered as its own text).
// The hostile name is used as BOTH a band name and a member name - it must render as
// literal text, never execute.
const MOCK_PARTIES = [
  { name: "The Ford Wardens", floor: 7, members: [
    { name: "Brum the Cooper", hp: 34, max_hp: 40, status: "ok", class: "knight" },
    { name: "Sedge the Toll", hp: 9, max_hp: 44, status: "burning", class: "ranger" },
    { name: "<img src=x onerror=alert(1)>", hp: 0, max_hp: 38, status: "fallen", class: "mage" },
    { name: "Cob Ashfoot", hp: 21, status: "ok", class: "rogue" },
  ] },
  { name: "<img src=x onerror=alert(1)>", floor: 3, members: [
    { name: "The Weasel", hp: 12, max_hp: 26, status: "poisoned" },
    { name: "Maddock", status: "ok" },
  ] },
  { name: "Lone Delver", members: [
    { name: "Grey Pell", hp: 18, max_hp: 30, status: "ok", class: "cleric" },
  ] },
];
// ?mock=fallen: a rich memorial row, a hostile name carrying every field, a bare name-only
// row, and a row of odd types (nulls, NaN) - all must render cleanly, no "undefined".
// ?mock=sheets (H20): three sheets that must each read as finished - a fresh level-1 hero with
// almost nothing, a kitted veteran carrying every optional field, and a fallen hero - plus a
// hostile name that must render as literal text.
const MOCK_SHEET_HEROES = [
  { name: "Pip", class: "rogue", species: "human", level: 1, ac: 11, hp: 8, xp: 0, gold: 3, deepest: 0, kills: 0, delves: 0,
    gear: { main_hand: "rusty dagger", body: "rags" }, last_seen: new Date(Date.now() - 4000).toISOString(),
    events: [{ t: "town", s: "Pip signed the guild ledger.", at: new Date(Date.now() - 4000).toISOString() }] },
  { name: "Brum the Cooper", class: "knight", species: "dwarf", level: 9, rank: "Veteran", title: "the Bold", standing: 212,
    ac: 18, hp: 61, max_hp: 88, xp: 4200, xp_next: 5000, to_hit: 7, prof: 4, saves: "STR +7, CON +6", initiative: 1, speed: 25,
    stats: { str: 18, dex: 12, con: 16, int: 9, wis: 11, cha: 10 }, weapon: { name: "warhammer", dice: "1d10+4" }, armour: { name: "plate" },
    gear: { off_hand: "tower shield", head: "iron helm", hands: "gauntlets", feet: "greaves", ring: "Ring of the Ford" },
    worn: "a corgi, a crown", dye: "teal", gold: 540, oil: 2, potions: 3, kills: 140, deepest: 31, delves: 22, status: "delving",
    last_seen: new Date(Date.now() - 55 * 60000).toISOString(),
    events: [{ t: "delve", s: "Brum the Cooper led the Ford Wardens down to floor 7.", at: new Date(Date.now() - 600000).toISOString() },
             { t: "fight", s: "Brum the Cooper broke a bone-knight on floor 6.", at: new Date(Date.now() - 3600000).toISOString() }] },
  { name: "<img src=x onerror=alert(1)>", class: "mage", species: "elf", level: 4, ac: 12, hp: 14, max_hp: 22, xp: 900, gold: 12, kills: 9, deepest: 5, delves: 4,
    weapon: { name: "oak staff", dice: "1d6" }, last_seen: "<img src=x onerror=alert(1)>",
    events: [{ t: "loot", s: "<img src=x onerror=alert(1)> found a scar-touched gem.", at: new Date(Date.now() - 900000).toISOString() }] },
];
const MOCK_SHEET_FALLEN = [
  { name: "Grimhollow", class: "knight", species: "orc", level: 9, kills: 140, deepest: 31, killed_by: "a bone-knight", epitaph: "Went deepest. Came back once.", day: 12, title: "the Grim", weapon: { name: "greatsword" }, armour: { name: "mail" } },
];
const MOCK_SHEET_PARTIES = [{ name: "The Ford Wardens", floor: 7, members: [{ name: "Brum the Cooper", hp: 30, max_hp: 88, status: "burning", class: "knight" }, { name: "Pip", hp: 8, status: "ok" }] }];
const MOCK_SHEET_CHRON = [
  { t: "delve", s: "Brum the Cooper led the Ford Wardens down to floor 7.", at: new Date(Date.now() - 600000).toISOString() },
  { t: "fight", s: "Brum the Cooper broke a bone-knight on floor 6.", at: new Date(Date.now() - 3600000).toISOString() },
  { t: "death", s: "Grimhollow fell to a bone-knight on floor 31.", at: new Date(Date.now() - 7200000).toISOString() },
  { t: "loot", s: "<img src=x onerror=alert(1)> found a scar-touched gem.", at: new Date(Date.now() - 900000).toISOString() },
];
const MOCK_FALLEN = [
  { name: "Grimhollow", class: "knight", level: 9, kills: 140, deepest: 31, killed_by: "a bone-knight", epitaph: "Went deepest. Came back once.", day: 12, title: "the Bold", weapon: { name: "Warhammer" }, armour: "Chain shirt" },
  { name: "<img src=x onerror=alert(1)>", class: "mage", level: 4, kills: 1, deepest: 3, killed_by: "<b>a hostile</b>", epitaph: "<script>alert(1)</script>", day: 3, weapon: "oak staff", armour: { name: "<i>robe</i>" } },
  { name: "Wren" },
  { name: "Odd", class: null, level: "x", kills: NaN, deepest: null, killed_by: "", epitaph: "", weapon: null, armour: {} },
];
const MOCK_TOWN_CHRON = [
  { t: "raid", s: "<img src=x onerror=alert(1)> led a raid on the east gate; the watch held.", at: new Date(Date.now() - 40 * 60000).toISOString() },
  { t: "town", s: "Fire in Craft Row - a forge banked wrong, and the wind unkind.", at: new Date(Date.now() - 4 * 3600000).toISOString() },
  { t: "town", s: "Day 17 begins  -  48 souls, 1280 gold, Village (lvl 3, steady)", at: new Date(Date.now() - 4 * 3600000).toISOString() },
  { t: "town", s: "Bellmire grows into Village.  (town level 3)", at: new Date(Date.now() - 27 * 3600000).toISOString() },
  { t: "raid", s: "Bandits tested the west road; the caravans came through bled.", at: new Date(Date.now() - 52 * 3600000).toISOString() },
];
// ?mock=journal (H26): a D60-era payload - rows carry the town's `day`, and tagged rows carry `kind` and
// `who`. "The Cooper" / "Brum" never spell the roster name "Brum the Cooper", so only `who` finds them.
// Hostile strings sit in a `who` entry and in a `kind` value (the kind is not a bounded identifier, so
// it must be treated as untagged). ?mock=journal3 is the SAME rows with the new fields stripped - a v=3 payload.
const MOCK_JOURNAL = [
  { t: "death", s: "The Cooper fell on floor 7, run through by a bone-knight.", at: new Date(Date.now() - 4 * 60000).toISOString(), day: 41, kind: "death", who: ["Brum the Cooper"] },
  { t: "fight", s: "Brum's hammer rang true on floor 6.", at: new Date(Date.now() - 12 * 60000).toISOString(), day: 41, kind: "delve", who: ["Brum the Cooper"] },
  { t: "loot", s: "A teal-dyed cloak came up out of the scar.", at: new Date(Date.now() - 30 * 60000).toISOString(), day: 41, kind: "find", who: ["<img src=x onerror=alert(1)>"] },
  { t: "raid", s: "Bandits tested the west gate and were turned back.", at: new Date(Date.now() - 50 * 60000).toISOString(), day: 41, kind: "raid" },
  { t: "town", s: "A line the town sent with a malformed kind.", at: new Date(Date.now() - 70 * 60000).toISOString(), day: 41, kind: "<img src=x onerror=alert(1)>", who: [7, null, "Pip"] },
  { t: "town", s: "Day 40 begins - 48 souls, 1280 gold.", at: new Date(Date.now() - 20 * 3600000).toISOString(), day: 40, kind: "day" },
  { t: "town", s: "Pip signed the guild ledger, and Brum the Cooper stood witness.", at: new Date(Date.now() - 21 * 3600000).toISOString(), day: 40 },
  { t: "town", s: "Fire in Craft Row - a forge banked wrong.", at: new Date(Date.now() - 22 * 3600000).toISOString(), day: 40, kind: "disaster" },
  { t: "delve", s: "Four delvers went down together and three came back up.", at: new Date(Date.now() - 44 * 3600000).toISOString(), day: 39, kind: "delve", who: ["Pip", "Brum the Cooper"] },
  { t: "lore", s: "An old line with no day, no kind, no who.", at: new Date(Date.now() - 46 * 3600000).toISOString() },
];
function withMock(p) {
  const out = Object.assign({}, p);
  // H49: inject hostile day_phase and weather into every mock's town block so the tile
  // renderer is exercised with angle-bracket strings in every ?mock= mode.
  out.town = Object.assign({}, out.town, { day_phase: "<img src=x onerror=alert(1)>", weather: "<b>Stormy</b>" });
  if (MOCK === "chronicle") out.chronicle = MOCK_CHRONICLE;
  if (MOCK === "bags") {   // S162: corpse-run bags across floors, one open, hostile name on purpose
    out.bags = [
      { name: "<img src=x onerror=alert(1)>", floor: 4, gold: 212, potions: 2, oil: 1, owner_left_s: 1800, left_s: 5400, open: false },
      { name: "Brum the Cooper", floor: 4, gold: 0, potions: 0, oil: 0, owner_left_s: 0, left_s: 900, open: true },
      { name: "Pip", floor: 2, gold: 31, potions: 1, oil: 0, owner_left_s: 0, left_s: 3700, open: true }];
  }
  if (MOCK === "bestiary") {         // H19: one met lord with real numbers, rumours, hostile name
    out.chronicle = MOCK_BEAST_CHRON;
    out.bestiary = { hollow_king: { faced: 3, killed: 2, deepest: 7, standing: true },
      beadle: { mechanic: "It counts the party aloud and strikes whoever it counts last.", drops: ["Beadle's hat", "Beadle's ring"], killed: 41, deepest: 9, standing: true },
      cook: { mechanic: "<b>Hostile</b> mechanic text stays literal.", drops: ["<img src=x onerror=alert(1)>"], killed: 3 } };
    // System 41: one viewer's own record, one beast at every discovery tier (the viewer pins "Mockhero" to see it)
    out.heroes = arr(out.heroes).concat([{ name: "Mockhero", class: "knight", level: 5, beasts: {
      beadle: { faced: 9, survived: 6, killed: 5 }, cook: { faced: 4, survived: 2, killed: 1 }, bellman: { faced: 2, survived: 1, killed: 0 },
      almoner: { faced: 1, survived: 0, killed: 0 } } }]);
  }
  if (MOCK === "sheets") {            // H20: bare L1 hero, kitted veteran, a fallen hero; hostile strings throughout
    out.heroes = MOCK_SHEET_HEROES; out.fallen = MOCK_SHEET_FALLEN; out.parties = MOCK_SHEET_PARTIES; out.chronicle = MOCK_SHEET_CHRON;
  }
  if (MOCK === "journal" || MOCK === "journal3") {
    out.heroes = MOCK_SHEET_HEROES; out.fallen = MOCK_SHEET_FALLEN;
    out.chronicle = MOCK === "journal" ? MOCK_JOURNAL : MOCK_JOURNAL.map((r) => ({ t: r.t, s: r.s, at: r.at }));
    if (MOCK === "journal3") out.v = "3";
  }
  if (MOCK === "season" || MOCK === "season0" || MOCK === "season3") {   // H31: full season / empty season / a v3 payload with no age fields. Hostile strings on purpose
    const bad = "<img src=x onerror=alert(1)>";
    if (MOCK === "season0") { out.heroes = []; out.fallen = []; }
    else {
      out.town = Object.assign({}, out.town, { day: 20 });
      out.heroes = [
        { name: "Brum the Cooper", class: "knight", level: 9, deepest: 31, gold: 540, earned: 4100, born_day: 3 },
        { name: bad, class: "mage", level: 4, deepest: 12, gold: 90, earned: 700, days_alive: 11 },
        { name: "Pip", class: "rogue", level: 2, deepest: 5, gold: 15, earned: 60, born_day: 18 },
      ];
      out.fallen = [
        { name: "Grimhollow", class: "knight", level: 9, deepest: 31, kills: 140, killed_by: "a bone-knight", day: 12, born_day: 2, earned: 3000 },
        { name: "<b>Ash</b>", class: "<i>mage</i>", level: 6, deepest: 22, kills: 40, killed_by: bad, day: 9, age_days: 4, earned: 900 },
      ];
      if (MOCK === "season3") { for (const r of out.heroes.concat(out.fallen)) { delete r.earned; delete r.born_day; delete r.days_alive; delete r.age_days; } out.v = "3"; }
    }
  }
  if (MOCK === "roll") out.rolls = MOCK_ROLLS;
  if (MOCK === "ladder" || MOCK === "ladder0") {   // System 43: hostile names, a bad letter, a __proto__ key on purpose; pin "Mockhero" to see your own card
    const mkp = (a, b, c, d, e) => ({ solo_deepest: a, kills: b, minibosses: c, lords: d, gear: e });
    out.rank_feed = { v: 1, weights: { solo_deepest: 12, kills: 1, minibosses: 15, lords: 60, gear: 10 },
      ladder: [{ letter: "S", at: 1500 }, { letter: "A", at: 900 }, { letter: "B", at: 520 }, { letter: "C", at: 280 }, { letter: "D", at: 120 }, { letter: "E", at: 40 }, { letter: "F", at: 0 }, { letter: "<b>Z</b>", at: 5 }],
      counts: { S: 0, A: 1, B: 2, C: 3, D: 1, E: 0, F: 4 },
      by_key: MOCK === "ladder0" ? {} : {
        "Mockhero": { letter: "C", score: 331, parts: mkp(7, 40, 3, 1, 14), next: "B", need: 189, band: ["D", "C", "B"] },
        "<img src=x onerror=alert(1)>": { letter: "C", score: 300, parts: mkp(5, 60, 2, 1, 7), next: "B", need: 220, band: ["D", "C", "B"] },
        "Brum the Cooper": { letter: "C", score: 290, parts: mkp(5, 30, 2, 1, 7), next: "B", need: 230, band: ["D", "C", "B"] },
        "Bad Letter": { letter: "<script>", score: 99999, parts: {}, next: "", need: 0, band: [] } } };
    // An object literal "__proto__" key sets the prototype and is never an own key; defineProperty makes it a real own key, as JSON.parse does on the live path.
    if (MOCK === "ladder") Object.defineProperty(out.rank_feed.by_key, "__proto__", { value: { letter: "A", score: 940, parts: mkp(9, 100, 6, 4, 20), next: "S", need: 560, band: ["B", "A", "S"] }, enumerable: true, configurable: true, writable: true });
  }
  if (MOCK === "bands") out.parties = MOCK_PARTIES;
  if (MOCK === "v6") {   // v6: mana bars + a boss-fight chip; hostile strings on purpose (the bad miniboss key must be dropped, the bad name shown as text)
    const bad = "<img src=x onerror=alert(1)>";
    out.v = "6";
    out.heroes = [
      { name: "Ysolde", class: "mage", level: 7, hp: 30, max_hp: 44, mana: 18, mana_max: 40, deepest: 9, gold: 120 },
      { name: bad, class: "cleric", level: 4, hp: 22, mana: 0, mana_max: 25, deepest: 4, gold: 10 },
      { name: "Brum the Cooper", class: "knight", level: 9, hp: 80, max_hp: 80, mana: 0, mana_max: 0, deepest: 12, gold: 540 },
    ];
    out.parties = [
      { name: "The Salt Wolves", floor: 5, miniboss: "the_gaoler", miniboss_name: "Shacklemaw", members: [{ name: "Ysolde", class: "mage", hp: 30, max_hp: 44 }] },
      { name: bad + " Band", floor: 3, miniboss: bad, miniboss_name: bad, members: [{ name: "Brum the Cooper", class: "knight", hp: 80, max_hp: 80 }] },
      { name: "Quiet Band", floor: 2, miniboss: "", members: [] },
      { name: "Key-Only Band", floor: 4, miniboss: "the_gaoler", members: [] },   // key, no name: must show NO chip
    ];
  }
  if (MOCK === "fallen") out.fallen = MOCK_FALLEN;
  if (MOCK === "shops" || MOCK === "shops1") {   // H29: shelf states; every string below is hostile-ish on purpose
    const bad = "<img src=x onerror=alert(1)>";
    if (MOCK === "shops1") {
      out.shops = ["The Provisioner", "The Chandler", "The Blacksmith"].map((n) => ({ name: n, level: 1, sells_to: "common", stock: [{ name: "Loaf", cost: 2 }, { name: "Jug of Ale", cost: 5 }] }));
    } else {
      out.shops = [
        { name: "The Provisioner", level: 3, sells_to: "uncommon", stock: [{ name: "Loaf", cost: 2 }, { name: bad + " Ale", cost: 5, rarity: "common" }, { name: "Flask of Oil", cost: 6, qty: 4 }] },
        { name: bad + " Smithy", level: 2, sells_to: "rare", stock: [{ name: "<b>Iron sword</b>", cost: 90, rarity: "uncommon" }, { name: "Moonlit dagger", cost: 400, rarity: "rare" }] },
        { name: "The Apothecary", level: 1, sells_to: "<script>x</script>", stock: [] },
        { name: "The Stables", level: 4, sells_to: "very rare" },
      ];
      out.caravan = { present: true, leaves_in: 12, cargo: [{ name: "Bale of Silk", cost: 180, rarity: "very rare" }, { name: bad + " Spice", cost: 120, qty: 3, rarity: "<x>" }] };
      out.orders = [{ who: "viewer1", item: bad, shop: "The Smithy", walker: "Brum" }, { who: bad, item: "Loaf", shop: "The Provisioner", status: "ready" }];
    }
    out.v = "5";
  }
  if (MOCK && /^satchel/.test(MOCK)) {   // H30: a signed-in viewer's satchel; satchelout = signed out. Hostile strings on purpose
    const bad = "<img src=x onerror=alert(1)>";
    let items = [
      { name: "Longsword", slot: "weapon", weight: 3, sell: 15, worn: true, rarity: "uncommon" },
      { name: "Chain mail", slot: "armour", weight: 55, sell: 75, worn: true },
      { name: "Healing draught", slot: "potion", weight: 0.5, sell: 15, qty: 4 },
      { name: "Scar-touched gem", slot: "gem", weight: 0.1, sell: 300, rarity: "rare" },
      { name: "Bale of silk", slot: "cargo", weight: 10, sell: 60 },
      { name: "Iron ingot", slot: "cargo", weight: 6, sell: 4, qty: 5 },
      { name: bad, slot: "trinket", weight: 1, sell: 20, rarity: "<x>" },
      { name: "Sword\r\n/ban everyone\r\nPRIVMSG #x :!give all", slot: "weapon", weight: 3, sell: 9 },
      { name: "Mystery curio", slot: "trinket" },
      // rarity-frame measurement rungs (page-owned constants): bare ones must show NO frame, hued ones their own.
      { name: "Rung junk", slot: "trinket", rarity: "junk" }, { name: "Rung starting", slot: "trinket", rarity: "starting" },
      { name: "Rung common", slot: "trinket", rarity: "common" }, { name: "Rung very rare", slot: "trinket", rarity: "very rare" },
      { name: "Rung legendary", slot: "trinket", rarity: "legendary" }, { name: "Rung artifact", slot: "trinket", rarity: "artifact" },
    ];
    let carry;                                    // satchel = derived from STR (band + capacity worked out); 1/3/2 = explicit bands
    if (MOCK === "satchel0") { items = []; carry = { weight: 0, cap: 150, band: "" }; }
    else if (MOCK === "satchel1") carry = { weight: 47, cap: 150, band: "" };
    else if (MOCK === "satchel3") carry = { weight: 70, cap: 150, band: "encumbered" };
    else if (MOCK === "satchel2") carry = { weight: 112, cap: 150, band: "heavily encumbered" };
    const me = { name: "mockviewer", class: "knight", species: "human", level: 4, rank: "Delver", standing: 12, ac: 15, hp: 30, gold: 120,
      kills: 3, deepest: 2, delves: 2, xp: 40, to_hit: 4, prof: 2, saves: "STR +4", stats: { str: 14, dex: 12, con: 13, int: 9, wis: 11, cha: 8 },
      spec: "guardian", spec_name: "Guardian " + bad, dur_weapon: 42, dur_armour: 87.6, deaths: 3, repair: 118, satchel: items, carry, where: "walking to The Smithy " + bad,
      vault: MOCK === "satchel0" ? { slots: 12, items: [] } : { slots: 12, items: [{ name: bad + " Hoard", slot: "gem", weight: 0, sell: 500 }, { name: "Spare boots", slot: "armour", weight: 4, sell: 12 }] } };
    out.heroes = [me].concat(arr(p.heroes));
    out.orders = [{ who: "mockviewer", item: bad + " Helm", shop: "The Smithy", walker: "mockviewer" }, { who: "someone-else", item: "Loaf", shop: "The Provisioner" }];
    out.v = "5";
  }
  if (MOCK === "special-tiers") {    // H50: special buildings tier cards with hostile injection
    out.town = Object.assign({}, out.town, {
      level: out.town && out.town.level ? out.town.level : 6,
      special_tiers: { stables: { tiers: [
        { name: '<img src=x onerror=alert(1)> Stables', crier: "test<script>crier", plaque: "test&plaque",
          see: "<b>hostile</b> see text" },
        { name: "Watch Stables", crier: "tier 2", plaque: "t2" },
        { name: "Great Stables", crier: "tier 3", plaque: "t3" }
      ]}, guild: { tiers: [
        { name: "Guild", crier: "g1", plaque: "p1" },
        { name: "Guildhall", crier: "g2", plaque: "p2" },
        { name: "Grand Guild", crier: "g3", plaque: "p3" }
      ]}, bathhouse: { tiers: [
        { name: "Bath", crier: "b1", plaque: "p1" },
        { name: "Baths", crier: "b2", plaque: "p2" },
        { name: "Grand Baths", crier: "b3", plaque: "p3" }
      ]}, mage_tower: { tiers: [
        { name: "Tower", crier: "m1", plaque: "p1" },
        { name: "Ward Tower", crier: "m2", plaque: "p2" },
        { name: "Spire", crier: "m3", plaque: "p3" }
      ]} }
    });
  }
  if (MOCK === "weather-life") {    // H51: weather life flavour with hostile injection
    out.town = Object.assign({}, out.town, {
      level: out.town && out.town.level ? out.town.level : 6,
      weather: "<img src=x onerror=alert(1)>",
      weather_life: { onset: { "<img src=x onerror=alert(1)>": { "2": ["hostile onset <script>alert(1)</script>"] },
        rain: { "2": ["Rain on hostile <b>shingles</b>."] } },
        ambient: { rain: { "2": ["Hostile <script>ambient</script> rain line."] } } }
    });
  }
  if (MOCK === "town-tiers") {      // H41: per-building tiers, published by S204 (mock exercises hostile strings and invalid tiers)
    out.town = Object.assign({}, p.town, {
      name: "Bellmire", level: 6, souls: 48, day: 17, treasury: 1280, renown: 64, raids_turned: 5, score: 120, next_level_at: 300,
      tiers: [
        { id: "wall", name: "The Wall", tier: 2, tier_max: 3 }, { id: "well", name: "The Well", tier: 3, tier_max: 3 },
        { id: "market", name: "Market Square", tier: 1, tier_max: 3 }, { id: "hall", name: "The Hall", tier: 0, tier_max: 3 },
        { id: "x", name: "<img src=x onerror=alert(1)> Granary", tier: 1, tier_max: 3 },
        { id: "bad", name: "Bad tier", tier: 99 }, { id: "neg", name: "Negative", tier: -1 }, { name: "", tier: 2 }, 7, null,
        { kind: "street_works", id: "bridge", name: "Bridge", tier: 2, tier_max: 3, crier: "The bridge spans the river!", mesh: "" },
        { kind: "market_works", id: "scales", name: "Market Scales", tier: 1, tier_max: 3, crier: "Scales set and ready!", mesh: "" },
        { kind: "harbour_works", id: "crane", name: "The Crane", tier: 2, tier_max: 3, crier: "Two men can lift what ten could not carry.", mesh: "" },
        { kind: "harbour_works", id: "chandlery", name: "The Chandler's", tier: 2, tier_max: 3, crier: "Outfitted here.", mesh: "" },
        { kind: "harbour_works", id: "wharf", name: "The Landing", tier: 1, tier_max: 3, crier: "Tie fast.", mesh: "" },
        { kind: "harbour_works", id: "boathouse", name: "The Lean-To", tier: 1, tier_max: 3, crier: "Keep dry.", mesh: "" },
        { kind: "commons_works", id: "stocks", name: "The Stocks", tier: 2, tier_max: 3, crier: "Justice is public.", mesh: "" },
        { kind: "commons_works", id: "watering_trough", name: "The Trough", tier: 2, tier_max: 3, crier: "Drink deep.", mesh: "" },
        { kind: "commons_works", id: "notice_board", name: "The Board", tier: 1, tier_max: 3, crier: "Read it yourself.", mesh: "" },
        { kind: "commons_works", id: "wash_house", name: "The Wash Pool", tier: 2, tier_max: 3, crier: "Scrub or soak.", mesh: "" },
      ],
      works_upgrades: [
        { family: "street_works", feature: "bridge", to: 2, crier: "<img src=x onerror=alert(1)> bridge upgrade", plaque: "<b>hostile</b> plaque" },
        { family: "craft_works", feature: "forge", to: 3, crier: "The forge has been rebuilt.", plaque: "Reforged." },
        { family: "<img src=x>", feature: "<script>alert(1)</script>", crier: "bad family", plaque: "bad" },
      ],
    });
  }
  if (MOCK === "town") {            // H18: a town with every new field, hostile strings included
    out.town = Object.assign({}, p.town, {
      name: "<img src=x onerror=alert(1)>", level: 3, souls: 48, day: 17, treasury: 1280, renown: 64,
      raids_turned: 5, score: 120, next_level_at: 300,
      buildings: ["The Well", { name: "<img src=x onerror=alert(1)> Forge", built: true, does: "<b>hostile</b> text that must stay text" },
                  { name: "Watchtower", built: false }, { name: "" }, 7, null],
    });
    out.chronicle = MOCK_CHRONICLE.concat(MOCK_TOWN_CHRON);
  }
  if (MOCK === "crowd") {
    const classes = ["knight", "rogue", "mage", "ranger"], species = ["dwarf", "human", "elf", "orc"];
    const weapons = ["sword", "oak staff", "shortbow", "warhammer"];
    const dyes = ["teal", "gold", "red", "purple"], titles = ["the Bold", "Scarbane", "the Quick", "Emberkin"];
    const made = [];
    // 200 heroes: H3's DONE line asks for "?mock=crowd 200 fast", and 40 never
    // exercised the HERO_PAGE=60 paging. 200 does (4 pages), and the boards rank it.
    for (let i = 0; i < 200; i++) {
      made.push({
        name: i === 0 ? "<img src=x onerror=alert(1)>" : "Hero" + String(i).padStart(2, "0"),
        class: classes[i % 4], species: species[i % 4], level: 1 + (i % 9), rank: "Delver",
        standing: (i * 37) % 300, ac: 12 + (i % 6), hp: 20 + i, gold: (i * 53) % 900,
        kills: (i * 7) % 60, deepest: i % 13, delves: i % 11, xp: i * 10, to_hit: 4, prof: 2,
        saves: "STR +4", stats: { str: 10 + (i % 8), dex: 12, con: 13, int: 9, wis: 11, cha: 8 },
        weapon: { name: weapons[i % 4], dice: "1d8", sell: 30 + (i % 20) }, armour: { name: "mail", sell: i % 4 === 0 ? 45 : undefined },
        // a few heroes carry the forward-compatible fields, to exercise the real
        // HP/XP bars, the dye swatch and a title (the publisher can add these any time)
        max_hp: i % 3 === 0 ? 40 + i * 2 : undefined,
        xp_next: i % 2 === 0 ? 100 + i * 5 : undefined,
        worn: i % 5 === 0 ? "a corgi, a crown" : "",
        dye: i % 4 === 0 ? dyes[(i / 4) % 4 | 0] : undefined,
        title: i % 6 === 0 ? titles[(i / 6) % 4 | 0] : "",
        satchel: i < 3 ? [
          { name: i === 0 ? "<img src=x onerror=alert(1)>" : "Moonlit dagger", qty: 1, sell: 120, kind: "weapon" },
          { name: "Healing draught", qty: 2, sell: 15, kind: "potion" },
          { name: "Scar-touched gem", sell: 300, kind: "gem" },
          { name: "A curio of no fixed worth", kind: "trinket" },
        ] : undefined,
        oil: i % 4, potions: i % 3, brews: "",
      });
    }
    made[3].gold = made[4].gold = 777;
    out.heroes = made.concat(arr(p.heroes));
    out.fallen = [{ name: "Grimhollow", class: "knight", level: 9, kills: 140, deepest: 31, killed_by: "a bone-knight", epitaph: "Went deepest. Came back once.", day: 12 }].concat(arr(p.fallen));
    out.chronicle = MOCK_CHRONICLE;   // so ?mock=crowd exercises the feed too
  }
  return out;
}


// ---------------------------------------------------------------- H13 tabs
// A no-scroll layout: the existing <nav>'s anchors become tab buttons that
// show one section at a time, so a viewer does not scroll one page end to
// end. Purely a layout rework (docs/WORK_PLAN H13) - NO new data, NO new
// fetch, NO CSP change, NO snapshot string reaches the DOM through this
// code. Every id below is a page-owned constant taken from the nav we
// author ourselves; a saved choice from localStorage is validated against
// that same whitelist before use and is NEVER used as a URL, selector or
// innerHTML. Reduced-motion is honoured because no transitions are added.
function setUpTabs() {
  const navEl = document.querySelector("nav");
  if (!navEl) return;
  const anchors = Array.from(navEl.querySelectorAll('a[href^="#"]'));
  if (!anchors.length) return;

  // Whitelist built from THIS page's own nav + sections; nothing else is ever
  // a candidate tab. A href whose body is not a plain id, or whose target is
  // not an actual <section>, is dropped.
  const TABS = [];
  for (const a of anchors) {
    const id = String(a.getAttribute("href") || "").replace(/^#/, "");
    if (!id || !/^[a-zA-Z][a-zA-Z0-9_-]{0,24}$/.test(id)) continue;
    const panel = document.getElementById(id);
    if (!panel || panel.tagName !== "SECTION") continue;
    TABS.push({ id, anchor: a, panel });
  }
  if (!TABS.length) return;

  const wrap = document.querySelector(".wrap");
  if (wrap) wrap.setAttribute("data-tabbed", "1");

  navEl.setAttribute("role", "tablist");
  TABS.forEach(({ id, anchor, panel }, i) => {
    anchor.setAttribute("role", "tab");
    anchor.setAttribute("aria-controls", id);
    anchor.setAttribute("id", "tab-" + id);
    anchor.setAttribute("tabindex", i === 0 ? "0" : "-1");
    anchor.setAttribute("aria-selected", "false");
    panel.setAttribute("role", "tabpanel");
    panel.setAttribute("aria-labelledby", "tab-" + id);
    panel.setAttribute("tabindex", "-1");
  });

  const TAB_KEY = "bellmire.tab";
  function readSaved() {
    try {
      const raw = localStorage.getItem(TAB_KEY) || "";
      // Control-strip + 25-cap (same shape as cleanName, see MY_HERO). The
      // cleaned value is only ever COMPARED to the whitelist - we never pass
      // it to querySelector, document.getElementById, a URL, or innerHTML.
      const clean = ctrlStrip(raw).slice(0, 25);
      for (const t of TABS) if (t.id === clean) return t.id;
    } catch (e) {}
    return "";
  }
  function writeSaved(id) {
    try { localStorage.setItem(TAB_KEY, String(id).slice(0, 25)); } catch (e) {}
  }

  function show(id, opts) {
    const save = !opts || opts.save !== false;
    const focusPanel = !!(opts && opts.focusPanel);
    const found = TABS.find(t => t.id === id);
    const chosen = found || TABS[0];
    for (const t of TABS) {
      const on = (t.id === chosen.id);
      t.anchor.setAttribute("aria-selected", on ? "true" : "false");
      t.anchor.setAttribute("tabindex", on ? "0" : "-1");
      if (on) t.panel.classList.remove("tab-hidden");
      else t.panel.classList.add("tab-hidden");
    }
    if (save) writeSaved(chosen.id);
    // H17: on a phone the tab strip scrolls sideways - keep the lit tab in view
    // (set scrollLeft directly so the page itself never scrolls sideways).
    try {
      const a = chosen.anchor;
      if (navEl.scrollWidth > navEl.clientWidth) {
        navEl.scrollLeft = Math.max(0, a.offsetLeft - (navEl.clientWidth - a.offsetWidth) / 2);
      }
    } catch (e) {}
    if (focusPanel) {
      try { chosen.panel.focus({ preventScroll: true }); } catch (e) { try { chosen.panel.focus(); } catch (e2) {} }
    }
    // Keep the sticky nav visible at the top after a switch - avoids the
    // phone-view surprise where a tab change leaves you scrolled mid-page.
    try { window.scrollTo({ top: 0, behavior: "auto" }); } catch (e) {}
  }

  navEl.addEventListener("click", (ev) => {
    const a = ev.target && ev.target.closest ? ev.target.closest('a[role="tab"]') : null;
    if (!a || !navEl.contains(a)) return;
    const id = String(a.getAttribute("aria-controls") || "");
    if (!TABS.find(t => t.id === id)) return;
    ev.preventDefault();
    show(id);
    try { history.replaceState(null, "", "#" + id); } catch (e) {}
    try { a.focus(); } catch (e) {}
  });

  navEl.addEventListener("keydown", (ev) => {
    const a = ev.target && ev.target.closest ? ev.target.closest('a[role="tab"]') : null;
    if (!a) return;
    const idx = TABS.findIndex(t => t.anchor === a);
    if (idx < 0) return;
    let to = -1;
    const k = ev.key;
    if (k === "ArrowRight" || k === "ArrowDown") to = (idx + 1) % TABS.length;
    else if (k === "ArrowLeft" || k === "ArrowUp") to = (idx - 1 + TABS.length) % TABS.length;
    else if (k === "Home") to = 0;
    else if (k === "End") to = TABS.length - 1;
    else if (k === "Enter" || k === " ") { ev.preventDefault(); show(TABS[idx].id); try { TABS[idx].anchor.focus(); } catch (e) {} return; }
    if (to >= 0) {
      ev.preventDefault();
      show(TABS[to].id);
      try { TABS[to].anchor.focus(); } catch (e) {}
    }
  });

  // H76: bilateral fade – toggle .nav-scrolled when the tab strip is scrolled
  try {
    navEl.addEventListener("scroll", function() {
      navEl.classList.toggle("nav-scrolled", navEl.scrollLeft > 8);
    }, { passive: true });
  } catch (e) {}

  // Starting tab: URL hash wins (so a shared link still works), then the saved
  // choice, then the first tab. The hash and saved values are BOTH validated
  // against the whitelist above before anything is shown.
  const hashId = String((location.hash || "").replace(/^#/, ""));
  const hashMatch = TABS.find(t => t.id === hashId);
  const start = hashMatch ? hashMatch.id : (readSaved() || TABS[0].id);
  show(start, { save: !!hashMatch });

  window.addEventListener("hashchange", () => {
    const id = String((location.hash || "").replace(/^#/, ""));
    if (TABS.find(t => t.id === id)) show(id);
  });
}
setUpTabs();

// ---------------------------------------------------------------- H24 the finder
// One search field that looks across everything this page already holds in memory:
// living heroes, the fallen, bands, the Bestiary's lords and remembered Chronicle
// lines. PAGE-LOCAL ONLY: no fetch, no new origin, no write path. Every result row is
// built with el() (textContent) - a hero called <img src=x onerror=alert(1)> shows as
// text. A result addresses its target by an INTEGER index/id the page owns (data-fi,
// data-bi, #moment-n); no snapshot string is ever put in a URL, selector, src, href or
// style. It never captures keys while the viewer is typing in another field.
const FIND_MIN = 2, FIND_PER = 6, FIND_MAX = 24;
const FIND_KIND = { hero: "Hero", fallen: "Fallen", band: "Band", lord: "Lord", moment: "Moment" };
let finderRes = [], finderSel = -1;
function finderPayload() { return last ? (MOCK ? withMock(last.payload) : last.payload) : null; }
function finderQuery() { const i = $("finderInput"); return i ? ctrlStrip(i.value).slice(0, 60).trim().toLowerCase() : ""; }
function finderRank(text, q) {
  const t = String(text).toLowerCase();
  const at = t.indexOf(q);
  if (at < 0) return -1;
  if (at === 0) return 0;
  return /[^a-z0-9]/.test(t.charAt(at - 1)) ? 1 : 2;
}
function finderSearch(q) {
  const p = finderPayload();
  const groups = { hero: [], fallen: [], band: [], lord: [], moment: [] };
  const add = (g, r, rank) => { r.g = g; r.rank = rank; groups[g].push(r); };
  if (p && typeof p === "object") {
    arr(p.heroes).forEach((h, i) => {
      const n = nameOf(h); const k = n ? finderRank(n, q) : -1; if (k < 0) return;
      const lvl = Number.isFinite(+h.level) && +h.level > 0 ? "level " + num(h.level) : "";
      add("hero", { text: n, sub: [h.class ? cap(String(h.class)) : "", lvl].filter(Boolean).join(", "), i }, k);
    });
    arr(p.fallen).forEach((f, i) => {
      if (f == null || typeof f !== "object") return;
      const n = nameOf(f); const k = n ? finderRank(n, q) : -1; if (k < 0) return;
      add("fallen", { text: n, sub: f.killed_by ? "taken by " + String(f.killed_by) : "in The Fallen", i }, k);
    });
    normalizeParties(p.parties != null ? p.parties : p.bands).forEach((b, i) => {
      const k = b.name ? finderRank(b.name, q) : -1;
      if (k >= 0) add("band", { text: b.name, sub: "a band in the scar", i }, k);
      for (const m of b.members) {
        const mk = m.name ? finderRank(m.name, q) : -1;
        if (mk >= 0) add("band", { text: m.name, sub: "delving with " + (b.name || "a band"), i }, mk);
      }
    });
  }
  try {
    beastBook().forEach((b, i) => {
      if (b.kind === "deep" && !beastTierFor(b, p, chronMem)) return;   // an undiscovered beast's name is not searchable
      let k = finderRank(b.name, q);
      for (const t of arr(b.terms)) { const kk = finderRank(t, q); if (kk >= 0 && (k < 0 || kk < k)) k = kk; }
      if (k >= 0) add("lord", { text: b.name, sub: BEAST_KINDS[b.kind] || "", i }, k);
    });
  } catch (e) { /* the book must never break the finder */ }
  chronMemEnsure();
  for (const r of chronMem) {
    if (!r || !r.n || typeof r.s !== "string") continue;
    const k = finderRank(r.s, q); if (k < 0) continue;
    const a2 = r.at ? ago(r.at) : null;
    add("moment", { text: r.s.length > 120 ? r.s.slice(0, 117) + "\u2026" : r.s, sub: a2 ? a2.text : "remembered", n: r.n | 0, ts: histTs(r) }, k);
  }
  const out = [];
  for (const g of ["hero", "fallen", "band", "lord", "moment"]) {
    groups[g].sort((x, y) => x.rank - y.rank || (g === "moment" ? y.ts - x.ts : 0));
    for (const r of groups[g].slice(0, FIND_PER)) out.push(r);
  }
  // best match first across every group (a name that STARTS with the query beats a word buried in a line);
  // the sort is stable, so ties keep the hero > fallen > band > lord > moment order
  out.sort((x, y) => x.rank - y.rank);
  return out.slice(0, FIND_MAX);
}
function finderOpenState(on) {
  const panel = $("finderPanel"), inp = $("finderInput");
  if (panel) panel.classList.toggle("hide", !on);
  if (inp) { inp.setAttribute("aria-expanded", on ? "true" : "false"); if (!on) inp.removeAttribute("aria-activedescendant"); }
}
function finderSelect(i) {
  const rows = $("finderList").children;
  if (!rows.length) { finderSel = -1; return; }
  finderSel = (i + rows.length) % rows.length;
  for (let j = 0; j < rows.length; j++) rows[j].setAttribute("aria-selected", j === finderSel ? "true" : "false");
  $("finderInput").setAttribute("aria-activedescendant", rows[finderSel].id);
  try { rows[finderSel].scrollIntoView({ block: "nearest" }); } catch (e) {}
}
function finderPaint() {
  const box = $("finderList"), note = $("finderNote");
  if (!box || !note) return;
  box.replaceChildren(); finderSel = -1; finderRes = [];
  const q = finderQuery();
  if (q.length < FIND_MIN) { note.textContent = ""; finderOpenState(false); return; }
  finderRes = finderSearch(q);
  finderOpenState(true);
  if (!finderRes.length) {
    const nothing = !finderPayload();
    note.className = "finder-note finder-none";
    note.textContent = nothing
      ? "The town has not reported yet, so there is nothing here to search."
      : "Nothing this page has seen matches \u201c" + q + "\u201d. The finder searches only what is in this browser: the town as last reported and about two days of remembered Chronicle. A name it has never seen cannot be found here.";
    return;
  }
  note.className = "finder-note";
  note.textContent = finderRes.length + (finderRes.length === 1 ? " place" : " places") + " to go. Up and down to choose, Enter to open, Escape to close.";
  finderRes.forEach((r, i) => {
    const li = el("li", "finder-row finder-" + r.g);
    li.id = "finder-opt-" + i;
    li.setAttribute("role", "option"); li.setAttribute("aria-selected", "false");
    li.append(el("span", "fkind", FIND_KIND[r.g]), el("span", "ftext", r.text));
    if (r.sub) li.append(el("span", "fsub", r.sub));
    li.addEventListener("mousedown", (ev) => ev.preventDefault());      // keep focus in the field
    li.addEventListener("click", () => finderOpen(r));
    box.append(li);
  });
  finderSelect(0);
}
function finderLand(node) {
  if (!node) return;
  node.classList.add("finder-hit");
  node.setAttribute("tabindex", "-1");
  const calm = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  try { node.scrollIntoView({ block: "center", behavior: calm ? "auto" : "smooth" }); } catch (e) {}
  try { node.focus({ preventScroll: true }); } catch (e) {}
  setTimeout(() => node.classList.remove("finder-hit"), 3200);
}
function finderOpen(r) {
  const p = finderPayload();
  const inp = $("finderInput");
  finderOpenState(false);
  if (inp) inp.value = "";
  if (!r || !p) return;
  if (r.g === "hero") {
    heroFilter = r.text; heroShown = HERO_PAGE;
    const f = $("find"); if (f) f.value = r.text;
    renderHeroes(arr(p.heroes));
    setActiveTab("heroes");
    const card = [...$("heroList").querySelectorAll("details.hero")].find((d) => (d.querySelector(".hname") || {}).textContent === r.text);
    if (card) { card.open = true; finderLand(card); }
  } else if (r.g === "fallen") {
    setActiveTab("fallen");
    finderLand($("fallenList").querySelector('[data-fi="' + (r.i | 0) + '"]'));
  } else if (r.g === "band") {
    setActiveTab("bands");
    finderLand($("bandList").querySelector('[data-bi="' + (r.i | 0) + '"]'));
  } else if (r.g === "lord") {
    beastFilter = "all";
    try { renderBestiary(p); } catch (e) {}
    setActiveTab("bestiary");
    finderLand($("bestiaryBody").querySelector('[data-bi="' + (r.i | 0) + '"]'));
  } else if (r.g === "moment") {
    chronFocusId = r.n | 0;
    setActiveTab("chronicle");
    paintChronicle();
    try { history.replaceState(null, "", "#moment-" + (r.n | 0)); } catch (e) {}
  }
}
(function setUpFinder() {
  const inp = $("finderInput"), panel = $("finderPanel");
  if (!inp || !panel) return;
  inp.addEventListener("input", finderPaint);
  inp.addEventListener("focus", () => { if (finderQuery().length >= FIND_MIN) finderPaint(); });
  inp.addEventListener("keydown", (ev) => {
    const open = !panel.classList.contains("hide");
    if (ev.key === "ArrowDown") { ev.preventDefault(); if (!open) finderPaint(); else finderSelect(finderSel + 1); }
    else if (ev.key === "ArrowUp") { ev.preventDefault(); if (open) finderSelect(finderSel - 1); }
    else if (ev.key === "Enter") { if (open && finderRes[finderSel]) { ev.preventDefault(); finderOpen(finderRes[finderSel]); } }
    else if (ev.key === "Escape") { ev.preventDefault(); if (open) finderOpenState(false); else { inp.value = ""; inp.blur(); } }
  });
  document.addEventListener("click", (ev) => { if (!ev.target || !ev.target.closest || !ev.target.closest("#finder")) finderOpenState(false); });
  // "/" jumps to the field - but never while the viewer is typing somewhere else (the guild chat above all)
  document.addEventListener("keydown", (ev) => {
    if (ev.key !== "/" || ev.ctrlKey || ev.metaKey || ev.altKey || ev.defaultPrevented) return;
    const t = ev.target, tag = t && t.tagName ? t.tagName : "";
    if (tag === "INPUT" || tag === "TEXTAREA" || tag === "SELECT" || (t && t.isContentEditable)) return;
    ev.preventDefault(); inp.focus();
  });
})();

// ---------------------------------------------------------------- H32 pass 5: keyboard
// Twitch-style shortcuts, only while the viewer is not typing: "[" folds the rail, "]" folds the
// chat column, "g" jumps to the rail (then Up/Down/Enter as usual). Page-local, no data.
(function wireShortcuts() {
  document.addEventListener("keydown", (ev) => {
    if (ev.ctrlKey || ev.metaKey || ev.altKey || ev.defaultPrevented) return;
    if (ev.key !== "[" && ev.key !== "]" && ev.key !== "g") return;
    const t = ev.target, tag = t && t.tagName ? t.tagName : "";
    if (tag === "INPUT" || tag === "TEXTAREA" || tag === "SELECT" || (t && t.isContentEditable)) return;
    const app = $("app"); if (!app) return;
    if (ev.key === "[") { if (NARROW.matches) return; railSetMode(railGetMode() === "min" ? "full" : "min"); ev.preventDefault(); }
    else if (ev.key === "]") {
      if (NARROW.matches) { chatNarrowOpen(app.getAttribute("data-chatopen") !== "1"); }
      else chatColSet(app.getAttribute("data-chat") === "min" ? "full" : "min");
      ev.preventDefault();
    } else {
      const r = $("railList"), f = r && (r.querySelector('[tabindex="0"]') || r.querySelector('[role="option"]'));
      if (f) { try { f.focus(); } catch (e) {} ev.preventDefault(); }
    }
  });
})();

// ===========================================================================
// Suggestion Box (supervisor directive, 25 Nov 2026).
// POSTs to Supabase's suggestions table via the REST API with the same
// publishable key the snapshot uses. Anonymous INSERT is allowed by RLS;
// no SELECT/UPDATE/DELETE. Client-side: 60-second cooldown between sends,
// body length 10-2000, category required. No new CSP origin needed.
// ===========================================================================
(function () {
  var form = document.getElementById("suggestForm");
  if (!form) return;
  var catEl  = document.getElementById("sugCat");
  var bodyEl = document.getElementById("sugBody");
  var userEl = document.getElementById("sugUser");
  var btn    = document.getElementById("sugSend");
  var stat   = document.getElementById("sugStatus");
  var URL_SUG = "https://paaukwaffaamazgrndbv.supabase.co/rest/v1/suggestions";
  var cooldown = false;

  function setStatus(msg, ok) {
    stat.textContent = msg;
    stat.className = "suggest-status " + (ok ? "ok" : "err");
  }

  btn.addEventListener("click", async function () {
    if (cooldown) { setStatus("Please wait a minute between submissions.", false); return; }
    var cat  = catEl.value;
    var body = bodyEl.value.trim();
    var user = userEl.value.trim();
    if (!cat) { setStatus("Pick a category.", false); catEl.focus(); return; }
    if (body.length < 10) { setStatus("Description needs at least 10 characters.", false); bodyEl.focus(); return; }
    if (body.length > 2000) { setStatus("Description is too long (2000 max).", false); bodyEl.focus(); return; }

    btn.disabled = true;
    setStatus("Sending…", true);
    try {
      var res = await fetch(URL_SUG, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          apikey: KEY,
          Authorization: "Bearer " + KEY,
          Prefer: "return=minimal"
        },
        body: JSON.stringify({ category: cat, body: body, username: user || "" })
      });
      if (!res.ok) throw new Error("server " + res.status);
      setStatus("Sent! Thank you — Mr. E will see this.", true);
      bodyEl.value = "";
      catEl.value = "";
      userEl.value = "";
      cooldown = true;
      setTimeout(function () { cooldown = false; btn.disabled = false; }, 60000);
    } catch (e) {
      setStatus("Could not send — try again in a moment.", false);
      btn.disabled = false;
    }
  });
})();

// ===========================================================================
// H33 - THE ROOM AT THE INN (sup-nov27-2340). The hub is the primary interface:
// a viewer signs in with Twitch THROUGH SUPABASE AUTH (PKCE, no SDK, no new
// script origin, no CSP change: the redirect is a navigation and the token
// exchange goes to the supabase origin connect-src already allows), sees their
// own hero, and files REQUESTS into the hub_actions queue that the game engine
// polls. SECURITY, in addition to every invariant at the top of this file:
//   - only the publishable key and the viewer's OWN session ever reach this file;
//   - RLS is the authority (docs/HUB_SECURITY.md "H33"): this page never decides
//     whose rows a viewer may touch, the database policy does;
//   - an action is a REQUEST. The page shows queued / done / refused ONLY from the
//     status column the engine writes, and never claims an outcome itself;
//   - every string from the session, the snapshot or the queue (login, display
//     name, engine messages, args) reaches the DOM through el() only. The token
//     is never rendered, logged or put in a URL.
// ===========================================================================
(function roomAtTheInn() {
  const ORIGIN = "https://paaukwaffaamazgrndbv.supabase.co";
  const AUTH = ORIGIN + "/auth/v1", REST = ORIGIN + "/rest/v1";
  const SKEY = "bellmire.auth", VKEY = "bellmire.pkce", POLL_MS = 10000, SEND_GAP_MS = 4000;
  const QUEUE_CAP = 20;   // (the poll asks for 30 rows so 20 waiting ones can actually be seen; the list shows 15) mirrors the live insert policy (count of own queued rows < 20); RLS is still the authority
  const root = $("roomBody"), stat = $("roomStatus");
  if (!root) return;

  // The kinds a viewer may file. Page-owned whitelist: the engine validates again and may refuse.
  // Mirrors the 13 management commands + party named in the chat bot's B213b audit.
  // Page-owned enums: a viewer PICKS these instead of typing them, so a typo can never become a refused request.
  // The engine still validates (hub_actions.gd COUNTERS / respec); these are choices, not authority.
  const COUNTERS = ["forge", "armoury", "brew", "repair", "oil"];
  const CALLINGS = ["knight", "warden", "barbarian", "rogue", "duelist", "ranger", "mage", "sage", "cleric", "paladin", "necromancer", "monk", "druid", "warlock", "bard"];
  // !paths on the hub: the two roads each calling may take at SPEC_AT, mirroring Roster.SPECS (scripts/roster.gd) by
  // stem + display name. A page-owned lookup keyed by the viewer's own class; the engine still validates and may refuse.
  const SPEC_AT = 10;
  const PATHS = Object.assign(Object.create(null), {
    knight: [["guardian", "Guardian"], ["crusader", "Crusader"]], warden: [["bastion", "Bastion"], ["reaver", "Reaver"]],
    barbarian: [["berserker", "Berserker"], ["chieftain", "Chieftain"]], rogue: [["shadow", "Shadow"], ["tracker", "Tracker"]],
    duelist: [["blademaster", "Blademaster"], ["swashbuckler", "Swashbuckler"]], ranger: [["sharpshooter", "Sharpshooter"], ["strider", "Strider"]],
    mage: [["evoker", "Evoker"], ["abjurer", "Abjurer"]], sage: [["healer", "Healer"], ["battlemage", "Battlemage"]],
    cleric: [["templar", "Templar"], ["hospitaller", "Hospitaller"]], paladin: [["oathkeeper", "Oathkeeper"], ["avenger", "Avenger"]],
    necromancer: [["deathcaller", "Deathcaller"], ["bonewright", "Bonewright"]], monk: [["ironfist", "Ironfist"], ["stillwater", "Stillwater"]],
    druid: [["wildheart", "Wildheart"], ["grovekeeper", "Grovekeeper"]], warlock: [["hexblade", "Hexblade"], ["pactbinder", "Pactbinder"]],
    bard: [["skald", "Skald"], ["loremaster", "Loremaster"]],
  });
  // H94: action text wiring. Content text from hub_action_text in LORE_FROZEN (C-327).
  // Security: el()-only DOM throughout. cleanName().trim().slice() on all content text.
  // Defensive typeof checks on every ACT_TEXT property; hardcoded fallback for each.
  const ACT_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_action_text && typeof LORE_FROZEN.hub_action_text === "object") ? LORE_FROZEN.hub_action_text : {};
  const ACT_KINDS = (ACT_TEXT.kinds && typeof ACT_TEXT.kinds === "object") ? ACT_TEXT.kinds : {};
  const ACT_STATUS = (ACT_TEXT.status && typeof ACT_TEXT.status === "object") ? ACT_TEXT.status : {};
  const ACT_GROUPS = (ACT_TEXT.groups && typeof ACT_TEXT.groups === "object") ? ACT_TEXT.groups : {};
  const ACT_BUTTONS = (ACT_TEXT.buttons && typeof ACT_TEXT.buttons === "object") ? ACT_TEXT.buttons : {};
  const ACT_CONFIRM = (ACT_TEXT.confirm_prompt && typeof ACT_TEXT.confirm_prompt === "object") ? ACT_TEXT.confirm_prompt : {};
  const ACT_ROWS = (ACT_TEXT.rows && typeof ACT_TEXT.rows === "object") ? ACT_TEXT.rows : {};
  const ACT_ERRORS = (ACT_TEXT.errors && typeof ACT_TEXT.errors === "object") ? ACT_TEXT.errors : {};
  const actLabel = (k, fb) => { const o = ACT_KINDS[k]; return o && typeof o.label === "string" ? cleanName(o.label).trim().slice(0, 60) : fb; };
  const actGroup = (g) => typeof ACT_GROUPS[g] === "string" ? cleanName(ACT_GROUPS[g]).trim().slice(0, 20) : g;
  const ACTIONS = [
    { kind: "wear",        group: actGroup("Gear"),   label: actLabel("wear", "Wear / swap an item"),    args: [["item", "Item name"]] },
    { kind: "dye",         group: actGroup("Gear"),   label: actLabel("dye", "Dye an item"),             args: [["item", "Item name"], ["colour", "Colour"]] },
    // "sell" is deliberately NOT offered: the engine refuses it in words ("Selling from the inn is not open yet",
    // hub_actions.gd), so a viewer would only ever be handed a refusal. The schema still allows the kind; restore the
    // row here when the engine grows a sell verb.
    { kind: "buy",         group: actGroup("Shop"),   label: actLabel("buy", "Buy at a counter"),        args: [["counter", "Counter", COUNTERS], ["item", "Item name"]] },
    { kind: "respec",      group: actGroup("Hero"),   label: actLabel("respec", "Respec (change calling)"), args: [["calling", "New calling", CALLINGS]] },
    { kind: "reroll",      group: actGroup("Hero"),   label: actLabel("reroll", "Reroll"),               args: [] },
    { kind: "specialize",  group: actGroup("Hero"),   label: actLabel("specialize", "Specialize (once, for good)"), args: [["path", "Path"]], confirm: true },
    { kind: "party_invite",group: actGroup("Party"),  label: actLabel("party_invite", "Invite to your party"), args: [["who", "Viewer name"]] },
    { kind: "party_join",  group: actGroup("Party"),  label: actLabel("party_join", "Join a party"),     args: [["who", "Leader's name"]] },
    { kind: "party_leave", group: actGroup("Party"),  label: actLabel("party_leave", "Leave your party"), args: [] },
    { kind: "enlist",      group: actGroup("Hero"),   label: actLabel("enlist", "Enlist (raise a hero)"), args: [] },
    { kind: "quest_accept",group: actGroup("Quests"), label: actLabel("quest_accept", "Accept a quest from the board"), args: [["quest", "Quest name"]] },
    { kind: "bank_deposit", group: actGroup("Bank"),  label: actLabel("bank_deposit", "Deposit gold"),     args: [["amount", "Amount"]] },
    { kind: "bank_withdraw",group: actGroup("Bank"),  label: actLabel("bank_withdraw", "Withdraw gold"),   args: [["amount", "Amount"]] },
    { kind: "room_rent",    group: actGroup("Inn"),   label: actLabel("room_rent", "Rent a room"),          args: [] },
    { kind: "room_store",   group: actGroup("Inn"),   label: actLabel("room_store", "Store an item"),       args: [["item", "Item name"]] },
    { kind: "room_take",    group: actGroup("Inn"),   label: actLabel("room_take", "Take from chest"),      args: [["item", "Item name"]] },
    { kind: "room_upgrade", group: actGroup("Inn"),   label: actLabel("room_upgrade", "Upgrade your room"), args: [], confirm: true },
    { kind: "errand_accept", group: actGroup("Jobs"), label: actLabel("errand_accept", "Take a town job"), args: [["errand", "Job name"]] },
    { kind: "rally_join",   group: actGroup("Rally"), label: actLabel("rally_join", "Join the rally"),    args: [] },
    { kind: "rally_leave",  group: actGroup("Rally"), label: actLabel("rally_leave", "Leave the rally"),  args: [] },
  ];
  const STATUS_TXT = { queued: typeof ACT_STATUS.queued === "string" ? cleanName(ACT_STATUS.queued).trim().slice(0, 40) : "Waiting for the town", done: typeof ACT_STATUS.done === "string" ? cleanName(ACT_STATUS.done).trim().slice(0, 20) : "Done", refused: typeof ACT_STATUS.refused === "string" ? cleanName(ACT_STATUS.refused).trim().slice(0, 20) : "Refused", expired: typeof ACT_STATUS.expired === "string" ? cleanName(ACT_STATUS.expired).trim().slice(0, 20) : "Expired" };
  let session = null, authOn = null, desk = "unknown", pollT = 0, lastSend = 0, rows = [], busy = false;
  let partyNode = null, partyOpen = true, statAnchor = null;   // the Party card is built once per sign-in (so typing survives the poll); statAnchor = the button whose answer the status line sits under
  let questLogNode = null, questLogOpen = true;   // H89: quest log viewer — built once, refreshed every poll

  const say = (m, bad) => {
    stat.textContent = m || ""; stat.className = "chatstatus" + (bad ? " bad" : "");
    // "nearest" moves the page only when the line is partly off-screen (a very short window), never when it already shows.
    if (m) { try { stat.scrollIntoView({ block: "nearest" }); } catch (e) {} }
  };
  const clean = (s, n) => ctrlStrip(s).slice(0, n || 60);

  // ---- session store (per-viewer convenience; wrapped, may be unavailable)
  function loadSession() { try { const s = JSON.parse(localStorage.getItem(SKEY) || "null"); return s && s.access_token && s.refresh_token ? s : null; } catch (e) { return null; } }
  function saveSession(s) { session = s; try { if (s) localStorage.setItem(SKEY, JSON.stringify(s)); else localStorage.removeItem(SKEY); } catch (e) {} }
  const nowS = () => Math.floor(Date.now() / 1000);
  function adopt(j) {
    if (!j || typeof j.access_token !== "string" || typeof j.refresh_token !== "string") throw new Error("no session");
    saveSession({ access_token: j.access_token, refresh_token: j.refresh_token, expires_at: nowS() + (+j.expires_in || 3600), user: j.user || (session && session.user) || null });
  }
  async function authCall(path, body) {
    const ctl = new AbortController(), t = setTimeout(() => ctl.abort(), TIMEOUT_MS);
    try {
      const r = await fetch(AUTH + path, { method: "POST", headers: { "Content-Type": "application/json", apikey: AUTH_KEY }, body: JSON.stringify(body), signal: ctl.signal });
      if (!r.ok) throw new Error("sign-in server " + r.status);
      return await r.json();
    } finally { clearTimeout(t); }
  }
  async function token() {
    if (!session) return "";
    if (session.expires_at - nowS() > 60) return session.access_token;
    try { adopt(await authCall("/token?grant_type=refresh_token", { refresh_token: session.refresh_token })); return session.access_token; }
    catch (e) {
      // Only a server REFUSAL of the refresh token ends the session. A dropped connection or timeout keeps it,
      // so a network blip never signs a viewer out; the next call simply tries the refresh again.
      if (/^sign-in server 4\d\d$/.test(String(e && e.message))) saveSession(null);
      return "";
    }
  }

  // ---- PKCE
  const b64u = (buf) => btoa(String.fromCharCode.apply(null, new Uint8Array(buf))).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
  async function login() {
    try {
      const v = b64u(crypto.getRandomValues(new Uint8Array(48)));
      const ch = b64u(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(v)));
      try { sessionStorage.setItem(VKEY, v); } catch (e) { say("This browser will not let the page remember a sign-in step (private window?). Try a normal window.", true); return; }
      const back = location.origin + location.pathname;
      location.assign(AUTH + "/authorize?provider=twitch&flow_type=pkce&code_challenge=" + ch + "&code_challenge_method=s256&redirect_to=" + encodeURIComponent(back));
    } catch (e) { say("Could not start sign-in in this browser.", true); }
  }
  async function finishLogin() {
    const q = new URLSearchParams(location.search), code = q.get("code"), err = q.get("error_description");
    if (!code && !err) return;
    for (const k of ["code", "error", "error_code", "error_description"]) q.delete(k);
    try { history.replaceState(null, "", location.pathname + (q.toString() ? "?" + q.toString() : "") + location.hash); } catch (e) {}
    setActiveTab("room");
    if (err) { say("Sign-in was not completed: " + clean(err, 120), true); return; }
    let v = ""; try { v = sessionStorage.getItem(VKEY) || ""; sessionStorage.removeItem(VKEY); } catch (e) {}
    if (!v) { say("That sign-in link was not started from this browser. Press the sign-in button again.", true); return; }
    try { adopt(await authCall("/token?grant_type=pkce", { auth_code: clean(code, 200), code_verifier: v })); say("Signed in."); }
    catch (e) { say("Sign-in did not finish (" + clean(e.message, 60) + "). Press the button to try again.", true); }
  }
  async function logout() {
    const t = session && session.access_token; saveSession(null); rows = []; clearInterval(pollT); pollT = 0;
    if (t) { try { await fetch(AUTH + "/logout", { method: "POST", headers: { apikey: AUTH_KEY, Authorization: "Bearer " + t } }); } catch (e) {} }
    paint();
  }
  async function probeAuth() {
    try {
      const r = await fetch(AUTH + "/settings", { headers: { apikey: AUTH_KEY } });
      const j = r.ok ? await r.json() : null;
      authOn = j && j.external ? !!j.external.twitch : false;
    } catch (e) { authOn = null; }
  }

  // ---- identity: display only. The engine and RLS key on the verified Twitch id, never this string.
  function who() {
    const u = session && session.user, m = (u && u.user_metadata) || {};
    return clean(m.preferred_username || m.user_name || m.name || m.full_name || "viewer", 40);
  }
  const myHeroRow = () => {
    const w = who().toLowerCase(), hs = arr(last && last.payload && last.payload.heroes);
    return hs.find((h) => h && nameOf(h).toLowerCase() === w) || null;
  };

  // ---- the order desk (hub_actions)
  async function rest(path, opt) {
    const t = await token(); if (!t) throw new Error("signed out");
    const ctl = new AbortController(), tm = setTimeout(() => ctl.abort(), TIMEOUT_MS);
    try { return await fetch(REST + path, Object.assign({ signal: ctl.signal }, opt, { headers: Object.assign({ apikey: AUTH_KEY, Authorization: "Bearer " + t, "Content-Type": "application/json" }, opt && opt.headers) })); }
    finally { clearTimeout(tm); }
  }
  async function pull() {
    if (!session) return;
    try {
      const r = await rest("/hub_actions?select=id,kind,args,status,result,created_at&order=created_at.desc&limit=30");
      if (r.status === 404 || r.status === 400) { desk = "closed"; rows = []; }
      else if (r.status === 401) { saveSession(null); }
      else if (!r.ok) { desk = "error"; }
      else { const j = await r.json(); rows = Array.isArray(j) ? j : []; desk = "open"; }
    } catch (e) { if (desk !== "closed") desk = "error"; }
    paint();
  }
  async function send(a, vals) {
    if (busy) return;
    if (Date.now() - lastSend < SEND_GAP_MS) { say(typeof ACT_TEXT.wait_a_moment === "string" ? cleanName(ACT_TEXT.wait_a_moment).trim().slice(0, 60) : "One moment between requests.", true); return; }
    // The live policy (hub_actions_insert_own) refuses a 21st waiting request. Say so in words instead of "server 403".
    if (rows.filter((r) => r && r.status === "queued").length >= QUEUE_CAP) { say((typeof ACT_TEXT.queue_full === "string" ? cleanName(ACT_TEXT.queue_full).trim().slice(0, 120) : "You have {n} requests waiting for the town. Let some finish first.").replace("{n}", String(QUEUE_CAP)), true); return; }
    const args = {};
    for (const [k] of a.args) { const v = clean(vals[k], 60); if (!v) { say("Fill in every box first.", true); return; } args[k] = v; }
    busy = true; lastSend = Date.now(); say(typeof ACT_BUTTONS.sending === "string" ? cleanName(ACT_BUTTONS.sending).trim().slice(0, 40) : "Sending your request…");
    let filed = false;
    try {
      const r = await rest("/hub_actions", { method: "POST", headers: { Prefer: "return=minimal" }, body: JSON.stringify({ kind: a.kind, args, viewer_login: who() }) });
      if (!r.ok) throw new Error(r.status === 404 ? "closed" : r.status === 403 ? "refused" : "server " + r.status);
      say(typeof ACT_TEXT.sent === "string" ? cleanName(ACT_TEXT.sent).trim().slice(0, 120) : "Request filed.");
      filed = true;
      pull();
    } catch (e) { say(e.message === "closed" ? (typeof ACT_TEXT.game_off === "string" ? cleanName(ACT_TEXT.game_off).trim().slice(0, 80) : "The order desk is not open yet.") : e.message === "refused" ? (typeof ACT_ERRORS.denied === "string" ? cleanName(ACT_ERRORS.denied).trim().slice(0, 80) : "The inn would not take that request.") : (typeof ACT_ERRORS.unknown === "string" ? cleanName(ACT_ERRORS.unknown).trim().slice(0, 80) : "Could not file that request."), true); }
    finally { busy = false; }
    return filed;
  }
  // The Satchel tab's Wear button files through the queue when this viewer has a hub session and the desk is open.
  // It only ever files kind "wear" with a name already stripped by satArg; the engine and RLS still decide.
  satQueueWear = (name) => {
    if (!session || desk !== "open" || !name) return false;
    const a = ACTIONS.find((x) => x.kind === "wear"); if (!a) return false;
    send(a, { item: name }).then((ok) => {
      if (ok) satSay(ACT_KINDS.wear && typeof ACT_KINDS.wear.queued === "string" ? cleanName(ACT_KINDS.wear.queued).trim().slice(0, 120) : "Wear request filed.", "ok");
      else satSay(clean(stat.textContent, 160) || "The inn did not take that request.", "warn");
    });
    return true;
  };
  // H82: quest accept from the quest board (Town tab). Same pattern as satQueueWear:
  // the quest board calls this; it files the request; the engine and RLS decide.
  questQueueAccept = (questName) => {
    if (!session || desk !== "open" || !questName) return false;
    const a = ACTIONS.find((x) => x.kind === "quest_accept"); if (!a) return false;
    send(a, { quest: questName }).then((ok) => {
      if (ok) say(ACT_KINDS.quest_accept && typeof ACT_KINDS.quest_accept.queued === "string" ? cleanName(ACT_KINDS.quest_accept.queued).trim().slice(0, 120) : "Quest request filed.");
    });
    return true;
  };
  // H82: enlist from the hero card (when no hero exists). Files the request; the engine decides.
  hubQueueEnlist = () => {
    if (!session || desk !== "open") return false;
    const a = ACTIONS.find((x) => x.kind === "enlist"); if (!a) return false;
    send(a, {}).then((ok) => {
      if (ok) say(ACT_KINDS.enlist && typeof ACT_KINDS.enlist.queued === "string" ? cleanName(ACT_KINDS.enlist.queued).trim().slice(0, 120) : "Enlist request filed.");
    });
    return true;
  };
  // H110: errand accept from the Jobs panel. Files an errand_accept request.
  errandQueueAccept = (errandName) => {
    if (!session || desk !== "open" || !errandName) return false;
    const a = ACTIONS.find((x) => x.kind === "errand_accept"); if (!a) return false;
    send(a, { errand: errandName }).then((ok) => {
      if (ok) say(ACT_KINDS.errand_accept && typeof ACT_KINDS.errand_accept.queued === "string" ? cleanName(ACT_KINDS.errand_accept.queued).trim().slice(0, 120) : "Job request filed.");
    });
    return true;
  };
  // H142: rally join / leave from the Rally panel. Arg-less fire-and-forget.
  hubRallyJoin = () => {
    if (!session || desk !== "open") return false;
    const a = ACTIONS.find((x) => x.kind === "rally_join"); if (!a) return false;
    send(a, {}).then((ok) => {
      if (ok) rallySay(ACT_KINDS.rally_join && typeof ACT_KINDS.rally_join.queued === "string" ? cleanName(ACT_KINDS.rally_join.queued).trim().slice(0, 120) : "Rally request filed.");
    });
    return true;
  };
  hubRallyLeave = () => {
    if (!session || desk !== "open") return false;
    const a = ACTIONS.find((x) => x.kind === "rally_leave"); if (!a) return false;
    send(a, {}).then((ok) => {
      if (ok) rallySay(ACT_KINDS.rally_leave && typeof ACT_KINDS.rally_leave.queued === "string" ? cleanName(ACT_KINDS.rally_leave.queued).trim().slice(0, 120) : "Leave request filed.");
    });
    return true;
  };

  // ---- painting. Everything below builds nodes with el(); nothing is markup.
  const arguments_opts = (a, k) => { const d = a.args.find((x) => x[0] === k); return d && Array.isArray(d[2]) ? d[2] : null; };
  function actionForm() {
    const f = el("form", "room-form"); f.setAttribute("aria-label", typeof ACT_TEXT.title === "string" ? cleanName(ACT_TEXT.title).trim().slice(0, 40) : "File a request with the inn");
    const sel = el("select", "suggest-input suggest-select"); sel.id = "roomKind"; sel.setAttribute("aria-label", "What do you want done");
    let g = "", og = null;
    ACTIONS.forEach((a, i) => { if (a.group !== g) { g = a.group; og = el("optgroup"); og.label = g; sel.append(og); } const o = el("option", "", a.label); o.value = String(i); og.append(o); });
    const slot = el("div", "room-args");
    const inputs = {};
    let drawnCls = "";   // the class the path picker was drawn for (specialize only)
    const myPaths = () => { const h = myHeroRow(), c = h ? String(h.class || "").toLowerCase() : ""; return { cls: c, list: PATHS[c] || null }; };
    const draw = () => {
      slot.replaceChildren(); for (const k in inputs) delete inputs[k];
      const a = ACTIONS[+sel.value] || ACTIONS[0];
      a.args.forEach(([k, lab]) => {
        const opts = arguments_opts(a, k);
        const l = el("label", "sat-lab", lab + " "); let i;
        const mp = a.kind === "specialize" && k === "path" ? myPaths() : null;
        if (mp) drawnCls = mp.cls;
        if (mp && mp.list) {
          // your own calling's two roads, by display name; the value is the stem the engine matches. Free text stays the fallback.
          i = el("select", "suggest-input suggest-select"); mp.list.forEach(([stem, nm]) => { const op = el("option", "", nm); op.value = stem; i.append(op); });
          const h = myHeroRow(), lv = h ? pickNum(h.level) : 0;
          slot.append(el("p", "note", "Roads open at level " + SPEC_AT + (lv && lv < SPEC_AT ? " (you are level " + lv + ")" : "") + ", and the choice is for good."));
        } else if (opts) { i = el("select", "suggest-input suggest-select"); opts.forEach((o) => { const op = el("option", "", o); op.value = o; i.append(op); }); }
        else { i = el("input", "suggest-input"); i.type = "text"; i.maxLength = 60; i.autocomplete = "off"; }
        i.setAttribute("aria-label", lab);
        inputs[k] = i; l.append(i); slot.append(l);
        // wear / dye: the item box is bound to ONE persistent datalist of THIS viewer's own satchel names
        // (a suggestion, not a rule - the engine still decides). Names are snapshot strings: option.value, never markup.
        if (k === "item" && (a.kind === "wear" || a.kind === "dye")) i.setAttribute("list", "roomItems");
      });
    };
    const dl = el("datalist"); dl.id = "roomItems";
    f.refreshItems = () => {
      const h = myHeroRow(), names = [];
      if (h) for (const r of satchelRows(h)) { const n = clean(r.name, 60); if (n && names.indexOf(n) < 0) names.push(n); }
      const a0 = ACTIONS[+sel.value]; if (a0 && a0.kind === "specialize" && myPaths().cls !== drawnCls) draw();   // class arrived or changed (snapshot / respec)
      dl.replaceChildren();
      names.slice(0, 40).forEach((n) => { const o = el("option"); o.value = n; dl.append(o); });
    };
    // a satchel row's Wear / Dye button pre-fills the form (still a request; the viewer presses File request)
    f.fill = (kind, item) => {
      const ix = ACTIONS.findIndex((a) => a.kind === kind); if (ix < 0) return;
      sel.value = String(ix); sel.dispatchEvent(new Event("change"));
      if (inputs.item) { inputs.item.value = clean(item, 60); inputs.item.focus(); }
    };
    f.refreshItems();
    sel.addEventListener("change", draw); draw();
    const go = el("button", "chip on", typeof ACT_BUTTONS.send === "string" ? cleanName(ACT_BUTTONS.send).trim().slice(0, 40) : "File request"); go.type = "submit";
    let armed = false;   // a once-and-for-good request needs a second press (no browser dialog)
    sel.addEventListener("change", () => { armed = false; go.textContent = typeof ACT_BUTTONS.send === "string" ? cleanName(ACT_BUTTONS.send).trim().slice(0, 40) : "File request"; });
    f.addEventListener("submit", (e) => {
      e.preventDefault();
      const a = ACTIONS[+sel.value] || ACTIONS[0], vals = {}; for (const k in inputs) vals[k] = inputs[k].value;
      if (a.confirm && !armed) { armed = true; go.textContent = typeof ACT_CONFIRM[a.kind] === "string" ? cleanName(ACT_CONFIRM[a.kind]).trim().slice(0, 80) : "Press again: once and for good"; return; }
      armed = false; go.textContent = typeof ACT_BUTTONS.send === "string" ? cleanName(ACT_BUTTONS.send).trim().slice(0, 40) : "File request"; statAnchor = null; placeStat(); send(a, vals);
    });
    f.go = go;
    f.append(sel, slot, go, dl);
    return f;
  }
  // "12 s ago" from the queue's own created_at. Display only; never trusted for anything.
  function ageTxt(t) {
    const ms = Date.parse(t); if (!isFinite(ms)) return "";
    const s = Math.max(0, Math.round((Date.now() - ms) / 1000));
    if (s < 90) return typeof ACT_ROWS.ago_just_now === "string" ? cleanName(ACT_ROWS.ago_just_now).trim().slice(0, 20) : "just now";
    if (s < 5400) { const m = Math.round(s / 60); return (typeof ACT_ROWS.ago_minutes === "string" ? cleanName(ACT_ROWS.ago_minutes).trim().slice(0, 30) : "{n} min ago").replace("{n}", String(m)); }
    const h = Math.round(s / 3600); if (h > 0 && h < 24) return (typeof ACT_ROWS.ago_hours === "string" ? cleanName(ACT_ROWS.ago_hours).trim().slice(0, 30) : "{n} h ago").replace("{n}", String(h));
    return "";
  }
  function recent() {
    const box = el("div", "room-recent");
    box.append(el("h3", "room-h", typeof ACT_ROWS.recent === "string" ? cleanName(ACT_ROWS.recent).trim().slice(0, 40) : "Your recent requests"));
    if (desk === "closed") { box.append(el("p", "note", typeof ACT_TEXT.game_off === "string" ? cleanName(ACT_TEXT.game_off).trim().slice(0, 120) : "The order desk is not open yet.")); return box; }
    if (desk === "error") box.append(el("p", "note", "Could not read your requests just now. Trying again."));
    if (!rows.length) { if (desk === "open") box.append(el("p", "note", typeof ACT_ROWS.nothing_recent === "string" ? cleanName(ACT_ROWS.nothing_recent).trim().slice(0, 80) : "Nothing filed yet.")); return box; }
    const ul = el("ul", "room-list");
    rows.slice(0, 15).forEach((r) => {
      const st = Object.prototype.hasOwnProperty.call(STATUS_TXT, r.status) ? r.status : "unknown";
      const li = el("li", "room-row room-" + st);
      const a = r.args && typeof r.args === "object" ? Object.keys(r.args).map((k) => clean(r.args[k], 40)).join(" · ") : "";
      const def = ACTIONS.find((x) => x.kind === r.kind), ago = ageTxt(r.created_at);
      li.append(el("b", "", def ? def.label : clean(r.kind, 20)), document.createTextNode(a ? "  " + a : ""), el("span", "room-st", " — " + (STATUS_TXT[st] || "Unknown") + (ago ? ", " + ago : "")));
      if (r.result) li.append(el("span", "room-res", " (" + clean(r.result, 120) + ")"));
      ul.append(li);
    });
    box.append(ul);
    return box;
  }

  // ---- PARTY (supervisor order 2: if a viewer action can be done on the hub, it should be).
  // A dedicated card over the same queue: invite / join / leave are the three party kinds the order desk and the
  // database CHECK allow today. Kick, disband, solo and the open muster are NOT queue kinds yet, so the card says
  // they stay in chat rather than offering a button that could only be refused. Every button files a REQUEST;
  // the card shows the engine's own answer from the status column and never claims a party change itself.
  const LOGIN_RE = /^[A-Za-z0-9_]{1,25}$/;   // a Twitch login; a typo is caught here, but the engine still decides
  const PARTY_KINDS = ["party_invite", "party_join", "party_leave"];
  const partyAction = (kind) => ACTIONS.find((a) => a.kind === kind);
  // The band this viewer is delving in RIGHT NOW, read from the snapshot's parties. A party that has been gathered
  // but not yet sent down is not published, so its absence here claims nothing about the party itself.
  function myBand() {
    const h = myHeroRow(), me = [who().toLowerCase()]; if (h) me.push(nameOf(h).toLowerCase());
    const ps = normalizeParties(last && last.payload && last.payload.parties);
    return ps.find((p) => p.members.some((m) => m.name && me.indexOf(m.name.toLowerCase()) >= 0)) || null;
  }
  // H91: party panel text wiring. Content text from hub_party_panel_text in LORE_FROZEN.
  // Security: el()-only DOM throughout. cleanName().trim().slice() on all content text.
  // Defensive typeof checks on every PP_TEXT property; hardcoded fallback for each.
  const PP_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_party_panel_text && typeof LORE_FROZEN.hub_party_panel_text === "object") ? LORE_FROZEN.hub_party_panel_text : {};
  const PP_GRADES = (PP_TEXT.strength_grades && typeof PP_TEXT.strength_grades === "object") ? PP_TEXT.strength_grades : {};
  const PP_STATUS = (PP_TEXT.status_labels && typeof PP_TEXT.status_labels === "object") ? PP_TEXT.status_labels : {};
  const PP_LINES = (PP_TEXT.request_lines && typeof PP_TEXT.request_lines === "object") ? PP_TEXT.request_lines : {};
  const PP_ERRORS = (PP_TEXT.errors && typeof PP_TEXT.errors === "object") ? PP_TEXT.errors : {};

  // H87 / H91: party management viewer panel with content-text wiring.
  // Content text from hub_party_panel_text in LORE_FROZEN (C-330).
  // el()-only: every snapshot value reaches the DOM through textContent; icon ids
  // come from ICON_SET whitelist; no innerHTML, no snapshot field as URL/src/href/style.
  function partyPanel() {
    const box = el("details", "room-party"); box.open = partyOpen;
    box.addEventListener("toggle", () => { partyOpen = box.open; });
    box.append(el("summary", "room-h", typeof PP_TEXT.title === "string" ? cleanName(PP_TEXT.title).trim().slice(0, 40) : "Your party"));

    const banner = el("div", "party-banner");
    const live = el("div", "room-band");
    const comp = el("div", "party-comp");
    const acts = el("div", "party-forms");
    const recentBox = el("div", "party-recent");
    const dl = el("datalist"); dl.id = "roomPartyWho";

    // ---- action dispatch (unchanged security model) ----
    const go = (kind, raw, btn) => {
      const a = partyAction(kind); if (!a) return;
      let v = clean(raw, 60).replace(/^@/, "").replace(/\s+/g, "");
      statAnchor = btn; placeStat();
      if (a.args.length && !LOGIN_RE.test(v)) { say(typeof PP_ERRORS.need_name === "string" ? cleanName(PP_ERRORS.need_name).trim().slice(0, 80) : "Type a hero name first.", true); return; }
      send(a, a.args.length ? { who: v } : {});
    };

    // ---- name-entry form builder (unchanged security model) ----
    const nameForm = (kind, lab, btnTxt, ic) => {
      const f = el("form", "party-form"); f.setAttribute("aria-label", lab);
      const hd = el("div", "pf-head");
      hd.append(icon(ic, "pf-ic"));
      hd.append(el("span", "pf-label", lab));
      const row = el("div", "pf-row");
      const i = el("input", "suggest-input"); i.type = "text"; i.maxLength = 40; i.autocomplete = "off"; i.setAttribute("aria-label", lab); i.setAttribute("list", "roomPartyWho");
      const b = el("button", "chip on", btnTxt); b.type = "submit";
      row.append(i, b);
      f.append(hd, row);
      f.addEventListener("submit", (e) => { e.preventDefault(); go(kind, i.value, b); });
      return f;
    };

    // ---- leave button with arm/disarm (unchanged) ----
    const ppLeaveLabel = typeof PP_TEXT.leave_button === "string" ? cleanName(PP_TEXT.leave_button).trim().slice(0, 40) : "Leave party";
    const leave = el("button", "chip party-leave", ppLeaveLabel); leave.type = "button";
    let armed = 0;
    leave.addEventListener("click", () => {
      if (!armed) { leave.textContent = typeof PP_TEXT.leave_armed === "string" ? cleanName(PP_TEXT.leave_armed).trim().slice(0, 60) : "Press again to leave."; leave.classList.add("armed"); armed = setTimeout(() => { armed = 0; leave.textContent = ppLeaveLabel; leave.classList.remove("armed"); }, 6000); return; }
      clearTimeout(armed); armed = 0; leave.textContent = ppLeaveLabel; leave.classList.remove("armed"); go("party_leave", "", leave);
    });

    // ---- management section ----
    const mgmt = el("div", "party-mgmt");
    mgmt.append(el("h3", "room-h", typeof PP_TEXT.manage_title === "string" ? cleanName(PP_TEXT.manage_title).trim().slice(0, 60) : "Manage your party"));
    mgmt.append(nameForm("party_invite", typeof PP_TEXT.invite_label === "string" ? cleanName(PP_TEXT.invite_label).trim().slice(0, 40) : "Invite", typeof PP_TEXT.invite_button === "string" ? cleanName(PP_TEXT.invite_button).trim().slice(0, 40) : "Send invite", "raid"));
    mgmt.append(nameForm("party_join", typeof PP_TEXT.join_label === "string" ? cleanName(PP_TEXT.join_label).trim().slice(0, 40) : "Join", typeof PP_TEXT.join_button === "string" ? cleanName(PP_TEXT.join_button).trim().slice(0, 40) : "Join party", "delve"));
    mgmt.append(leave);
    mgmt.append(el("p", "note", "Kick, disband, going down alone (!solo) and the open muster are chat commands for now: the order desk does not take them yet."));
    mgmt.append(dl);
    acts.append(mgmt);

    // ---- composition summary builder ----
    function compSummary(band) {
      comp.replaceChildren();
      if (!band || !band.members.length) return;
      const ms = band.members;
      const alive = ms.filter(function(m){ return m.status !== "fallen"; }).length;
      const fallen = ms.filter(function(m){ return m.status === "fallen"; }).length;
      const burning = ms.filter(function(m){ return m.status === "burning"; }).length;
      const total = ms.length;

      const bar = el("div", "comp-bar");
      // class breakdown
      const classes = {};
      ms.forEach(function(m) {
        const c = m.cls ? cap(m.cls) : "Unknown";
        classes[c] = (classes[c] || 0) + 1;
      });
      const clsKeys = Object.keys(classes).sort(function(a,b){ return classes[b] - classes[a]; });

      // top row: alive / fallen / burning chips
      const chips = el("div", "comp-chips");
      const aliveChip = el("span", "comp-chip comp-alive");
      aliveChip.append(icon("fight", "comp-ic"));
      aliveChip.append(document.createTextNode((typeof PP_TEXT.chip_alive === "string" ? cleanName(PP_TEXT.chip_alive).trim().slice(0, 40) : "{n} standing").replace("{n}", String(alive))));
      chips.append(aliveChip);
      if (fallen) {
        const fallChip = el("span", "comp-chip comp-fallen");
        fallChip.append(icon("death", "comp-ic"));
        fallChip.append(document.createTextNode((typeof PP_TEXT.chip_fallen === "string" ? cleanName(PP_TEXT.chip_fallen).trim().slice(0, 40) : "{n} fallen").replace("{n}", String(fallen))));
        chips.append(fallChip);
      }
      if (burning) {
        const burnChip = el("span", "comp-chip comp-burning");
        burnChip.append(icon("flame", "comp-ic"));
        burnChip.append(document.createTextNode((typeof PP_TEXT.chip_burning === "string" ? cleanName(PP_TEXT.chip_burning).trim().slice(0, 40) : "{n} burning").replace("{n}", String(burning))));
        chips.append(burnChip);
      }
      bar.append(chips);

      // class breakdown row
      if (clsKeys.length) {
        const clsRow = el("div", "comp-classes");
        clsKeys.forEach(function(c) {
          clsRow.append(el("span", "comp-cls", (typeof PP_TEXT.class_count === "string" ? cleanName(PP_TEXT.class_count).trim().slice(0, 40) : "{class} x{n}").replace("{class}", c).replace("{n}", String(classes[c]))));
        });
        bar.append(clsRow);
      }

      // strength bar: alive / total visual
      const strength = el("div", "comp-strength");
      const sLabel = el("span", "comp-slabel", typeof PP_TEXT.strength_label === "string" ? cleanName(PP_TEXT.strength_label).trim().slice(0, 40) : "Band strength");
      const sBar = el("div", "comp-sbar");
      const sFill = el("span", "comp-sfill");
      const ratio = total > 0 ? Math.max(0.05, alive / total) : 1;
      sFill.style.setProperty("--str", ratio);       // CSSOM number only, never snapshot text
      if (ratio <= 0.25) sFill.classList.add("critical");
      else if (ratio <= 0.5) sFill.classList.add("wounded");
      sBar.append(sFill);
      const sVal = el("span", "comp-sval", (typeof PP_TEXT.strength_count === "string" ? cleanName(PP_TEXT.strength_count).trim().slice(0, 60) : "{alive} of {total} standing").replace("{alive}", String(alive)).replace("{total}", String(total)));
      strength.append(sLabel, sBar, sVal);
      // H91: strength grade from content text
      const grade = ratio > 0.5 ? "strong" : ratio > 0.25 ? "wavering" : "failing";
      const gradeTxt = typeof PP_GRADES[grade] === "string" ? cleanName(PP_GRADES[grade]).trim().slice(0, 80) : "";
      if (gradeTxt) strength.append(el("span", "comp-grade comp-grade-" + grade, gradeTxt));
      bar.append(strength);

      comp.append(bar);
    }

    // ---- status badge for recent requests ----
    const STATUS_BADGE = { queued: "pst-queued", done: "pst-done", refused: "pst-refused", expired: "pst-expired" };

    // ---- refresh (called every poll) ----
    box.refresh = () => {
      // banner
      banner.replaceChildren();
      const b = myBand();
      if (b) {
        banner.className = "party-banner delving";
        const flag = el("div", "party-flag");
        flag.append(icon("delve", "party-flag-ic"));
        const flagTxt = el("div", "party-flag-txt");
        flagTxt.append(el("span", "party-flag-title", (typeof PP_TEXT.banner_delving === "string" ? cleanName(PP_TEXT.banner_delving).trim().slice(0, 80) : "Your band is delving. {n} on the road.").replace("{n}", String(b.members.length))));
        const sub = b.floor != null ? "Floor " + num(b.floor) : "";
        if (sub) flagTxt.append(el("span", "party-flag-sub", sub));
        flag.append(flagTxt);
        banner.append(flag);
      } else {
        banner.className = "party-banner idle";
        const flag = el("div", "party-flag");
        flag.append(icon("town", "party-flag-ic"));
        const flagTxt = el("div", "party-flag-txt");
        flagTxt.append(el("span", "party-flag-title", typeof PP_TEXT.title === "string" ? cleanName(PP_TEXT.title).trim().slice(0, 40) : "Your Band"));
        flagTxt.append(el("span", "party-flag-sub", typeof PP_TEXT.banner_idle === "string" ? cleanName(PP_TEXT.banner_idle).trim().slice(0, 80) : "Gather your party before venturing forth."));
        flag.append(flagTxt);
        banner.append(flag);
      }

      // band card
      live.replaceChildren();
      if (b) {
        live.append(partyCard(b));
      } else {
        live.append(el("p", "note", typeof PP_TEXT.idle_hint === "string" ? cleanName(PP_TEXT.idle_hint).trim().slice(0, 120) : "A party shows here once it is below. Muster one with !party in chat."));
      }

      // composition
      compSummary(b);

      // actions visibility
      acts.hidden = desk === "closed";

      // datalist for name autocomplete
      dl.replaceChildren();
      const me = who().toLowerCase(), seen = {};
      arr(last && last.payload && last.payload.heroes).slice(0, 120).forEach((h) => {
        const n = h ? clean(nameOf(h), 40) : "";
        if (n && LOGIN_RE.test(n) && n.toLowerCase() !== me && !seen[n.toLowerCase()] && Object.keys(seen).length < 60) { seen[n.toLowerCase()] = 1; const o = el("option"); o.value = n; dl.append(o); }
      });

      // recent party requests with status badges
      recentBox.replaceChildren();
      const mine = rows.filter((r) => r && PARTY_KINDS.indexOf(r.kind) >= 0).slice(0, 5);
      if (mine.length) {
        recentBox.append(el("h3", "room-h", typeof PP_TEXT.recent_title === "string" ? cleanName(PP_TEXT.recent_title).trim().slice(0, 60) : "Recent requests"));
        const ul = el("ul", "room-list party-requests");
        mine.forEach((r) => {
          const st = Object.prototype.hasOwnProperty.call(STATUS_TXT, r.status) ? r.status : "unknown", ago = ageTxt(r.created_at);
          const a = r.args && typeof r.args === "object" ? Object.keys(r.args).map((k) => clean(r.args[k], 40)).join(" · ") : "";
          const li = el("li", "room-row room-" + st);
          const top = el("div", "pr-top");
          top.append(el("b", "", typeof PP_LINES[r.kind] === "string" ? cleanName(PP_LINES[r.kind]).trim().slice(0, 60) : ((partyAction(r.kind) || {}).label || "Party request")));
          if (a) top.append(el("span", "pr-who", a));
          const badge = el("span", "pst-badge " + (STATUS_BADGE[st] || "pst-unknown"));
          badge.textContent = typeof PP_STATUS[st] === "string" ? cleanName(PP_STATUS[st]).trim().slice(0, 20) : (STATUS_TXT[st] || "Unknown");
          top.append(badge);
          li.append(top);
          const meta = el("div", "pr-meta");
          if (ago) meta.append(el("span", "pr-ago", ago));
          if (r.result) meta.append(el("span", "room-res", clean(r.result, 120)));
          if (meta.childNodes.length) li.append(meta);
          ul.append(li);
        });
        recentBox.append(ul);
      }
    };
    box.append(banner, live, comp, acts, recentBox);
    return box;
  }
  let sheetOpen = false;
  let formNode = null;   // built once per sign-in so the 10 s poll never wipes what the viewer is typing
  function mySheet(h) {
    const box = el("details", "room-sheet"); box.open = sheetOpen;
    box.addEventListener("toggle", () => { sheetOpen = box.open; });
    box.append(el("summary", "room-h", "Your character sheet"));
    try { box.append(heroSheet(h)); } catch (e) { box.append(el("p", "note", "The sheet could not be drawn this time.")); }
    return box;
  }
  // H84: compact equipment grid for the Room tab. Reuses SHEET_SLOTS, weaponIcon,
  // slotText, gearCard, carryChip from the outer scope. el()-only: every snapshot
  // value reaches the DOM through textContent; icon ids come from the whitelist;
  // no innerHTML, no snapshot field as URL/src/href/style.
  function myEquipment(h) {
    const box = el("div", "room-equip");
    box.append(el("h3", "room-h", "Equipment"));
    const gear = h.gear && typeof h.gear === "object" ? h.gear : (h.equipment && typeof h.equipment === "object" ? h.equipment : {});
    const w = h.weapon, ar = h.armour != null ? h.armour : h.armor;
    const grid = el("div", "req-slots");
    for (const [label, key, ic, src] of SHEET_SLOTS) {
      let val = "", known = false;
      if (src === "w") { known = true; val = slotText(w) || slotText(gear[key]); }
      else if (src === "a") { known = true; val = slotText(ar) || slotText(gear[key]); }
      else if (gear[key] !== undefined) { known = true; val = slotText(gear[key]); }
      const cell = el("div", "slot" + (val ? " filled" : " vacant") + (known ? "" : " unpub"));
      const wi = src === "w" ? weaponIcon(val) : ic;
      cell.append(icon(wi || "blade", "sic"));
      const tx = el("div", "stx");
      tx.append(el("span", "sl", label));
      if (val) {
        let line = cap(val);
        if (src === "w" && w && typeof w === "object" && w.dice) line += "  \u00b7  " + w.dice;
        if (src === "a" && h.ac != null) line += "  \u00b7  AC " + h.ac;
        tx.append(el("span", "sv", line));
        const eqd = equipDesc(val);
        if (eqd) tx.append(el("span", "sv-desc", eqd));
        cell.title = line + (eqd ? " \u2014 " + eqd : "");
      } else {
        tx.append(el("span", "sv none", known ? (src === "w" ? "Empty" : src === "a" ? "No armour" : "Empty") : "\u2014"));
        cell.title = known ? label + " is empty." : "Not published yet.";
      }
      cell.append(tx);
      // H150: armour art in body slot — icon from page-owned ARMOUR_ICONS whitelist
      if (src === "a" && val) { var aIco = armourIcon(val); if (aIco) cell.append(aIco); }
      // H151: weapon art in weapon slot — icon from page-owned WEAPON_ICONS whitelist
      if (src === "w" && val) { var wIco = weaponArtIcon(val); if (wIco) cell.append(wIco); }
      grid.append(cell);
    }
    box.append(grid);
    // carrying summary: gold, brews, oil chips
    const carry = el("div", "carry");
    const brew = h.brews ? String(h.brews) : (+h.potions ? num(h.potions) + " Mending" : "no brews");
    carry.append(carryChip("potion", brew), carryChip("flask", num(h.oil) + " oil"), carryChip("coin", num(h.gold) + " gold"));
    box.append(carry);
    return box;
  }
  // H84: inventory viewer for the Room tab. Uses satRows/satCarry from the outer
  // scope. All snapshot values through el()/textContent; carry bar fill is a CSSOM
  // number. Wear/Dye buttons fill the action form without sending chat commands.
  let invOpen = true;
  function myInventory(h) {
    const box = el("details", "room-inv"); box.open = invOpen;
    box.addEventListener("toggle", () => { invOpen = box.open; });
    box.append(el("summary", "room-h", typeof PARTY_TEXT.pack_title === "string" ? cleanName(PARTY_TEXT.pack_title).trim().slice(0, 40) : "Your satchel"));
    const rows = satRows(h.satchel != null ? h.satchel : h.inventory != null ? h.inventory : h.items);
    const carried = rows.filter((r) => !r.worn);
    const cy = satCarry(h, rows);
    // carry weight bar (hpbar pattern, CSSOM fill)
    if (cy.weight != null && cy.cap != null && cy.cap > 0) {
      const ratio = Math.max(0.02, Math.min(1, cy.weight / cy.cap));
      const grade = cy.band === "heavily encumbered" ? "low" : cy.band === "encumbered" ? "mid" : cy.band === "" ? "ok" : "flat";
      const bar = el("div", "hpbar rinv-bar " + grade);
      bar.setAttribute("role", "img");
      bar.setAttribute("aria-label", "Carrying " + satLb(cy.weight) + " of " + satLb(cy.cap) + " pounds");
      const track = el("div", "hptrack");
      const fill = el("span", "hpfill"); fill.style.setProperty("--hp", ratio);
      track.append(fill);
      for (const t of [1 / 3, 2 / 3]) { const tk = el("i", "sat-tick"); tk.style.setProperty("--at", t); track.append(tk); }
      bar.append(el("span", "hpk", "Carry"), track, el("span", "hpv", satLb(cy.weight) + " / " + satLb(cy.cap) + " lb"));
      box.append(bar);
      if (cy.band) {
        const bandName = cy.band === "heavily encumbered" ? "Heavily encumbered" : "Encumbered";
        box.append(el("p", "rinv-band " + (cy.band === "heavily encumbered" ? "b2" : "b1"), bandName));
      }
    }
    // item list
    if (!carried.length) {
      box.append(el("p", "note", typeof PARTY_TEXT.pack_empty === "string" ? cleanName(PARTY_TEXT.pack_empty).trim().slice(0, 120) : "Nothing in the satchel yet."));
    } else {
      const ul = el("ul", "rinv-list");
      carried.slice(0, 50).forEach((r) => {
        const li = el("li", "rinv-row");
        const rc = rarityClass(r.rarity); if (rc) li.classList.add(rc);
        li.append(icon(satchelIconId(r.slot), "rinv-ic"));
        const nm = el("span", "rinv-name", r.name);
        if (r.qty > 1) nm.append(el("small", "rinv-qty", " \u00d7" + num(r.qty)));
        li.append(nm);
        if (r.weight != null) li.append(el("span", "rinv-wt", satLb(r.weight * r.qty) + " lb"));
        if (r.value != null) {
          const v = el("span", "rinv-val"); v.append(icon("coin", "rinv-coinic"), document.createTextNode(" " + num(r.value * r.qty)));
          li.append(v);
        }
        // action buttons: Wear and Dye fill the room form; no chat command sent
        const acts = el("span", "rinv-acts");
        [["wear", "Wear"], ["dye", "Dye"]].forEach(([k, lab]) => {
          const b = el("button", "linkbtn rinv-btn", lab); b.type = "button";
          b.setAttribute("aria-label", lab + " " + r.name);
          b.addEventListener("click", () => { if (formNode) formNode.fill(k, r.name); });
          acts.append(b);
        });
        li.append(acts);
        ul.append(li);
      });
      box.append(ul);
      if (typeof PARTY_TEXT.hint_actions === "string") box.append(el("p", "note rinv-hint", cleanName(PARTY_TEXT.hint_actions).trim().slice(0, 120)));
    }
    // vault summary
    const vraw = h.vault;
    const vrows = satRows(Array.isArray(vraw) ? vraw : vraw && typeof vraw === "object" ? vraw.items : null);
    if (vraw != null) {
      const vslots = vraw && typeof vraw === "object" && !Array.isArray(vraw) ? satN(vraw.slots != null ? vraw.slots : vraw.cap) : null;
      const vh = el("h4", "rinv-vh", "Vault" + (vrows.length ? "  \u00b7  " + num(vrows.length) + (vslots != null ? " / " + num(vslots) : "") : ""));
      box.append(vh);
      if (!vrows.length) {
        box.append(el("p", "note", "Your vault is empty."));
      } else {
        const vul = el("ul", "rinv-list rinv-vault");
        vrows.slice(0, 30).forEach((r) => {
          const li = el("li", "rinv-row");
          li.append(icon(satchelIconId(r.slot), "rinv-ic"));
          li.append(el("span", "rinv-name", r.name + (r.qty > 1 ? " \u00d7" + num(r.qty) : "")));
          vul.append(li);
        });
        box.append(vul);
      }
    }
    return box;
  }
  // The status line belongs NEXT TO the button it describes: while the request form is on screen it sits
  // straight under "File request", so on a short window the answer is never scrolled away from the press.
  // With no form (signed out, desk closed) it goes back to its home above the body.
  function placeStat() {
    const anchor = statAnchor && root.contains(statAnchor) ? statAnchor : (formNode && root.contains(formNode) && formNode.go ? formNode.go : null);
    if (anchor) { if (stat.previousElementSibling !== anchor) anchor.after(stat); }
    else if (stat.parentNode !== root.parentNode || stat.nextElementSibling !== root) root.before(stat);
  }
  // ---- H56: profile widget in the header (sup-nov28-1514). Always visible,
  // regardless of which tab is active. Built with el() only: the display name
  // is the viewer's own metadata from their Supabase Auth session and reaches
  // the DOM through textContent. No new CSP origin, no innerHTML, no snapshot
  // field used as a URL/src/href/style. login() and logout() are the Room's
  // own functions; painting here just reuses the same session state.
  const pw = $("profileWidget");
  // ---- H89: QUEST LOG VIEWER ----
  // A collapsible panel showing the viewer's quest notes: the note in hand (most recent
  // done quest_accept), recent quest requests filtered from the action queue, and a link
  // to the quest board. Content text from hub_quest_log_text in LORE_FROZEN.
  // Security: el()-only DOM throughout. No innerHTML on any snapshot or queue value.
  // No snapshot field as URL/src/href/style. Category/rank/reward lookups are page-owned.
  const QL_TEXT = (LORE_FROZEN && LORE_FROZEN.hub_quest_log_text && typeof LORE_FROZEN.hub_quest_log_text === "object") ? LORE_FROZEN.hub_quest_log_text : {};
  const QL_CATS = (QL_TEXT.category_tags && typeof QL_TEXT.category_tags === "object") ? QL_TEXT.category_tags : {};
  const QL_RANKS = (QL_TEXT.rank_names && typeof QL_TEXT.rank_names === "object") ? QL_TEXT.rank_names : {};
  const QL_REWARDS = (QL_TEXT.reward_bands && typeof QL_TEXT.reward_bands === "object") ? QL_TEXT.reward_bands : {};
  const QL_STATUS = (QL_TEXT.status_labels && typeof QL_TEXT.status_labels === "object") ? QL_TEXT.status_labels : {};
  const QL_STATUS_LINES = (QL_TEXT.status_lines && typeof QL_TEXT.status_lines === "object") ? QL_TEXT.status_lines : {};
  const QL_DETAIL = (QL_TEXT.detail_labels && typeof QL_TEXT.detail_labels === "object") ? QL_TEXT.detail_labels : {};
  const QL_SOURCES = (QL_TEXT.source_tags && typeof QL_TEXT.source_tags === "object") ? QL_TEXT.source_tags : {};
  const QL_ERRORS = (QL_TEXT.errors && typeof QL_TEXT.errors === "object") ? QL_TEXT.errors : {};
  function questLogPanel() {
    const box = el("details", "room-questlog"); box.open = questLogOpen;
    box.addEventListener("toggle", () => { questLogOpen = box.open; });
    const title = typeof QL_TEXT.title === "string" ? cleanName(QL_TEXT.title).trim().slice(0, 40) : "Your Notes";
    box.append(el("summary", "room-h", title));
    const sub = typeof QL_TEXT.subtitle === "string" ? cleanName(QL_TEXT.subtitle).trim().slice(0, 120) : "";
    if (sub) box.append(el("p", "ql-sub", sub));

    // ---- "In hand" section: the viewer's current active quest ----
    const inHandTitle = typeof QL_TEXT.current_title === "string" ? cleanName(QL_TEXT.current_title).trim().slice(0, 40) : "In hand";
    box.append(el("h3", "ql-section", inHandTitle));

    const h = myHeroRow();
    if (!h) {
      // No hero — idle hint
      const idle = typeof QL_TEXT.idle_hint === "string" ? cleanName(QL_TEXT.idle_hint).trim().slice(0, 120) : "Enlist a hero first.";
      box.append(el("p", "note", idle));
    } else {
      // Look for active quest from action queue: most recent done quest_accept
      const questRows = rows.filter((r) => r && r.kind === "quest_accept");
      const doneQuest = questRows.find((r) => r.status === "done");
      if (doneQuest) {
        const qname = doneQuest.args && typeof doneQuest.args === "object" && typeof doneQuest.args.quest === "string"
          ? cleanName(doneQuest.args.quest).trim().slice(0, 80) : "";
        if (qname) {
          const tmpl = typeof QL_TEXT.current_one === "string" ? cleanName(QL_TEXT.current_one).trim().slice(0, 120) : "Your note: {quest}";
          const line = tmpl.replace("{quest}", qname);
          const inHand = el("div", "ql-inhand");
          inHand.append(icon("loot", "ql-ic"));
          inHand.append(el("span", "ql-quest-name", line));
          box.append(inHand);
          // quest detail card
          const detail = questDetailCard(doneQuest, qname);
          if (detail) box.append(detail);
        } else {
          const none = typeof QL_TEXT.current_none === "string" ? cleanName(QL_TEXT.current_none).trim().slice(0, 80) : "You hold no note.";
          box.append(el("p", "note", none));
        }
      } else {
        const none = typeof QL_TEXT.current_none === "string" ? cleanName(QL_TEXT.current_none).trim().slice(0, 80) : "You hold no note.";
        box.append(el("p", "note", none));
      }
      const hint = typeof QL_TEXT.current_hint === "string" ? cleanName(QL_TEXT.current_hint).trim().slice(0, 120) : "";
      if (hint) box.append(el("p", "ql-hint", hint));
    }

    // ---- "Recent requests" section: quest_accept rows from the action queue ----
    const recentTitle = typeof QL_TEXT.recent_title === "string" ? cleanName(QL_TEXT.recent_title).trim().slice(0, 40) : "Recent requests";
    box.append(el("h3", "ql-section", recentTitle));

    const questRows2 = rows.filter((r) => r && r.kind === "quest_accept");
    if (!questRows2.length) {
      const emptyTxt = typeof QL_TEXT.recent_empty === "string" ? cleanName(QL_TEXT.recent_empty).trim().slice(0, 80) : "No note requests yet.";
      box.append(el("p", "note", emptyTxt));
    } else {
      const ul = el("ul", "ql-list");
      questRows2.slice(0, 10).forEach((r) => {
        const st = Object.prototype.hasOwnProperty.call(QL_STATUS, r.status) ? r.status : "queued";
        const li = el("li", "ql-row ql-" + st);
        const qname = r.args && typeof r.args === "object" && typeof r.args.quest === "string"
          ? cleanName(r.args.quest).trim().slice(0, 80) : "?";
        // request line from content text
        const reqTmpl = (QL_TEXT.request_lines && typeof QL_TEXT.request_lines === "object" && typeof QL_TEXT.request_lines.quest_accept === "string")
          ? cleanName(QL_TEXT.request_lines.quest_accept).trim().slice(0, 80) : "Take {name}";
        const reqLine = reqTmpl.replace("{name}", qname);
        li.append(el("span", "ql-req", reqLine));
        // status badge
        const stLabel = QL_STATUS[st] || cap(st);
        li.append(el("span", "ql-badge ql-badge-" + st, stLabel));
        // status explanation line
        const stLine = typeof QL_STATUS_LINES[st] === "string" ? cleanName(QL_STATUS_LINES[st]).trim().slice(0, 120) : "";
        if (stLine) li.append(el("span", "ql-stline", stLine));
        // engine result message
        if (r.result) li.append(el("span", "ql-result", clean(r.result, 120)));
        // age
        const ago = ageTxt(r.created_at);
        if (ago) li.append(el("span", "ql-ago", ago));
        ul.append(li);
      });
      box.append(ul);
    }

    // ---- board link ----
    const boardLinkTxt = typeof QL_TEXT.board_link === "string" ? cleanName(QL_TEXT.board_link).trim().slice(0, 40) : "See the board";
    const bl = el("button", "linkbtn ql-boardlink", boardLinkTxt);
    bl.type = "button";
    bl.setAttribute("aria-label", boardLinkTxt);
    bl.addEventListener("click", () => { setActiveTab("state"); });
    box.append(bl);

    // ---- plan note ----
    const planNote = typeof QL_TEXT.plan_note === "string" ? cleanName(QL_TEXT.plan_note).trim().slice(0, 200) : "";
    if (planNote) box.append(el("p", "note ql-plan", planNote));

    return box;
  }

  // H89: quest detail card — extra info about the quest in hand, drawn from the quest board
  // data if still available. The board is a snapshot value: every string through cleanName + el().
  function questDetailCard(queueRow, questName) {
    if (!questName) return null;
    // Try to find this quest in the current quest board snapshot
    const p = last && last.payload;
    const qbData = (p && p.quest_board && typeof p.quest_board === "object") ? p.quest_board
                 : (LORE_FROZEN && LORE_FROZEN.quest_board);
    if (!qbData) return null;
    const posted = Array.isArray(qbData.posted) ? qbData.posted : [];
    const qLower = questName.toLowerCase();
    const match = posted.find((q) => q && typeof q.title === "string" && cleanName(q.title).trim().toLowerCase() === qLower);
    // Also check starter quests
    let starterMatch = null;
    const qsData = (p && p.quest_starters && typeof p.quest_starters === "object") ? p.quest_starters
                 : (LORE_FROZEN && LORE_FROZEN.quest_starters);
    if (!match && qsData && typeof qsData === "object") {
      for (const qid of Object.keys(qsData)) {
        if (qid.charAt(0) === "_") continue;
        const q = qsData[qid];
        if (q && typeof q.name === "string" && cleanName(q.name).trim().toLowerCase() === qLower) { starterMatch = q; break; }
      }
    }
    const q = match || null;
    const qs = starterMatch || null;
    if (!q && !qs) return null;

    const card = el("div", "ql-detail");
    const detailTitle = typeof QL_DETAIL.kind === "string" ? cleanName(QL_DETAIL.kind).trim().slice(0, 20) : "Kind";
    // category
    if (q && typeof q.category === "string") {
      const cat = cleanName(q.category).trim().slice(0, 20);
      const catLabel = QL_CATS[cat] || (cat ? cat.charAt(0).toUpperCase() + cat.slice(1) : "");
      if (catLabel) {
        const row = el("div", "ql-drow");
        row.append(el("span", "ql-dk", detailTitle));
        row.append(el("span", "ql-dv", catLabel));
        card.append(row);
      }
    }
    // rank
    const rankLabel = typeof QL_DETAIL.rank === "string" ? cleanName(QL_DETAIL.rank).trim().slice(0, 20) : "Rank";
    if (q && typeof q.rank === "string") {
      const rank = cleanName(q.rank).trim().slice(0, 4);
      const rankName = QL_RANKS[rank] || "";
      const tmpl = typeof QL_TEXT.rank_line === "string" ? cleanName(QL_TEXT.rank_line).trim().slice(0, 60) : "Rank {rank}";
      const line = tmpl.replace("{rank}", rank).replace("{name}", rankName);
      const row = el("div", "ql-drow");
      row.append(el("span", "ql-dk", rankLabel));
      row.append(el("span", "ql-dv", line));
      card.append(row);
    }
    // reward
    const rewardLabel = typeof QL_DETAIL.reward === "string" ? cleanName(QL_DETAIL.reward).trim().slice(0, 20) : "Pays";
    if (q && Number.isFinite(+q.reward_band) && +q.reward_band > 0) {
      const band = String(Math.min(7, Math.max(1, Math.floor(+q.reward_band))));
      const rewardTxt = QL_REWARDS[band] || "";
      if (rewardTxt) {
        const row = el("div", "ql-drow");
        row.append(el("span", "ql-dk", rewardLabel));
        row.append(el("span", "ql-dv", rewardTxt));
        card.append(row);
      }
    }
    // starter quest reward text
    if (qs && typeof qs.reward_text === "string") {
      const rt = cleanName(qs.reward_text).trim().slice(0, 140);
      if (rt) {
        const row = el("div", "ql-drow");
        row.append(el("span", "ql-dk", rewardLabel));
        row.append(el("span", "ql-dv", rt));
        card.append(row);
      }
    }
    // source tag
    const sourceLabel = typeof QL_DETAIL.source === "string" ? cleanName(QL_DETAIL.source).trim().slice(0, 20) : "Pinned by";
    const sourceTag = q ? "board" : (qs ? "starter" : "");
    const sourceText = QL_SOURCES[sourceTag] || "";
    if (sourceText) {
      const row = el("div", "ql-drow");
      row.append(el("span", "ql-dk", sourceLabel));
      row.append(el("span", "ql-dv", sourceText));
      card.append(row);
    }
    // description / note
    const desc = q && typeof q.note === "string" ? cleanName(q.note).trim().slice(0, 200) : (qs && typeof qs.desc === "string" ? cleanName(qs.desc).trim().slice(0, 200) : "");
    if (desc) card.append(el("p", "ql-desc", desc));

    return card;
  }

    function paintProfile() {
    if (!pw) return;
    pw.replaceChildren();
    if (authOn === false && !session) return;       // provider not enabled - no tease
    if (authOn === null && !session) return;         // still probing
    if (!session) {
      const b = el("button", "pw-signin", "Sign In");
      b.type = "button";
      b.setAttribute("aria-label", "Sign in with Twitch");
      b.addEventListener("click", login);
      pw.append(b);
      return;
    }
    // Signed in: show name + sign out. Same who() the Room uses; el()/textContent only.
    pw.append(el("span", "pw-name", who()));
    pw.append(el("span", "pw-sep", "\u00b7"));
    const out = el("button", "pw-signout", "Sign Out");
    out.type = "button";
    out.addEventListener("click", logout);
    pw.append(out);
  }


  // ================================================================ H102: INN PANEL (System 37)
  // The viewer's room at the inn: tier display, chest/storage with store and take, and room
  // upgrade. Reads hero.room_tier (1–4, null=no room), hero.room_items (array of item names),
  // hero.room_cap (max items), hero.room_cost (upgrade cost). All DOM through el() — no
  // innerHTML, URL, src, href, selector or style. INN_TEXT from hub_inn_text (C-340).
  // Actions: room_rent, room_store, room_take, room_upgrade (all CHECK-constrained).
  let innNode = null, innOpen = true;
  function innSection(h) {
    // Returns a DOM node for the inn section to be appended inside paintBody().
    const wrap = el("div", "inn-wrap");
    const hdr = el("div", "room-hero inn-header");
    const hTitle = el("h3", "room-h", INN_TEXT.title || "The inn");
    const toggle = el("button", "linkbtn inn-toggle", innOpen ? "▾" : "▸");
    toggle.type = "button";
    toggle.setAttribute("aria-label", innOpen ? "Collapse inn" : "Expand inn");
    toggle.addEventListener("click", () => { innOpen = !innOpen; paint(); });
    hdr.append(hTitle, document.createTextNode(" "), toggle);
    wrap.append(hdr);
    if (!innOpen) return wrap;

    const tier = h.room_tier != null ? +h.room_tier : null;

    // ---- no room data yet (inn.gd not shipped) ----
    if (tier == null) {
      const noCard = el("div", "inn-card");
      noCard.append(el("p", "note", INN_TEXT.unpublished || "The inn has not reported in yet."));
      // Offer rent action if desk is open
      if (desk === "open") {
        const rentBtn = el("button", "chip on", INN_TEXT.no_room || "You have no room yet. Ask the innkeeper for one.");
        rentBtn.type = "button";
        rentBtn.addEventListener("click", () => {
          const a = ACTIONS.find((x) => x.kind === "room_rent");
          if (a) send(a, {}).then((ok) => { if (ok) say(INN_TEXT.pending || "Sent. The innkeeper will see to it when the game next checks in."); });
        });
        noCard.append(rentBtn);
      }
      wrap.append(noCard);
      return wrap;
    }

    // ---- no room (tier 0 or not rented) ----
    if (tier < 1) {
      const noCard = el("div", "inn-card");
      noCard.append(el("p", "", INN_TEXT.no_room || "You have no room yet. Ask the innkeeper for one."));
      if (desk === "open") {
        const rentBtn = el("button", "chip on", actLabel("room_rent", "Rent a room"));
        rentBtn.type = "button";
        rentBtn.addEventListener("click", () => {
          const a = ACTIONS.find((x) => x.kind === "room_rent");
          if (a) send(a, {}).then((ok) => { if (ok) say(INN_TEXT.pending || "Sent. The innkeeper will see to it when the game next checks in."); });
        });
        noCard.append(rentBtn);
      }
      wrap.append(noCard);
      return wrap;
    }

    // ---- has a room (tier 1–4) ----
    const tierCard = el("div", "inn-card");
    const tierName = INN_TEXT["tier_" + tier + "_name"] || "Tier " + tier;
    const tierDesc = INN_TEXT["tier_" + tier + "_desc"] || "";
    tierCard.append(el("p", "inn-tier", (INN_TEXT.tier_line || "Room tier {tier}: {name}").replace("{tier}", String(tier)).replace("{name}", tierName)));
    if (tierDesc) tierCard.append(el("p", "note quiet", tierDesc));
    wrap.append(tierCard);

    // ---- chest / storage ----
    const chestCard = el("div", "inn-card");
    const used = h.room_used != null ? +h.room_used : (Array.isArray(h.room_items) ? h.room_items.length : 0);
    const cap = h.room_cap != null ? +h.room_cap : 0;
    if (cap > 0) {
      const capLine = el("p", "inn-capacity");
      capLine.append(el("span", "", (INN_TEXT.capacity || "Storage {used} of {cap}").replace("{used}", String(used)).replace("{cap}", String(cap))));
      capLine.setAttribute("aria-label", (INN_TEXT.aria_capacity || "{used} of {cap} storage used").replace("{used}", String(used)).replace("{cap}", String(cap)));
      chestCard.append(capLine);
    }

    // List chest items
    const items = Array.isArray(h.room_items) ? h.room_items : [];
    if (items.length > 0) {
      const ul = el("ul", "room-list inn-chest");
      items.slice(0, 40).forEach((itm) => {
        const name = typeof itm === "string" ? cleanName(itm).trim().slice(0, 60) : (itm && typeof itm.name === "string" ? cleanName(itm.name).trim().slice(0, 60) : "?");
        const li = el("li", "room-row inn-item");
        li.append(el("span", "", name));
        if (desk === "open") {
          const takeBtn = el("button", "chip inn-take", INN_TEXT.take || "Take");
          takeBtn.type = "button";
          takeBtn.addEventListener("click", () => {
            const a = ACTIONS.find((x) => x.kind === "room_take");
            if (a) send(a, { item: name }).then((ok) => { if (ok) say(INN_TEXT.pending || "Sent. The innkeeper will see to it when the game next checks in."); });
          });
          li.append(takeBtn);
        }
        ul.append(li);
      });
      chestCard.append(ul);
    } else {
      chestCard.append(el("p", "note", INN_TEXT.empty || "The chest is empty."));
    }

    chestCard.append(el("p", "note", INN_TEXT.safe_note || "Items in your room stay safe if you fall."));
    wrap.append(chestCard);

    // ---- store form ----
    if (desk !== "closed") {
      const storeCard = el("div", "inn-card inn-forms");
      const sf = el("form", "inn-form"); sf.setAttribute("aria-label", INN_TEXT.store || "Store");
      const sLab = el("label", "inn-label", (INN_TEXT.store || "Store") + " ");
      const sInput = el("input", "suggest-input inn-field"); sInput.type = "text"; sInput.maxLength = 60; sInput.autocomplete = "off";
      sInput.placeholder = "Item name";
      sInput.setAttribute("aria-label", "Item to store");
      const sGo = el("button", "chip on", INN_TEXT.store || "Store"); sGo.type = "submit";
      sLab.append(sInput);
      sf.append(sLab, sGo);
      sf.addEventListener("submit", (e) => {
        e.preventDefault();
        const v = clean(sInput.value, 60);
        if (!v) { say("Enter an item name.", true); return; }
        const a = ACTIONS.find((x) => x.kind === "room_store");
        if (a) send(a, { item: v }).then((ok) => { if (ok) { say(INN_TEXT.pending || "Sent. The innkeeper will see to it when the game next checks in."); sInput.value = ""; } });
      });
      storeCard.append(sf);
      wrap.append(storeCard);
    }

    // ---- upgrade section ----
    const upgCard = el("div", "inn-card");
    if (tier >= 4) {
      upgCard.append(el("p", "note quiet", INN_TEXT.upgrade_top || "This is the best room the inn has."));
    } else {
      const nextTier = tier + 1;
      const nextName = INN_TEXT["tier_" + nextTier + "_name"] || "Tier " + nextTier;
      const cost = h.room_upgrade_cost != null ? +h.room_upgrade_cost : null;
      if (cost != null) {
        upgCard.append(el("p", "", (INN_TEXT.upgrade_cost || "Upgrade to tier {tier}: {gold} gold").replace("{tier}", String(nextTier)).replace("{gold}", num(cost))));
      } else {
        upgCard.append(el("p", "", (INN_TEXT.upgrade || "Upgrade room") + " → " + nextName));
      }
      if (desk === "open") {
        const upgBtn = el("button", "chip on", INN_TEXT.upgrade || "Upgrade room");
        upgBtn.type = "button";
        upgBtn.addEventListener("click", () => {
          if (!confirm("Upgrade your room? This cannot be undone.")) return;
          const a = ACTIONS.find((x) => x.kind === "room_upgrade");
          if (a) send(a, {}).then((ok) => { if (ok) say(INN_TEXT.pending || "Sent. The innkeeper will see to it when the game next checks in."); });
        });
        upgCard.append(upgBtn);
      }
    }
    wrap.append(upgCard);

    // ---- recent inn actions ----
    const rCard = el("div", "inn-card");
    rCard.append(el("h3", "room-h", "Recent inn requests"));
    const innRows = rows.filter((r) => r && (r.kind === "room_rent" || r.kind === "room_store" || r.kind === "room_take" || r.kind === "room_upgrade"));
    if (!innRows.length) {
      rCard.append(el("p", "note", desk === "closed" ? (typeof ACT_TEXT.game_off === "string" ? cleanName(ACT_TEXT.game_off).trim().slice(0, 120) : "The order desk is not open yet.") : "No inn requests yet."));
    } else {
      const ul = el("ul", "room-list");
      innRows.slice(0, 15).forEach((r) => {
        const st = Object.prototype.hasOwnProperty.call(STATUS_TXT, r.status) ? r.status : "unknown";
        const li = el("li", "room-row room-" + st);
        const item = r.args && r.args.item ? clean(r.args.item, 40) : "";
        let label = r.kind;
        if (r.kind === "room_store") label = (INN_TEXT.store_ok || "Stored {item}.").replace("{item}", item);
        else if (r.kind === "room_take") label = (INN_TEXT.take_ok || "Took {item}.").replace("{item}", item);
        else if (r.kind === "room_upgrade") label = INN_TEXT.upgrade || "Upgrade room";
        else if (r.kind === "room_rent") label = actLabel("room_rent", "Rent a room");
        const ago = ageTxt(r.created_at);
        li.append(el("b", "", label), el("span", "room-st", " — " + (STATUS_TXT[st] || "Unknown") + (ago ? ", " + ago : "")));
        if (r.result) li.append(el("span", "room-res", " (" + clean(r.result, 120) + ")"));
        ul.append(li);
      });
      rCard.append(ul);
    }
    wrap.append(rCard);

    return wrap;
  }


  // ================================================================ H101: BANK PANEL (System 25)
  // The town bank: deposit and withdraw gold. Balance from snapshot (hero.bank_balance),
  // "unpublished" if the game hasn't reported it yet. Deposit and withdraw file through
  // the same hub_actions queue as every other room request. Amount is validated client-side
  // (whole number > 0) and again by the engine; the hub is a REQUEST, not authority.
  // Security: el()-only DOM throughout. Amount is parsed as an integer, never rendered as
  // innerHTML, URL, src, href, selector or style. BANK_TEXT from hub_bank_text (C-340).
  const bankRoot = $("bankBody"), bankStat = $("bankStatus");
  let bankNode = null, bankOpen = true;
  const bankSay = (m, bad) => {
    if (!bankStat) return;
    bankStat.textContent = m || ""; bankStat.className = "chatstatus" + (bad ? " bad" : "");
    if (m) { try { bankStat.scrollIntoView({ block: "nearest" }); } catch (e) {} }
  };
  // ---- bank action dispatchers ----
  async function bankSend(kind, amount) {
    const n = parseInt(amount, 10);
    if (!isFinite(n) || n < 1) { bankSay(BANK_TEXT.err_amount || "Enter a whole number above zero.", true); return; }
    const a = ACTIONS.find((x) => x.kind === kind);
    if (!a) return;
    const ok = await send(a, { amount: String(n) });
    if (ok) bankSay(BANK_TEXT.pending || "Sent. The clerk will settle it when the game next checks in.");
  }
  function paintBank() {
    if (!bankRoot) return;
    bankRoot.replaceChildren();
    if (!session) { bankNode = null; }
    if (authOn === null && !session) { bankRoot.append(el("p", "note", "Checking whether sign-in is open\u2026")); return; }
    if (!session) {
      bankRoot.append(el("p", "", BANK_TEXT.sign_in || "Sign in to see your account"));
      if (authOn === false) { bankRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      bankRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    // Signed in
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", BANK_TEXT.signed_in_as ? BANK_TEXT.signed_in_as.replace("{name}", who()) : "Signed in as " + who()));
    bankRoot.append(top);
    const h = myHeroRow();
    // ---- balance card ----
    const balCard = el("div", "bank-card");
    balCard.append(el("h3", "room-h", BANK_TEXT.title || "The bank"));
    if (!h) {
      balCard.append(el("p", "note", BANK_TEXT.no_account || "You have no account yet. Your first deposit opens one."));
      bankRoot.append(balCard);
      return;
    }
    // Balance: hero.bank_balance from snapshot (the game sets it; unpublished until bank.gd ships)
    const bankBal = h.bank_balance != null ? +h.bank_balance : null;
    const carried = h.gold != null ? +h.gold : null;
    if (bankBal == null && carried == null) {
      balCard.append(el("p", "note", BANK_TEXT.unpublished || "The bank has not reported in yet."));
    } else {
      if (bankBal != null) {
        const balEl = el("p", "bank-balance");
        balEl.append(el("b", "bank-gold", bankBal > 0 ? (BANK_TEXT.balance || "On deposit: {gold} gold").replace("{gold}", num(bankBal)) : (BANK_TEXT.balance_empty || "Nothing on deposit.")));
        balEl.setAttribute("aria-label", (BANK_TEXT.aria_balance || "{gold} gold on deposit").replace("{gold}", num(bankBal || 0)));
        balCard.append(balEl);
      } else {
        balCard.append(el("p", "note", BANK_TEXT.unpublished || "The bank has not reported in yet."));
      }
      if (carried != null) {
        balCard.append(el("p", "bank-carried", (BANK_TEXT.carried || "In your purse: {gold} gold").replace("{gold}", num(carried))));
      }
    }
    balCard.append(el("p", "note", BANK_TEXT.safe_note || "Gold in the bank stays safe if you fall. Gold in your purse can be lost with your bag."));
    balCard.append(el("p", "note quiet", BANK_TEXT.treasury_note || "The bank is the town\u2019s, not the treasury\u2019s. Your gold is yours."));
    bankRoot.append(balCard);
    // ---- deposit / withdraw form ----
    if (desk !== "closed") {
      const fCard = el("div", "bank-card bank-forms");
      // deposit form
      const df = el("form", "bank-form"); df.setAttribute("aria-label", BANK_TEXT.deposit || "Deposit");
      const dLab = el("label", "bank-label", (BANK_TEXT.deposit || "Deposit") + " ");
      const dAmt = el("input", "suggest-input bank-amt"); dAmt.type = "number"; dAmt.min = "1"; dAmt.step = "1"; dAmt.maxLength = 12; dAmt.autocomplete = "off";
      dAmt.setAttribute("aria-label", BANK_TEXT.amount || "Amount");
      dAmt.placeholder = BANK_TEXT.amount || "Amount";
      const dAll = el("button", "chip bank-all", BANK_TEXT.all || "All"); dAll.type = "button";
      dAll.addEventListener("click", () => { if (carried != null && carried > 0) dAmt.value = String(carried); });
      const dGo = el("button", "chip on", BANK_TEXT.deposit || "Deposit"); dGo.type = "submit";
      dLab.append(dAmt);
      df.append(dLab, dAll, dGo);
      df.addEventListener("submit", (e) => { e.preventDefault(); bankSend("bank_deposit", dAmt.value); });
      fCard.append(df);
      // withdraw form
      const wf = el("form", "bank-form"); wf.setAttribute("aria-label", BANK_TEXT.withdraw || "Withdraw");
      const wLab = el("label", "bank-label", (BANK_TEXT.withdraw || "Withdraw") + " ");
      const wAmt = el("input", "suggest-input bank-amt"); wAmt.type = "number"; wAmt.min = "1"; wAmt.step = "1"; wAmt.maxLength = 12; wAmt.autocomplete = "off";
      wAmt.setAttribute("aria-label", BANK_TEXT.amount || "Amount");
      wAmt.placeholder = BANK_TEXT.amount || "Amount";
      const wAll = el("button", "chip bank-all", BANK_TEXT.all || "All"); wAll.type = "button";
      wAll.addEventListener("click", () => { if (bankBal != null && bankBal > 0) wAmt.value = String(bankBal); });
      const wGo = el("button", "chip on", BANK_TEXT.withdraw || "Withdraw"); wGo.type = "submit";
      wLab.append(wAmt);
      wf.append(wLab, wAll, wGo);
      wf.addEventListener("submit", (e) => { e.preventDefault(); bankSend("bank_withdraw", wAmt.value); });
      fCard.append(wf);
      bankRoot.append(fCard);
    }
    // ---- recent bank transactions ----
    const rCard = el("div", "bank-card");
    rCard.append(el("h3", "room-h", BANK_TEXT.history || "Recent entries"));
    const bankRows = rows.filter((r) => r && (r.kind === "bank_deposit" || r.kind === "bank_withdraw"));
    if (!bankRows.length) {
      rCard.append(el("p", "note", desk === "closed" ? (typeof ACT_TEXT.game_off === "string" ? cleanName(ACT_TEXT.game_off).trim().slice(0, 120) : "The order desk is not open yet.") : (BANK_TEXT.history_empty || "No entries yet.")));
    } else {
      const ul = el("ul", "room-list");
      bankRows.slice(0, 15).forEach((r) => {
        const st = Object.prototype.hasOwnProperty.call(STATUS_TXT, r.status) ? r.status : "unknown";
        const li = el("li", "room-row room-" + st);
        const amt = r.args && r.args.amount ? clean(r.args.amount, 20) : "";
        const label = r.kind === "bank_deposit" ? (BANK_TEXT.entry_deposit || "Deposit {n}").replace("{n}", amt) : (BANK_TEXT.entry_withdraw || "Withdrawal {n}").replace("{n}", amt);
        const ago = ageTxt(r.created_at);
        li.append(el("b", "", label), el("span", "room-st", " \u2014 " + (STATUS_TXT[st] || "Unknown") + (ago ? ", " + ago : "")));
        if (r.result) li.append(el("span", "room-res", " (" + clean(r.result, 120) + ")"));
        ul.append(li);
      });
      rCard.append(ul);
    }
    bankRoot.append(rCard);
  }

  function paint() { paintProfile(); paintBody(); paintBank(); paintDaily(); paintScout(); paintCraft(); paintRally(); paintNotices(); paintTrain(); paintBets(); paintRetreat(); paintErrand(); paintDeeds(); paintBounty(); paintMorality(); paintDropbag(); paintEvents(); paintDiceTable(); paintGuild(); paintPrestige(); paintShadow(); paintEncyclopedia(); paintViewershop(); paintStarter(); paintReputation(); paintGoldSinks(); paintFishing(); paintSpecialize(); paintShadowExtras(); placeStat(); }
  function paintBody() {
    root.replaceChildren();
    if (!session) { formNode = null; partyNode = null; questLogNode = null; statAnchor = null; }
    if (authOn === null && !session) { root.append(el("p", "note", "Checking whether sign-in is open…")); return; }
    if (!session) {
      root.append(el("p", "", "Sign in with your Twitch account to open your room: your hero, your gear and your requests to the town, all in one place."));
      if (authOn === false) { root.append(el("p", "note", "Sign-in is not switched on yet. When it is, the button will appear here. Chat commands still work as before.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      root.append(b, el("p", "note quiet", "This page never sees your Twitch password. It learns your Twitch name and nothing else, and you can sign out at any time."));
      return;
    }
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    const out = el("button", "linkbtn", "Sign out"); out.type = "button"; out.addEventListener("click", logout);
    top.append(document.createTextNode("  ·  "), out); root.append(top);
    const h = myHeroRow(), card = el("div", "room-hero");
    if (h) { const lv = pickNum(h.level); card.append(el("b", "", nameOf(h)), el("span", "", "  " + ((cap(h.species) + " " + cap(h.class)).trim() || "hero") + (lv ? " · level " + lv : ""))); }
    else {
      card.append(el("span", "note", typeof ACT_TEXT.needs_hero === "string" ? cleanName(ACT_TEXT.needs_hero).trim().slice(0, 80) : "No hero under your name on the roll right now."));
      if (desk === "open") {
        const enBtn = el("button", "chip on room-enlist", actLabel("enlist", "Enlist — raise a hero"));
        enBtn.type = "button";
        enBtn.setAttribute("aria-label", "Enlist: raise a new hero under your Twitch name");
        enBtn.addEventListener("click", () => { if (hubQueueEnlist) hubQueueEnlist(); });
        card.append(el("br"), enBtn);
      } else {
        card.append(el("span", "note", " Type !enlist in chat to raise one."));
      }
    }
    root.append(card);
    root.append(el("p", "note", typeof ACT_TEXT.subtitle === "string" ? cleanName(ACT_TEXT.subtitle).trim().slice(0, 120) : "Changes take effect in 15–30 seconds in-game."));
    // H102: Inn section — room tier, chest, store/take/upgrade
    if (h) root.append(innSection(h));
    // H37: the request form sits straight under the hero card, ABOVE the tall sheet, so it is never pushed off-screen;
    // the sheet starts collapsed (the viewer's own toggle still wins afterwards).
    if (desk !== "closed") { if (!formNode) formNode = actionForm(); else formNode.refreshItems(); root.append(formNode); }
    if (!partyNode) partyNode = partyPanel();
    partyNode.refresh(); root.append(partyNode);
    // H89: quest log viewer — after the party card, before equipment
    if (!questLogNode) questLogNode = questLogPanel(); else { const ql2 = questLogPanel(); questLogNode.replaceWith(ql2); questLogNode = ql2; }
    root.append(questLogNode);
    if (h) root.append(myEquipment(h), myInventory(h), mySheet(h));
    root.append(recent());
  }
  function sync() {
    const roomOn = $("room") && $("room").classList.contains("active");
    const bankOn = $("bank") && $("bank").classList.contains("active");
    const dailyOn = $("daily") && $("daily").classList.contains("active");
    const scoutOn = $("scout") && $("scout").classList.contains("active");
    const craftOn = $("craft") && $("craft").classList.contains("active");
    const rallyOn = $("rally") && $("rally").classList.contains("active");
    const on = roomOn || bankOn || dailyOn || scoutOn || craftOn || rallyOn;
    if (on && session && !pollT) { pull(); pollT = setInterval(pull, POLL_MS); }
    if ((!on || !session) && pollT) { clearInterval(pollT); pollT = 0; }
  }

  // Bridge the Supabase session into the Heroes tab's spotlight (H6) and satchel.
  // The Room (H33) and Heroes (H6) used separate auth flows; H6's Device Code client
  // was deleted when the Confidential app replaced it. When the Room has a live session,
  // expose the viewer's Twitch login to the global twLogin so highlightMyHero() and the
  // satchel work without a second sign-in. Guild chat still needs a Twitch OAuth token
  // (twToken) for PRIVMSG, so it stays read-only until a Public app is re-registered.
  function bridgeLogin() {
    if (session && !twLogin) {
      const login = who().toLowerCase();
      if (login && login !== "viewer") {
        twLogin = login;
        highlightMyHero(login);
        try { if (lastSatP) renderSatchel(lastSatP); } catch (e) {}   // the Satchel tab was drawn signed-out before this login arrived
      }
    } else if (!session && twLogin) {
      twLogin = null;    // signed out of the Room — clear the spotlight too
    }
  }

  // (H109: init block relocated after all panel consts to fix paintDaily TDZ)

  // ================================================================ H104: DAILY CHECK-IN PANEL (System 22)
  // The daily check-in: viewers sign in once per day to build a streak. Data from snapshot
  // (hero.daily_streak, hero.daily_total, hero.daily_last, hero.daily_done_today).
  // "unpublished" until daily.gd ships in the engine. No new hub_actions kind added
  // (per hub directive — game build must close 8-kind backlog first). DAILY_TEXT from
  // hub_daily_text (C-342). All DOM through el() — no innerHTML.
  // H147: daily check-in icons — src from page-owned DAILY_ICONS, safe for img.src (security invariant #2)
  var DAILY_ICONS = { done: "web/icons/daily/daily_done.png", missed: "web/icons/daily/daily_missed.png", ready: "web/icons/daily/daily_ready.png", streak: "web/icons/daily/daily_streak.png" };
  function dailyIcon(key) { var src = DAILY_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "daily-icon"; img.width = 20; img.height = 20; return img; }
  const dailyRoot = $("dailyBody"), dailyStat = $("dailyStatus");
  function paintDaily() {
    if (!dailyRoot) return;
    dailyRoot.replaceChildren();
    if (authOn === null && !session) { dailyRoot.append(el("p", "note", "Checking whether sign-in is open\u2026")); return; }
    if (!session) {
      dailyRoot.append(el("p", "", DAILY_TEXT.sign_in || "Sign in to check in"));
      if (authOn === false) { dailyRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      dailyRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    // Signed in
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    dailyRoot.append(top);
    const h = myHeroRow();
    // ---- streak card ----
    const card = el("div", "daily-card");
    card.append(el("h3", "room-h", DAILY_TEXT.title || "Daily check-in"));
    card.append(el("p", "note", DAILY_TEXT.intro || "Come by the hall each day. The ledger keeps count."));
    if (!h) {
      card.append(el("p", "note", DAILY_TEXT.unpublished || "The ledger has not reported in yet."));
      dailyRoot.append(card);
      return;
    }
    // Streak data from snapshot
    const streak = h.daily_streak != null ? +h.daily_streak : null;
    const total = h.daily_total != null ? +h.daily_total : null;
    const best = h.daily_best != null ? +h.daily_best : null;
    const doneToday = h.daily_done_today === true || h.daily_done_today === "true";
    const lastCheckin = h.daily_last != null ? String(h.daily_last) : null;
    if (streak == null && total == null) {
      card.append(el("p", "note", DAILY_TEXT.unpublished || "The ledger has not reported in yet."));
    } else {
      // Streak line
      if (streak != null && streak > 0) {
        const sEl = el("p", "daily-streak");
        const sText = streak === 1 ? (DAILY_TEXT.streak_one || "Streak: 1 day") : (DAILY_TEXT.streak || "Streak: {n} days").replace("{n}", num(streak));
        var dsIco = dailyIcon("streak"); if (dsIco) sEl.append(dsIco);
        sEl.append(el("b", "daily-streak-num", sText));
        sEl.setAttribute("aria-label", (DAILY_TEXT.aria_streak || "Streak of {n} days").replace("{n}", num(streak)));
        card.append(sEl);
      } else {
        card.append(el("p", "daily-streak", DAILY_TEXT.streak_none || "No streak yet. Check in to start one."));
      }
      // Best streak
      if (best != null && best > 0) {
        card.append(el("p", "daily-best", (DAILY_TEXT.best || "Best streak: {n} days").replace("{n}", num(best))));
      }
      // Total days
      if (total != null) {
        card.append(el("p", "daily-total", (DAILY_TEXT.total || "Days checked in: {n}").replace("{n}", num(total))));
      }
      // Last check-in
      if (lastCheckin) {
        card.append(el("p", "daily-last note", (DAILY_TEXT.last || "Last check-in: {date}").replace("{date}", clean(lastCheckin, 30))));
      }
      // Status line
      if (doneToday) {
        var ddIco = dailyIcon("done"); if (ddIco) card.append(ddIco);
        card.append(el("p", "daily-done", DAILY_TEXT.done_today || "You have checked in today. Come back tomorrow."));
      } else {
        var drIco = dailyIcon("ready"); if (drIco) card.append(drIco);
        card.append(el("p", "daily-ready", DAILY_TEXT.ready || "You have not checked in today."));
      }
    }
    dailyRoot.append(card);
    // ---- recent check-in history ----
    const hCard = el("div", "daily-card");
    hCard.append(el("h3", "room-h", DAILY_TEXT.history || "Recent days"));
    const checkinRows = rows.filter((r) => r && r.kind === "checkin");
    if (!checkinRows.length) {
      hCard.append(el("p", "note", desk === "closed" ? (typeof ACT_TEXT.game_off === "string" ? cleanName(ACT_TEXT.game_off).trim().slice(0, 120) : "The order desk is not open yet.") : (DAILY_TEXT.history_empty || "No days recorded yet.")));
    } else {
      const ul = el("ul", "room-list");
      checkinRows.slice(0, 15).forEach((r) => {
        const st = Object.prototype.hasOwnProperty.call(STATUS_TXT, r.status) ? r.status : "unknown";
        const li = el("li", "room-row room-" + st);
        const ago = ageTxt(r.created_at);
        li.append(el("b", "", DAILY_TEXT.checkin_ok || "Checked in"), el("span", "room-st", " \u2014 " + (STATUS_TXT[st] || "Unknown") + (ago ? ", " + ago : "")));
        if (r.result) li.append(el("span", "room-res", " (" + clean(r.result, 120) + ")"));
        ul.append(li);
      });
      hCard.append(ul);
    }
    dailyRoot.append(hCard);
  }

  // ================================================================ H104: SCOUTING PANEL (System 27)
  // Scouting: send a scout ahead and read the report. Data from snapshot
  // (hero.scout_status, hero.scout_report). "unpublished" until scout system ships.
  // No new hub_actions kind added (per hub directive). SCOUT_TEXT from hub_scout_text (C-342).
  // All DOM through el() — no innerHTML.
  // H146: scout location icons — src from page-owned SCOUT_ICONS, safe for img.src (security invariant #2)
  var SCOUT_ICONS = { broken_tower: "web/icons/scout/scout_broken_tower.png", burnt_wood: "web/icons/scout/scout_burnt_wood.png", crag_pass: "web/icons/scout/scout_crag_pass.png", lost: "web/icons/scout/scout_lost.png", mire_edge: "web/icons/scout/scout_mire_edge.png", old_road: "web/icons/scout/scout_old_road.png", pine_hollow: "web/icons/scout/scout_pine_hollow.png", ridgeline: "web/icons/scout/scout_ridgeline.png", scar_approach: "web/icons/scout/scout_scar_approach.png" };
  function scoutIcon(key) { var src = SCOUT_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "scout-icon"; img.width = 24; img.height = 24; return img; }
  const scoutRoot = $("scoutBody"), scoutStat = $("scoutStatus");
  function paintScout() {
    if (!scoutRoot) return;
    scoutRoot.replaceChildren();
    if (authOn === null && !session) { scoutRoot.append(el("p", "note", "Checking whether sign-in is open\u2026")); return; }
    if (!session) {
      scoutRoot.append(el("p", "", SCOUT_TEXT.sign_in || "Sign in to send a scout"));
      if (authOn === false) { scoutRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      scoutRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    scoutRoot.append(top);
    const h = myHeroRow();
    const card = el("div", "scout-card");
    card.append(el("h3", "room-h", SCOUT_TEXT.title || "Scouting"));
    card.append(el("p", "note", SCOUT_TEXT.intro || "A scout goes ahead and reports back. What they find is theirs to tell."));
    if (!h) {
      card.append(el("p", "note", SCOUT_TEXT.unpublished || "The scouts have not reported in yet."));
      scoutRoot.append(card);
      return;
    }
    const scoutStatus = h.scout_status != null ? String(h.scout_status) : null;
    const scoutReport = h.scout_report || null;
    if (scoutStatus == null) {
      card.append(el("p", "note", SCOUT_TEXT.unpublished || "The scouts have not reported in yet."));
    } else {
      if (scoutStatus === "ready") {
        card.append(el("p", "scout-ready", SCOUT_TEXT.ready || "A scout is ready."));
      } else if (scoutStatus === "away") {
        const awayTime = h.scout_return_in != null ? String(h.scout_return_in) : null;
        card.append(el("p", "scout-away", awayTime ? (SCOUT_TEXT.away_for || "Your scout is out. Back in {time}.").replace("{time}", clean(awayTime, 30)) : (SCOUT_TEXT.away || "Your scout is out.")));
      } else if (scoutStatus === "back") {
        card.append(el("p", "scout-back", SCOUT_TEXT.back || "Your scout is back."));
      } else {
        card.append(el("p", "scout-none", SCOUT_TEXT.none || "No scout has gone out yet."));
      }
      if (scoutReport && typeof scoutReport === "object") {
        const rCard = el("div", "scout-report");
        rCard.append(el("h4", "room-h", SCOUT_TEXT.report || "Report"));
        if (scoutReport.heading) { var headKey = String(scoutReport.heading).toLowerCase().replace(/[^a-z_]/g, "_"); var sIco = scoutIcon(headKey); if (sIco) rCard.append(sIco); rCard.append(el("p", "scout-heading", (SCOUT_TEXT.heading || "Where they went") + ": " + clean(String(scoutReport.heading), 60))); }
        if (scoutReport.found) rCard.append(el("p", "", (SCOUT_TEXT.found || "They found: {item}").replace("{item}", clean(String(scoutReport.found), 60))));
        else rCard.append(el("p", "note", SCOUT_TEXT.found_nothing || "They found nothing worth carrying."));
        if (scoutReport.saw) rCard.append(el("p", "", (SCOUT_TEXT.saw || "They saw: {name}").replace("{name}", clean(String(scoutReport.saw), 60))));
        if (scoutReport.danger) {
          const dKey = "danger_" + clean(String(scoutReport.danger), 10);
          const dText = SCOUT_TEXT[dKey] || "";
          if (dText) rCard.append(el("p", "scout-danger", dText));
        }
        if (scoutReport.safe_route) rCard.append(el("p", "", SCOUT_TEXT.safe_route || "A safe way through was marked."));
        if (scoutReport.traps) rCard.append(el("p", "", SCOUT_TEXT.traps || "They found traps on the way."));
        if (scoutReport.tracks) rCard.append(el("p", "", SCOUT_TEXT.tracks || "They found tracks. Something passed here."));
        card.append(rCard);
      }
    }
    scoutRoot.append(card);
    const hCard = el("div", "scout-card");
    hCard.append(el("h3", "room-h", SCOUT_TEXT.history || "Recent reports"));
    const scoutRows = rows.filter((r) => r && r.kind === "scout_check");
    if (!scoutRows.length) {
      hCard.append(el("p", "note", desk === "closed" ? (typeof ACT_TEXT.game_off === "string" ? cleanName(ACT_TEXT.game_off).trim().slice(0, 120) : "The order desk is not open yet.") : (SCOUT_TEXT.history_empty || "No reports yet.")));
    } else {
      const ul = el("ul", "room-list");
      scoutRows.slice(0, 15).forEach((r) => {
        const st = Object.prototype.hasOwnProperty.call(STATUS_TXT, r.status) ? r.status : "unknown";
        const li = el("li", "room-row room-" + st);
        const ago = ageTxt(r.created_at);
        li.append(el("b", "", SCOUT_TEXT.sent_ok || "Scout sent"), el("span", "room-st", " \u2014 " + (STATUS_TXT[st] || "Unknown") + (ago ? ", " + ago : "")));
        if (r.result) li.append(el("span", "room-res", " (" + clean(r.result, 120) + ")"));
        ul.append(li);
      });
      hCard.append(ul);
    }
    scoutRoot.append(hCard);
  }

  // ================================================================ H106: SMITHY PANEL (System 26)
  // The smithy: recipe list, material tracking, crafting status. Data from snapshot
  // (hero.craft_recipes, hero.smithy_level). "unpublished" until crafting system ships.
  // No new hub_actions kind added (per hub directive — game build must close 2-kind
  // backlog first). CRAFT_TEXT from hub_craft_text (C-346). All DOM through el() — no innerHTML.
  // H146: crafting icons — src from page-owned CRAFT_ICONS, safe for img.src (security invariant #2)
  var CRAFT_ICONS = { armour: "web/icons/crafting/craft_armour.png", brew: "web/icons/crafting/craft_brew.png", forge: "web/icons/crafting/craft_forge.png", oil: "web/icons/crafting/craft_oil.png", repair: "web/icons/crafting/craft_repair.png", level_0: "web/icons/crafting/craft_level_0.png", level_1: "web/icons/crafting/craft_level_1.png", level_2: "web/icons/crafting/craft_level_2.png", level_3: "web/icons/crafting/craft_level_3.png", level_4: "web/icons/crafting/craft_level_4.png", level_5: "web/icons/crafting/craft_level_5.png", level_6: "web/icons/crafting/craft_level_6.png", level_7: "web/icons/crafting/craft_level_7.png", level_8: "web/icons/crafting/craft_level_8.png", level_9: "web/icons/crafting/craft_level_9.png" };
  function craftIcon(key) { var src = CRAFT_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "craft-icon"; img.width = 20; img.height = 20; return img; }
  function craftLevelIcon(lvl) { var n = Math.max(0, Math.min(9, Math.floor(+lvl || 0))); return craftIcon("level_" + n); }
  // H149: crafting material art — src from page-owned MATERIAL_ICONS, safe for img.src (security invariant #2)
  var MATERIAL_ICONS = { bell_bronze: "web/icons/materials/bell_bronze.png", bellsteel_bar: "web/icons/materials/bellsteel_bar.png", bone_shard: "web/icons/materials/bone_shard.png", dragon_tooth: "web/icons/materials/dragon_tooth.png", ember_coal: "web/icons/materials/ember_coal.png", guild_steel_ingot: "web/icons/materials/guild_steel_ingot.png", hazel_heartwood: "web/icons/materials/hazel_heartwood.png", iron_ore: "web/icons/materials/iron_ore.png", lamp_glass: "web/icons/materials/lamp_glass.png", linen_thread: "web/icons/materials/linen_thread.png", reed_bundle: "web/icons/materials/reed_bundle.png", rune_slate: "web/icons/materials/rune_slate.png", tanned_hide: "web/icons/materials/tanned_hide.png", timber: "web/icons/materials/timber.png", waxed_cord: "web/icons/materials/waxed_cord.png", wool_cloth: "web/icons/materials/wool_cloth.png", wyrm_scale: "web/icons/materials/wyrm_scale.png" };
  function materialIcon(key) { var src = MATERIAL_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "material-icon"; img.width = 20; img.height = 20; img.loading = "lazy"; return img; }
  const craftRoot = $("craftBody"), craftStat = $("craftStatus");
  function paintCraft() {
    if (!craftRoot) return;
    craftRoot.replaceChildren();
    if (authOn === null && !session) { craftRoot.append(el("p", "note", "Checking whether sign-in is open…")); return; }
    if (!session) {
      craftRoot.append(el("p", "", CRAFT_TEXT.sign_in || "Sign in to see what you can make"));
      if (authOn === false) { craftRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      craftRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    craftRoot.append(top);
    const h = myHeroRow();
    const card = el("div", "craft-card");
    card.append(el("h3", "room-h", CRAFT_TEXT.title || "The Smithy"));
    card.append(el("p", "note", CRAFT_TEXT.intro || "The smith turns ore and timber into gear. Bring the materials and the gold."));
    if (!h) {
      card.append(el("p", "note", CRAFT_TEXT.unpublished || "The smithy has not reported in yet."));
      craftRoot.append(card);
      return;
    }
    const recipes = Array.isArray(h.craft_recipes) ? h.craft_recipes : [];
    const sLevel = h.smithy_level != null ? Number(h.smithy_level) : 0;
    if (sLevel > 0) {
      var cLvlIco = craftLevelIcon(sLevel); if (cLvlIco) card.append(cLvlIco);
      card.append(el("p", "craft-level", (CRAFT_TEXT.smithy_now || "Your smithy is level {level}").replace("{level}", String(sLevel))));
    }
    if (!recipes.length) {
      card.append(el("p", "note", CRAFT_TEXT.recipes_empty || "The smith has no recipes for you yet."));
    } else {
      card.append(el("h4", "room-h", CRAFT_TEXT.recipes || "Recipes"));
      const ul = el("ul", "room-list");
      recipes.slice(0, 30).forEach(function(r) {
        if (!r || typeof r !== "object") return;
        const li = el("li", "room-row");
        const rName = clean(String(r.output || r.name || "unknown"), 60);
        var cTypeKey = r.craft_type ? String(r.craft_type).toLowerCase() : ""; var cTIco = craftIcon(cTypeKey); if (cTIco) li.append(cTIco);
        li.append(el("b", "", (CRAFT_TEXT.output || "Makes: {item}").replace("{item}", rName)));
        if (r.tier != null) li.append(el("span", "craft-tier", " " + (CRAFT_TEXT.tier_line || "Tier {tier}").replace("{tier}", String(r.tier))));
        if (r.cost != null) li.append(el("span", "craft-cost", " — " + (CRAFT_TEXT.cost || "Fee: {gold} gold").replace("{gold}", String(r.cost))));
        if (r.needs_level != null && r.needs_level > sLevel) {
          li.append(el("span", "craft-locked", " — " + (CRAFT_TEXT.smithy_need || "Needs smithy level {level}").replace("{level}", String(r.needs_level))));
        }
        if (r.materials && Array.isArray(r.materials)) {
          const mUl = el("ul", "craft-mats");
          r.materials.slice(0, 10).forEach(function(m) {
            if (!m || typeof m !== "object") return;
            const mLi = el("li", "craft-mat-row");
            var mKey = String(m.name || "").toLowerCase().replace(/[^a-z0-9]+/g, "_").replace(/^_|_$/g, ""); var mIco = materialIcon(mKey); if (mIco) mLi.append(mIco);
            const mName = clean(String(m.name || "material"), 40);
            const have = m.have != null ? Number(m.have) : 0;
            const need = m.need != null ? Number(m.need) : 1;
            mLi.append(el("span", have >= need ? "craft-mat-ok" : "craft-mat-short", (CRAFT_TEXT.material_line || "{material} {have} of {need}").replace("{material}", mName).replace("{have}", String(have)).replace("{need}", String(need))));
            mUl.append(mLi);
          });
          li.append(mUl);
        }
        li.setAttribute("aria-label", (CRAFT_TEXT.aria_recipe || "Recipe for {item}").replace("{item}", rName));
        ul.append(li);
      });
      card.append(ul);
    }
    if (CRAFT_TEXT.found_note) card.append(el("p", "note craft-found", CRAFT_TEXT.found_note));
    craftRoot.append(card);
  }

  // ================================================================ H106: RALLY PANEL (System 23)
  // Community boss raid: everyone joins to fight the same beast. Data from snapshot
  // (town rally fields). "unpublished" until rally system ships.
  // No new hub_actions kind added (per hub directive — game build must close 2-kind
  // backlog first). RALLY_TEXT from hub_rally_text (C-346). All DOM through el() — no innerHTML.
  // H145: rally state icons from art — page-owned constants, never snapshot text.
  var RALLY_ICONS = { called: "web/icons/places/rally_called.png", fighting: "web/icons/places/rally_fighting.png", lapsed: "web/icons/places/rally_lapsed.png", lost: "web/icons/places/rally_lost.png", won: "web/icons/places/rally_won.png" };
  function rallyIcon(key) { var src = RALLY_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "rally-icon"; img.width = 24; img.height = 24; return img; }
  const rallyRoot = $("rallyBody"), rallyStat = $("rallyStatus");
  const rallySay = (m, bad) => {
    if (!rallyStat) return;
    rallyStat.textContent = m || ""; rallyStat.className = "chatstatus" + (bad ? " bad" : "");
    if (m) { try { rallyStat.scrollIntoView({ block: "nearest" }); } catch (e) {} }
  };
  function paintRally() {
    if (!rallyRoot) return;
    rallyRoot.replaceChildren();
    if (authOn === null && !session) { rallyRoot.append(el("p", "note", "Checking whether sign-in is open…")); return; }
    if (!session) {
      rallyRoot.append(el("p", "", RALLY_TEXT.sign_in || "Sign in to join the rally"));
      if (authOn === false) { rallyRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      rallyRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    rallyRoot.append(top);
    const town = typeof snapshot === "object" && snapshot && snapshot.town ? snapshot.town : {};
    const card = el("div", "rally-card");
    card.append(el("h3", "room-h", RALLY_TEXT.title || "Rally"));
    card.append(el("p", "note", RALLY_TEXT.intro || "When a great beast comes for the town, everyone stands together."));
    // H143: read actual rally.gd snapshot fields (rally_boss, rally_hp/rally_hp_max, rally_active, rally_participants)
    const rallyName = town.rally_boss ? clean(String(town.rally_boss), 60) : null;
    const rallyHealth = (town.rally_hp != null && town.rally_hp_max > 0) ? Math.round((Number(town.rally_hp) / Number(town.rally_hp_max)) * 100) : null;
    const rallyTimeSec = town.rally_time != null ? Number(town.rally_time) : null;
    const rallyTime = rallyTimeSec != null ? (Math.floor(rallyTimeSec / 60) + ":" + (rallyTimeSec % 60 < 10 ? "0" : "") + (rallyTimeSec % 60)) : null;
    // H145: rally_state string (won/lost/lapsed) when game-build ships it; until then derive from rally_active boolean.
    const rallyStateStr = typeof town.rally_state === "string" ? town.rally_state.toLowerCase() : null;
    const rallyStatus = rallyStateStr && (rallyStateStr === "won" || rallyStateStr === "lost" || rallyStateStr === "lapsed") ? rallyStateStr : (town.rally_active === true ? "open" : (town.rally_active === false ? "idle" : null));
    if (!rallyName && !rallyStatus) {
      card.append(el("p", "note", RALLY_TEXT.unpublished || "The rally has not reported in yet."));
      rallyRoot.append(card);
      return;
    }
    if (!rallyName) {
      card.append(el("p", "rally-none", RALLY_TEXT.none || "No beast threatens the town."));
      rallyRoot.append(card);
      return;
    }
    // Status line
    const statusMap = { open: "status_open", won: "status_won", lost: "status_lost", lapsed: "status_lapsed" };
    const stKey = statusMap[rallyStatus] || null;
    if (stKey && RALLY_TEXT[stKey]) {
      card.append(el("p", "rally-status rally-st-" + clean(rallyStatus || "unknown", 10), RALLY_TEXT[stKey]));
    }
    // H145: rally state icon — src from page-owned RALLY_ICONS, safe for img.src (security invariant #2)
    { var rIcoKey = (rallyStatus === "open") ? ((town.rally_hp != null && Number(town.rally_hp) < Number(town.rally_hp_max)) ? "fighting" : "called") : (rallyStatus === "won" || rallyStatus === "lost" || rallyStatus === "lapsed") ? rallyStatus : null;
      var rIco = rIcoKey ? rallyIcon(rIcoKey) : null; if (rIco) card.append(rIco); }
    card.append(el("p", "rally-active", (RALLY_TEXT.active || "The town is rallying against {name}.").replace("{name}", rallyName)));
    card.append(el("p", "rally-boss", (RALLY_TEXT.boss || "The beast: {name}").replace("{name}", rallyName)));
    if (rallyHealth != null) {
      const pct = Math.max(0, Math.min(100, rallyHealth));
      const hBar = el("div", "rally-healthbar");
      const hFill = el("div", "rally-healthfill"); hFill.style.width = pct + "%";
      hBar.append(hFill);
      card.append(el("p", "rally-health", (RALLY_TEXT.health || "Its strength: {pct} percent left").replace("{pct}", String(pct))));
      hBar.setAttribute("aria-label", (RALLY_TEXT.aria_health || "{pct} percent strength remaining").replace("{pct}", String(pct)));
      hBar.setAttribute("role", "meter"); hBar.setAttribute("aria-valuemin", "0"); hBar.setAttribute("aria-valuemax", "100"); hBar.setAttribute("aria-valuenow", String(pct));
      card.append(hBar);
    }
    if (rallyTime) card.append(el("p", "rally-time", (RALLY_TEXT.time_left || "Time left: {time}").replace("{time}", rallyTime)));
    // Participant count
    const rallied = town.rally_participants != null ? Number(town.rally_participants) : null; // H143: rally_count → rally_participants
    if (rallied != null) card.append(el("p", "rally-count", (RALLY_TEXT.rallied || "{n} standing in the rally").replace("{n}", String(rallied))));
    // Viewer's own status
    const h = myHeroRow();
    if (h) {
      const myIn = !!h.rally_in; // H143: rally_joined → rally_in
      const myBlows = h.rally_blows != null ? Number(h.rally_blows) : 0;
      card.append(el("p", myIn ? "rally-in" : "rally-out", myIn ? (RALLY_TEXT.you_in || "You are in the rally.") : (RALLY_TEXT.you_out || "You have not joined the rally.")));
      if (myIn && myBlows > 0) card.append(el("p", "rally-blows", (RALLY_TEXT.your_part || "Your blows: {n}").replace("{n}", String(myBlows))));
      // H142: join / leave buttons — only when desk is open and rally is active
      if (desk === "open" && rallyStatus === "open") {
        if (!myIn) {
          const jb = el("button", "chip on rally-join-btn", RALLY_TEXT.join_btn || "Join the rally"); jb.type = "button";
          jb.addEventListener("click", function() { hubRallyJoin(); });
          card.append(jb);
        } else {
          const lb = el("button", "chip rally-leave-btn", RALLY_TEXT.leave_btn || "Leave the rally"); lb.type = "button";
          lb.addEventListener("click", function() { hubRallyLeave(); });
          card.append(lb);
        }
      }
    }
    // Top contributors
    const topList = Array.isArray(town.rally_top) ? town.rally_top : [];
    if (topList.length) {
      const tCard = el("div", "rally-top");
      tCard.append(el("h4", "room-h", RALLY_TEXT.top || "Strongest arms"));
      const ul = el("ul", "room-list");
      topList.slice(0, 10).forEach(function(t) {
        if (!t || typeof t !== "object") return;
        const li = el("li", "room-row");
        li.append(el("span", "", (RALLY_TEXT.party_line || "{name}: {n} blows").replace("{name}", clean(String(t.name || "?"), 25)).replace("{n}", String(t.blows || 0))));
        ul.append(li);
      });
      tCard.append(ul);
      card.append(tCard);
    } else {
      card.append(el("p", "note", RALLY_TEXT.top_empty || "No blows struck yet."));
    }
    if (RALLY_TEXT.reward_note) card.append(el("p", "note rally-reward", RALLY_TEXT.reward_note));
    // Won/lost summary
    if (rallyStatus === "won") { var wIco = rallyIcon("won"); if (wIco) card.append(wIco); if (RALLY_TEXT.won_line) card.append(el("p", "rally-won", RALLY_TEXT.won_line.replace("{name}", rallyName))); }
    if (rallyStatus === "lost") { var lIco = rallyIcon("lost"); if (lIco) card.append(lIco); if (RALLY_TEXT.lost_line) card.append(el("p", "rally-lost", RALLY_TEXT.lost_line.replace("{name}", rallyName))); }
    if (rallyStatus === "lapsed") { var laIco = rallyIcon("lapsed"); if (laIco) card.append(laIco); }
    rallyRoot.append(card);
    // H142: count badge — show rally_count when rally is open
    { const nb = $("nRally"); if (nb) nb.textContent = (rallyStatus === "open" && rallied) ? rallied : ""; }
  }

  // ================================================================ H107: NOTICES PANEL (System 36)
  // Notification log: hero events, town events, quest completions, bank confirmations.
  // Data from snapshot (hero.notices array). "unpublished" until notices system ships.
  // No new hub_actions kind added (per hub directive). NOT_TEXT from
  // hub_notices_text (C-347). All DOM through el() — no innerHTML.
  // H146: notice type icons — src from page-owned NOTIFY_ICONS, safe for img.src (security invariant #2)
  var NOTIFY_ICONS = { achievement: "web/icons/notify/notify_achievement.png", bounty_done: "web/icons/notify/notify_bounty_done.png", bounty_failed: "web/icons/notify/notify_bounty_failed.png", craft_done: "web/icons/notify/notify_craft_done.png", death: "web/icons/notify/notify_death.png", errand_done: "web/icons/notify/notify_errand_done.png", general: "web/icons/notify/notify_general.png", gold_earned: "web/icons/notify/notify_gold_earned.png", item_found: "web/icons/notify/notify_item_found.png", level_up: "web/icons/notify/notify_level_up.png", party_change: "web/icons/notify/notify_party_change.png", quest_done: "web/icons/notify/notify_quest_done.png", raid_survived: "web/icons/notify/notify_raid_survived.png", scout_done: "web/icons/notify/notify_scout_done.png", season_reward: "web/icons/notify/notify_season_reward.png" };
  function notifyIcon(key) { var src = NOTIFY_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "notify-icon"; img.width = 18; img.height = 18; return img; }
  const noticesRoot = $("noticesBody"), noticesStat = $("noticesStatus");
  function paintNotices() {
    if (!noticesRoot) return;
    noticesRoot.replaceChildren();
    if (authOn === null && !session) { noticesRoot.append(el("p", "note", "Checking whether sign-in is open…")); return; }
    if (!session) {
      noticesRoot.append(el("p", "", NOT_TEXT.sign_in || "Sign in to see your notices"));
      if (authOn === false) { noticesRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      noticesRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    noticesRoot.append(top);
    const h = myHeroRow();
    const notices = (h && Array.isArray(h.notices)) ? h.notices : [];
    const card = el("div", "notice-card");
    card.append(el("h3", "room-h", NOT_TEXT.title || "Notices"));
    if (NOT_TEXT.subtitle) card.append(el("p", "note", NOT_TEXT.subtitle));
    if (!h) {
      card.append(el("p", "note", NOT_TEXT.unpublished || "Notices have not been published yet."));
      noticesRoot.append(card);
      return;
    }
    // Unread count
    const unread = notices.filter(function(n) { return n && typeof n === "object" && !n.read; }).length;
    { const nb = $("nNotices"); if (nb) nb.textContent = unread ? unread : ""; }
    if (unread === 0) {
      card.append(el("p", "notice-allread", NOT_TEXT.all_read || "All caught up — no unread notices."));
    } else if (unread === 1) {
      card.append(el("p", "notice-unread", NOT_TEXT.unread_one || "1 unread notice"));
    } else {
      card.append(el("p", "notice-unread", (NOT_TEXT.unread_n || "{n} unread notices").replace("{n}", String(unread))));
    }
    if (notices.length === 0) {
      card.append(el("p", "note", NOT_TEXT.empty || "No notices yet."));
      noticesRoot.append(card);
      return;
    }
    // Kind labels
    const kindLabels = {
      hero: NOT_TEXT.kind_hero || "Hero",
      party: NOT_TEXT.kind_party || "Party",
      town: NOT_TEXT.kind_town || "Town",
      quest: NOT_TEXT.kind_quest || "Quest",
      bank: NOT_TEXT.kind_bank || "Bank"
    };
    const ul = el("ul", "room-list notice-list");
    notices.slice(0, 30).forEach(function(n) {
      if (!n || typeof n !== "object") return;
      const li = el("li", n.read ? "room-row notice-read" : "room-row notice-new");
      const kind = n.kind ? clean(String(n.kind), 20) : "note";
      var nType = n.notify_type ? String(n.notify_type).toLowerCase() : ""; var nIco = notifyIcon(nType) || notifyIcon("general"); if (nIco) li.append(nIco);
      const kindLabel = kindLabels[kind] || kind;
      li.append(el("span", "notice-kind", "[" + kindLabel + "]"));
      const msg = n.text ? clean(String(n.text), 200) : (NOT_TEXT.note || "…");
      li.append(el("span", "notice-msg", " " + msg));
      if (n.ago) li.append(el("span", "notice-ago", " " + clean(String(n.ago), 30)));
      ul.append(li);
    });
    card.append(ul);
    noticesRoot.append(card);
  }

  // ================================================================ H107: TRAINING PANEL (Systems 14/17)
  // Training yard: viewers learn moves in order, pick up a starter kit, and graduate.
  // Data from snapshot (hero.training fields). "unpublished" until training system ships.
  // No new hub_actions kind added (per hub directive). TRAIN_TEXT from
  // hub_training_text (C-347). All DOM through el() — no innerHTML.
  // H146: training status icons — src from page-owned TRAIN_ICONS, safe for img.src (security invariant #2)
  var TRAIN_ICONS = { enrolled: "web/icons/training/train_enrolled.png", graduated: "web/icons/training/train_graduated.png", lesson: "web/icons/training/train_lesson.png", skipped: "web/icons/training/train_skipped.png" };
  function trainIcon(key) { var src = TRAIN_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "train-icon"; img.width = 20; img.height = 20; return img; }
  const trainRoot = $("trainBody"), trainStat = $("trainStatus");
  function paintTrain() {
    if (!trainRoot) return;
    trainRoot.replaceChildren();
    if (authOn === null && !session) { trainRoot.append(el("p", "note", "Checking whether sign-in is open…")); return; }
    if (!session) {
      trainRoot.append(el("p", "", TRAIN_TEXT.sign_in || "Sign in to enter the training yard"));
      if (authOn === false) { trainRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      trainRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    trainRoot.append(top);
    const h = myHeroRow();
    const card = el("div", "train-card");
    card.append(el("h3", "room-h", TRAIN_TEXT.title || "Training Yard"));
    card.append(el("p", "note", TRAIN_TEXT.intro || "Learn the ways of the sword before you venture out."));
    if (!h) {
      card.append(el("p", "note", TRAIN_TEXT.unpublished || "The training yard has not opened yet."));
      trainRoot.append(card);
      return;
    }
    // Training status: in/out
    const tStatus = h.training_status ? clean(String(h.training_status), 20) : null;
    if (tStatus === "here" || tStatus === "in") {
      card.append(el("p", "train-here", TRAIN_TEXT.here || "You are in the training yard."));
    } else {
      card.append(el("p", "train-away", TRAIN_TEXT.away || "You are not in the training yard."));
    }
    // Lessons checklist
    const lessons = [
      { key: "move", label: TRAIN_TEXT.lesson_move || "Movement" },
      { key: "strike", label: TRAIN_TEXT.lesson_strike || "Striking" },
      { key: "guard", label: TRAIN_TEXT.lesson_guard || "Guarding" },
      { key: "potion", label: TRAIN_TEXT.lesson_potion || "Potions" },
      { key: "gear", label: TRAIN_TEXT.lesson_gear || "Gear" },
      { key: "party", label: TRAIN_TEXT.lesson_party || "Parties" }
    ];
    const doneLessons = (h.training_done && typeof h.training_done === "object") ? h.training_done : {};
    const lessCard = el("div", "train-lessons");
    lessCard.append(el("h4", "room-h", TRAIN_TEXT.lesson_title || "Lessons"));
    const totalDone = lessons.filter(function(l) { return !!doneLessons[l.key]; }).length;
    lessCard.append(el("p", "note", (TRAIN_TEXT.lesson_count || "{done} of {total} complete").replace("{done}", String(totalDone)).replace("{total}", String(lessons.length))));
    const ul = el("ul", "room-list train-list");
    lessons.forEach(function(l) {
      const done = !!doneLessons[l.key];
      const li = el("li", done ? "room-row train-done" : "room-row train-todo");
      var tLIco = trainIcon(done ? "lesson" : "skipped"); if (tLIco) li.append(tLIco);
      li.append(el("span", "", (done ? "✓ " : "○ ") + l.label));
      ul.append(li);
    });
    lessCard.append(ul);
    card.append(lessCard);
    // Starter kit
    const kitCard = el("div", "train-kit");
    kitCard.append(el("h4", "room-h", TRAIN_TEXT.kit_title || "Starter Kit"));
    const kitTaken = !!h.training_kit;
    if (kitTaken) {
      kitCard.append(el("p", "train-kit-taken", TRAIN_TEXT.kit_taken || "Kit collected."));
    } else {
      kitCard.append(el("p", "train-kit-ready", TRAIN_TEXT.kit_ready || "A starter kit awaits you."));
    }
    if (TRAIN_TEXT.kit_note) kitCard.append(el("p", "note", TRAIN_TEXT.kit_note));
    card.append(kitCard);
    // Graduation
    if (totalDone >= lessons.length) {
      var gradIco = trainIcon("graduated"); if (gradIco) card.append(gradIco);
      card.append(el("p", "train-graduate", TRAIN_TEXT.graduate || "You have completed all lessons!"));
      if (TRAIN_TEXT.graduate_hint) card.append(el("p", "note train-grad-hint", TRAIN_TEXT.graduate_hint));
    }
    // Pending state
    if (h.training_pending) {
      card.append(el("p", "note train-pending", TRAIN_TEXT.pending || "A lesson is in progress…"));
    }
    trainRoot.append(card);
  }

  // ================================================================ H108: BETS PANEL (System 31)
  // Betting ledger: wager gold on how a dungeon band fares. Open bets,
  // settled bets, your active wager. Data from snapshot (hero.bets array +
  // town bets_open / bets_settled). "unpublished" until bets system ships.
  // No new hub_actions kind added (per hub directive). BETS_TEXT from
  // hub_bets_text (C-347). All DOM through el() — no innerHTML.
  // H134: bet state icons from art Icons-27 — page-owned constants, never snapshot text.
  var BET_ICONS = { open: "web/icons/bets/bet_open.png", closed: "web/icons/bets/bet_closed.png", won: "web/icons/bets/bet_won.png", lost: "web/icons/bets/bet_lost.png", push: "web/icons/bets/bet_push.png" };
  function betIcon(key) { var src = BET_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "bets-icon"; img.width = 20; img.height = 20; return img; }
  const betsRoot = $("betsBody"), betsStat = $("betsStatus");
  function paintBets() {
    if (!betsRoot) return;
    betsRoot.replaceChildren();
    if (authOn === null && !session) { betsRoot.append(el("p", "note", "Checking whether sign-in is open…")); return; }
    if (!session) {
      betsRoot.append(el("p", "", BETS_TEXT.sign_in || "Sign in to place a bet"));
      if (authOn === false) { betsRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      betsRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    betsRoot.append(top);
    const h = myHeroRow();
    const card = el("div", "bets-card");
    card.append(el("h3", "room-h", BETS_TEXT.title || "Bets"));
    card.append(el("p", "note", BETS_TEXT.intro || "Wager gold on how a band fares. The town holds the stake until the outcome is known."));
    if (!h) {
      card.append(el("p", "note", BETS_TEXT.unpublished || "The betting ledger has not reported in yet."));
      betsRoot.append(card);
      return;
    }
    // Open bets from town snapshot
    const t = last;
    const openBets = (t && Array.isArray(t.bets_open)) ? t.bets_open : [];
    const openCard = el("div", "bets-open");
    openCard.append(el("h4", "room-h", BETS_TEXT.open || "Open bets"));
    if (openBets.length === 0) {
      openCard.append(el("p", "note", BETS_TEXT.open_empty || "No bets are open."));
    } else {
      const ul = el("ul", "room-list bets-list");
      openBets.slice(0, 20).forEach(function(bet) {
        if (!bet || typeof bet !== "object") return;
        const li = el("li", "room-row bets-row");
        var bIco = betIcon(bet.closed ? "closed" : "open");
        if (bIco) li.append(bIco);
        const subj = bet.name ? clean(String(bet.name), 40) : "?";
        li.append(el("b", "bets-subj", (BETS_TEXT.subject || "On: {name}").replace("{name}", subj)));
        if (bet.odds != null) li.append(el("span", "bets-odds", " " + (BETS_TEXT.odds || "Pays {odds} to 1").replace("{odds}", String(bet.odds))));
        if (bet.pool != null) li.append(el("span", "bets-pool", " " + (BETS_TEXT.pool || "In the pot: {gold} gold").replace("{gold}", String(bet.pool))));
        if (bet.closes) li.append(el("span", "bets-closes", " " + (BETS_TEXT.closes || "Bets close in {time}.").replace("{time}", clean(String(bet.closes), 30))));
        if (bet.closed) li.append(el("span", "bets-closed-now", " " + (BETS_TEXT.closed_now || "Bets are closed.")));
        ul.append(li);
      });
      openCard.append(ul);
    }
    card.append(openCard);
    // Your active bet
    const myBets = (h.bets && Array.isArray(h.bets)) ? h.bets : [];
    if (myBets.length > 0) {
      const myCard = el("div", "bets-mine");
      myCard.append(el("h4", "room-h", BETS_TEXT.your_bet ? "Your bets" : "Your bets"));
      myBets.slice(0, 10).forEach(function(mb) {
        if (!mb || typeof mb !== "object") return;
        const pick = mb.pick ? clean(String(mb.pick), 20) : "?";
        const gold = mb.gold != null ? String(mb.gold) : "?";
        myCard.append(el("p", "bets-mybet", (BETS_TEXT.your_bet || "Your bet: {gold} gold on {pick}").replace("{gold}", gold).replace("{pick}", pick)));
      });
      card.append(myCard);
    }
    // Settled bets
    const settled = (t && Array.isArray(t.bets_settled)) ? t.bets_settled : [];
    if (settled.length > 0) {
      const sCard = el("div", "bets-settled");
      sCard.append(el("h4", "room-h", BETS_TEXT.closed || "Settled bets"));
      const sul = el("ul", "room-list bets-list");
      settled.slice(0, 10).forEach(function(sb) {
        if (!sb || typeof sb !== "object") return;
        const li = el("li", "room-row bets-row bets-done");
        var sIco = betIcon(sb.result === "won" ? "won" : sb.result === "lost" ? "lost" : sb.result === "push" ? "push" : "closed");
        if (sIco) li.append(sIco);
        const subj = sb.name ? clean(String(sb.name), 40) : "?";
        li.append(el("b", "bets-subj", (BETS_TEXT.subject || "On: {name}").replace("{name}", subj)));
        if (sb.result === "won") li.append(el("span", "bets-won", " " + (BETS_TEXT.won || "You won {gold} gold.").replace("{gold}", String(sb.gold || 0))));
        else if (sb.result === "lost") li.append(el("span", "bets-lost", " " + (BETS_TEXT.lost || "You lost {gold} gold.").replace("{gold}", String(sb.gold || 0))));
        else if (sb.result === "push") li.append(el("span", "bets-push", " " + (BETS_TEXT.push || "No result. Your stake is returned.")));
        sul.append(li);
      });
      sCard.append(sul);
      card.append(sCard);
    }
    if (BETS_TEXT.note) card.append(el("p", "note bets-note", BETS_TEXT.note));
    betsRoot.append(card);
    // H135: count badge on the Bets tab
    { const nb = $("nBets"); if (nb) nb.textContent = openBets.length ? openBets.length : ""; }
  }

  // ================================================================ H108: RETREAT PANEL (System 24)
  // Retreat: a hero in the scar can fall back to town, keeping what they carry.
  // Data from snapshot (hero.retreat fields: retreat_ready, retreat_cooldown,
  // retreat_in_scar, retreat_party, retreat_cost). "unpublished" until retreat
  // system ships. No new hub_actions kind added (per hub directive). RET_TEXT
  // from hub_retreat_text (C-347). All DOM through el() — no innerHTML.
  // H147: retreat icons — src from page-owned RETREAT_ICONS, safe for img.src (security invariant #2)
  var RETREAT_ICONS = { horn: "web/icons/retreat/retreat_horn.png", rearguard: "web/icons/retreat/retreat_rearguard.png", rout: "web/icons/retreat/retreat_rout.png", safe: "web/icons/retreat/retreat_safe.png" };
  function retreatIcon(key) { var src = RETREAT_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "retreat-icon"; img.width = 22; img.height = 22; return img; }
  const retRoot = $("retreatBody"), retStat = $("retreatStatus");
  function paintRetreat() {
    if (!retRoot) return;
    retRoot.replaceChildren();
    if (authOn === null && !session) { retRoot.append(el("p", "note", "Checking whether sign-in is open…")); return; }
    if (!session) {
      retRoot.append(el("p", "", RET_TEXT.sign_in || "Sign in to call a retreat"));
      if (authOn === false) { retRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      retRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    retRoot.append(top);
    const h = myHeroRow();
    const card = el("div", "retreat-card");
    card.append(el("h3", "room-h", RET_TEXT.title || "Retreat"));
    card.append(el("p", "note", RET_TEXT.intro || "A hero who turns back keeps what they carry. A hero who is caught keeps nothing."));
    if (!h) {
      card.append(el("p", "note", RET_TEXT.unpublished || "The retreat ledger has not reported in yet."));
      retRoot.append(card);
      return;
    }
    // Retreat status
    const inScar = !!h.retreat_in_scar;
    const ready = !!h.retreat_ready;
    const cooldown = h.retreat_cooldown ? clean(String(h.retreat_cooldown), 30) : null;
    const isParty = !!h.retreat_party;
    const cost = h.retreat_cost != null ? h.retreat_cost : null;
    if (!inScar) {
      var rsIco = retreatIcon("safe"); if (rsIco) card.append(rsIco);
      card.append(el("p", "retreat-unavail", RET_TEXT.unavailable || "You are not in the scar. There is nothing to fall back from."));
    } else if (cooldown) {
      var rrIco = retreatIcon("rout"); if (rrIco) card.append(rrIco);
      card.append(el("p", "retreat-cd", (RET_TEXT.cooldown || "You can fall back again in {time}.").replace("{time}", cooldown)));
    } else if (ready) {
      var rhIco = retreatIcon("horn"); if (rhIco) card.append(rhIco);
      card.append(el("p", "retreat-ready", RET_TEXT.ready || "You can fall back."));
    }
    // Party vs solo
    if (inScar) {
      if (isParty) {
        var rgIco = retreatIcon("rearguard"); if (rgIco) card.append(rgIco);
        card.append(el("p", "retreat-party", RET_TEXT.party_note || "Your band goes with you. Everyone is called back together."));
      } else {
        card.append(el("p", "retreat-solo", RET_TEXT.solo_note || "You go back alone."));
      }
    }
    // Cost
    if (inScar && cost != null) {
      if (cost === 0) {
        card.append(el("p", "retreat-cost", RET_TEXT.cost_free || "No cost."));
      } else {
        card.append(el("p", "retreat-cost", (RET_TEXT.cost || "Cost: {gold} gold").replace("{gold}", String(cost))));
      }
    }
    // Keeps / loses
    if (inScar) {
      card.append(el("p", "note", RET_TEXT.keeps || "You keep what you carry."));
      card.append(el("p", "note", RET_TEXT.loses || "The floor's finds so far stay below."));
    }
    // Pending state
    if (h.retreat_pending) {
      card.append(el("p", "note retreat-pending", RET_TEXT.pending || "Sent. The captain will call you back when the game next checks in."));
    }
    retRoot.append(card);
  }

  // ================================================================ H110: ERRAND / JOBS PANEL (System 15)
  // Town jobs board: carry, message, help. Hero takes one job at a time.
  // Data from snapshot: town.errand_board.posted[] + hero errand fields.
  // hub_actions kind: errand_accept. ERRAND_TEXT from hub_errand_text (C-347).
  // All DOM through el() — no innerHTML.
  // H140: errand kind + status icons from art Icons-28 — page-owned constants, never snapshot text.
  var ERRAND_ICONS = { carry: "web/icons/errands/errand_carry.png", done: "web/icons/errands/errand_done.png", help: "web/icons/errands/errand_help.png", message: "web/icons/errands/errand_message.png", open: "web/icons/errands/errand_open.png", taken: "web/icons/errands/errand_taken.png" };
  function errandIcon(key) { var src = ERRAND_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "errand-icon"; img.width = 20; img.height = 20; return img; }
  const errandRoot = $("errandBody"), errandStat = $("errandStatus");
  function paintErrand() {
    if (!errandRoot) return;
    errandRoot.replaceChildren();
    if (authOn === null && !session) { errandRoot.append(el("p", "note", "Checking whether sign-in is open…")); return; }
    if (!session) {
      errandRoot.append(el("p", "", ERRAND_TEXT.sign_in || "Sign in to take a job"));
      if (authOn === false) { errandRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      errandRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    errandRoot.append(top);
    const h = myHeroRow();
    const card = el("div", "errand-card");
    card.append(el("h3", "room-h", ERRAND_TEXT.title || "Town jobs"));
    card.append(el("p", "note", ERRAND_TEXT.intro || "The town pays small coin for small work. No fighting. Take one job at a time."));
    if (!h) {
      card.append(el("p", "note", ERRAND_TEXT.unpublished || "The job board has not reported in yet."));
      errandRoot.append(card);
      return;
    }
    // Current errand (hero-level fields)
    const curName = h.errand ? clean(String(h.errand), 60) : "";
    const curKind = h.errand_kind ? clean(String(h.errand_kind), 20) : "";
    const curGiver = h.errand_giver ? clean(String(h.errand_giver), 40) : "";
    const curTotal = typeof h.errand_total === "number" ? h.errand_total : 0;
    const curDone = !!h.errand_done;
    if (curName) {
      const curCard = el("div", "errand-current");
      curCard.append(el("h4", "room-h", ERRAND_TEXT.current || "Your job"));
      const pLine = (ERRAND_TEXT.progress || "{job} for {giver}.").replace("{job}", curName).replace("{giver}", curGiver || "someone");
      curCard.append(el("p", "errand-progress", pLine));
      if (curKind) {
        var curIco = errandIcon(curKind);
        if (curIco) curCard.append(curIco);
        const kindKey = "kind_" + curKind;
        const kindLabel = ERRAND_TEXT[kindKey] || curKind;
        curCard.append(el("span", "errand-kind tag", kindLabel));
      }
      if (curDone) {
        var doneIco = errandIcon("done");
        if (doneIco) curCard.append(doneIco);
        curCard.append(el("p", "note errand-done", (ERRAND_TEXT.status_done || "Done")));
        // "Hand in" button — file complete via errand_accept (the engine reads it)
        const hBtn = el("button", "chip on", ERRAND_TEXT.complete || "Hand in"); hBtn.type = "button";
        hBtn.addEventListener("click", () => {
          if (errandQueueAccept && errandQueueAccept(curName)) {
            if (errandStat) errandStat.textContent = ERRAND_TEXT.pending || "Sent. The clerk will note it when the game next checks in.";
          }
        });
        curCard.append(hBtn);
      } else {
        curCard.append(el("p", "note", (ERRAND_TEXT.err_notyet || "The work is not done yet.")));
      }
      card.append(curCard);
    } else {
      card.append(el("p", "note", ERRAND_TEXT.current_none || "You have no job."));
    }
    // Job board from town snapshot
    const t = last;
    const board = (t && t.errand_board && typeof t.errand_board === "object") ? t.errand_board : null;
    const posted = (board && Array.isArray(board.posted)) ? board.posted : [];
    { const nb = $("nJobs"); if (nb) nb.textContent = posted.length ? posted.length : ""; }
    const boardCard = el("div", "errand-board");
    boardCard.append(el("h4", "room-h", ERRAND_TEXT.board || "Jobs on offer"));
    if (posted.length === 0) {
      boardCard.append(el("p", "note", ERRAND_TEXT.board_empty || "No jobs on offer just now. Check back later."));
    } else {
      const ul = el("ul", "room-list errand-list");
      posted.slice(0, 10).forEach(function(job) {
        if (!job || typeof job !== "object") return;
        const title = job.title ? clean(String(job.title), 60) : (job.id ? clean(String(job.id), 60) : "?");
        const giver = job.giver ? clean(String(job.giver), 40) : "";
        const pay = job.pay_band ? clean(String(job.pay_band), 20) : (job.offer ? clean(String(job.offer), 20) : "");
        const kind = job.kind ? clean(String(job.kind), 20) : "";
        const li = el("li", "room-row errand-row");
        li.setAttribute("aria-label", (ERRAND_TEXT.aria_job || "Job: {job}, from {giver}").replace("{job}", title).replace("{giver}", giver));
        if (kind) { var jIco = errandIcon(kind); if (jIco) li.append(jIco); }
        li.append(el("b", "errand-title", title));
        if (giver) li.append(el("span", "errand-giver", " " + (ERRAND_TEXT.giver || "From {giver}").replace("{giver}", giver)));
        if (pay) li.append(el("span", "errand-pay", " " + (ERRAND_TEXT.pay || "Pay: {pay}").replace("{pay}", pay)));
        if (kind) {
          const kindKey = "kind_" + kind;
          const kindLabel = ERRAND_TEXT[kindKey] || kind;
          li.append(el("span", "errand-kind tag", kindLabel));
        }
        // Accept button (only if hero has no current errand)
        if (!curName) {
          const aBtn = el("button", "chip on errand-take", ERRAND_TEXT.accept || "Take the job"); aBtn.type = "button";
          aBtn.addEventListener("click", () => {
            if (errandQueueAccept && errandQueueAccept(title)) {
              if (errandStat) errandStat.textContent = ERRAND_TEXT.pending || "Sent. The clerk will note it when the game next checks in.";
            }
          });
          li.append(aBtn);
        }
        ul.append(li);
      });
      boardCard.append(ul);
    }
    card.append(boardCard);
    // Total jobs done
    if (curTotal > 0) {
      card.append(el("p", "note errand-total", (ERRAND_TEXT.total || "Jobs done: {n}").replace("{n}", String(curTotal))));
    }
    // Pending errand_accept requests in queue
    const pending = rows.filter((r) => r.kind === "errand_accept" && r.status === "queued");
    if (pending.length > 0) {
      card.append(el("p", "note", ERRAND_TEXT.pending || "Sent. The clerk will note it when the game next checks in."));
    }
    errandRoot.append(card);
  }


  // H112: Bounty Board panel (System 28). Read-only until engine System 28 lands.
  // No new hub_actions kind. Data from snapshot (town bounty_board + hero bounty fields).
  // BOUNTY_TEXT from hub_bounty_text (C-342). All DOM through el() — no innerHTML.
  // H146: bounty icons — src from page-owned BOUNTY_ICONS, safe for img.src (security invariant #2)
  var BOUNTY_ICONS = { clear_ten: "web/icons/bounty/bounty_clear_ten.png", clear_thirty: "web/icons/bounty/bounty_clear_thirty.png", clear_three: "web/icons/bounty/bounty_clear_three.png", craft_five: "web/icons/bounty/bounty_craft_five.png", craft_twenty: "web/icons/bounty/bounty_craft_twenty.png", errand_five: "web/icons/bounty/bounty_errand_five.png", errand_twenty: "web/icons/bounty/bounty_errand_twenty.png", scout_ten: "web/icons/bounty/bounty_scout_ten.png", scout_three: "web/icons/bounty/bounty_scout_three.png", slay_fifty: "web/icons/bounty/bounty_slay_fifty.png", slay_hundred: "web/icons/bounty/bounty_slay_hundred.png", slay_ten: "web/icons/bounty/bounty_slay_ten.png", streak_five: "web/icons/bounty/bounty_streak_five.png" };
  function bountyIcon(key) { var src = BOUNTY_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "bounty-icon"; img.width = 22; img.height = 22; return img; }
  const bountyRoot = $("bountyBody"), bountyStat = $("bountyStatus");
  function paintBounty() {
    if (!bountyRoot) return;
    bountyRoot.replaceChildren();
    if (authOn === null && !session) { bountyRoot.append(el("p", "note", "Checking whether sign-in is open\u2026")); return; }
    if (!session) {
      bountyRoot.append(el("p", "", BOUNTY_TEXT.sign_in || "Sign in to read the bounties"));
      if (authOn === false) { bountyRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      bountyRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    bountyRoot.append(top);
    const h = myHeroRow();
    const card = el("div", "bounty-card");
    card.append(el("h3", "room-h", BOUNTY_TEXT.title || "Bounty board"));
    card.append(el("p", "note", BOUNTY_TEXT.intro || "A bounty is a price on a head. Whoever brings it down collects."));
    if (!h) {
      card.append(el("p", "note", BOUNTY_TEXT.unpublished || "The board has not reported in yet."));
      bountyRoot.append(card);
      return;
    }
    // Open bounties from town snapshot
    const t = last;
    const board = (t && t.bounty_board && typeof t.bounty_board === "object") ? t.bounty_board : null;
    const posted = (board && Array.isArray(board.posted)) ? board.posted : [];
    const openCard = el("div", "bounty-open");
    openCard.append(el("h4", "room-h", BOUNTY_TEXT.open || "Open bounties"));
    if (posted.length === 0) {
      openCard.append(el("p", "note", BOUNTY_TEXT.open_empty || "No bounties are posted."));
    } else {
      const ul = el("ul", "room-list bounty-list");
      posted.slice(0, 15).forEach(function(bounty) {
        if (!bounty || typeof bounty !== "object") return;
        const target = bounty.target ? clean(String(bounty.target), 40) : "???";
        const where = bounty.where ? clean(String(bounty.where), 40) : "";
        const reward = bounty.reward != null ? clean(String(bounty.reward), 20) : "";
        const poster = bounty.posted_by ? clean(String(bounty.posted_by), 40) : "";
        const expires = bounty.expires ? clean(String(bounty.expires), 30) : "";
        const status = bounty.status ? clean(String(bounty.status), 20) : "open";
        const claimed = bounty.claimed_by ? clean(String(bounty.claimed_by), 40) : "";
        const li = el("li", "room-row bounty-row");
        li.setAttribute("aria-label", (BOUNTY_TEXT.aria_bounty || "Bounty on {name}, {gold} gold").replace("{name}", target).replace("{gold}", reward));
        var bTypeKey = bounty.bounty_type ? String(bounty.bounty_type).toLowerCase() : ""; var bIco = bountyIcon(bTypeKey); if (bIco) li.append(bIco);
        li.append(el("b", "bounty-target", (BOUNTY_TEXT.target || "Target: {name}").replace("{name}", target)));
        if (where) li.append(el("span", "bounty-where note", " " + (BOUNTY_TEXT.where || "Last seen: {place}").replace("{place}", where)));
        if (reward) li.append(el("span", "bounty-reward", " " + (BOUNTY_TEXT.reward || "Reward: {gold} gold").replace("{gold}", reward)));
        if (poster) li.append(el("span", "bounty-poster note", " " + (BOUNTY_TEXT.posted_by || "Posted by {name}").replace("{name}", poster)));
        if (expires) li.append(el("span", "bounty-expires note", " " + (BOUNTY_TEXT.expires || "Stands for {time}.").replace("{time}", expires)));
        // Status badge
        const statusKey = "status_" + status;
        const statusLabel = BOUNTY_TEXT[statusKey] || status;
        const badge = el("span", "bounty-status tag", statusLabel);
        if (status === "claimed" && claimed) {
          li.append(el("span", "bounty-claimed note", " " + (BOUNTY_TEXT.claimed_by || "Claimed by {name}").replace("{name}", claimed)));
        }
        li.append(badge);
        ul.append(li);
      });
      openCard.append(ul);
    }
    card.append(openCard);
    // Post note (read-only reminder — no post action until engine System 28 lands)
    card.append(el("p", "note bounty-post-note", BOUNTY_TEXT.post_note || "The reward leaves your purse when you post. It is paid out when the target falls."));
    // History from hero snapshot
    const heroHistory = (h.bounties && Array.isArray(h.bounties)) ? h.bounties : null;
    if (heroHistory != null) {
      const histCard = el("div", "bounty-history");
      histCard.append(el("h4", "room-h", BOUNTY_TEXT.history || "Recent bounties"));
      if (heroHistory.length === 0) {
        histCard.append(el("p", "note", BOUNTY_TEXT.history_empty || "No bounties yet."));
      } else {
        const hul = el("ul", "room-list bounty-list");
        heroHistory.slice(0, 10).forEach(function(b) {
          if (!b || typeof b !== "object") return;
          const bTarget = b.target ? clean(String(b.target), 40) : "???";
          const bReward = b.reward != null ? clean(String(b.reward), 20) : "";
          const bStatus = b.status ? clean(String(b.status), 20) : "";
          const li = el("li", "room-row bounty-row bounty-hist-row");
          li.append(el("b", "bounty-target", bTarget));
          if (bReward) li.append(el("span", "bounty-reward", " " + (BOUNTY_TEXT.reward || "Reward: {gold} gold").replace("{gold}", bReward)));
          if (bStatus) {
            const sKey = "status_" + bStatus;
            li.append(el("span", "bounty-status tag", BOUNTY_TEXT[sKey] || bStatus));
          }
          hul.append(li);
        });
        histCard.append(hul);
      }
      card.append(histCard);
    }
    bountyRoot.append(card);
    // H135: count badge on the Bounties tab
    { const nb = $("nBounty"); if (nb) nb.textContent = posted.length ? posted.length : ""; }
  }



  // H113: Name in Town panel (System 44). Morality alignment, shadow hall, jail.
  // Read-only until engine System 44 actions land (shift, join/leave shadow hall).
  // MORALITY_TEXT from hub_morality_text (C-353). All DOM through el() — no innerHTML.
  const moralityRoot = moralityBody, moralityStat = moralityStatus;
  const ALIGN_TIERS = ["shadow", "shady", "neutral", "good", "virtuous"];
  const ALIGN_ICONS = { shadow: "web/icons/places/align_shadow.png", shady: "web/icons/places/align_shady.png", neutral: "web/icons/places/align_neutral.png", good: "web/icons/places/align_good.png", virtuous: "web/icons/places/align_virtuous.png" };
  function paintMorality() {
    if (!moralityRoot) return;
    moralityRoot.replaceChildren();
    if (authOn === null && !session) { moralityRoot.append(el("p", "note", "Checking whether sign-in is open\u2026")); return; }
    if (!session) {
      moralityRoot.append(el("p", "", MORALITY_TEXT.sign_in || "Sign in to see your name in town"));
      if (authOn === false) { moralityRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      moralityRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    moralityRoot.append(top);
    const h = myHeroRow();
    const card = el("div", "morality-card");
    card.append(el("h3", "room-h", MORALITY_TEXT.title || "Name in Town"));
    card.append(el("p", "note", MORALITY_TEXT.intro || "Every deed is counted. Kind ones and cruel ones. The town keeps the sum and treats you by it."));
    if (!h) {
      card.append(el("p", "note", MORALITY_TEXT.unpublished || "The town's ledger has not reported in yet."));
      moralityRoot.append(card);
      return;
    }
    // Alignment tier from hero snapshot
    const rawAlign = h.alignment != null ? String(h.alignment).toLowerCase() : "";
    const tier = ALIGN_TIERS.indexOf(rawAlign) >= 0 ? rawAlign : "neutral";
    const tierKey = "tier_" + tier;
    const tierLabel = MORALITY_TEXT[tierKey] || tier.charAt(0).toUpperCase() + tier.slice(1);
    const blurbKey = "blurb_" + tier;
    const blurb = MORALITY_TEXT[blurbKey] || "";
    // Tier display with icon
    const tierSection = el("div", "morality-tier-section");
    const tierIcon = document.createElement("img");
    tierIcon.src = ALIGN_ICONS[tier] || ALIGN_ICONS.neutral;
    tierIcon.alt = "";
    tierIcon.width = 36;
    tierIcon.height = 36;
    tierIcon.className = "morality-tier-icon";
    tierIcon.setAttribute("aria-hidden", "true");
    const tierLine = el("p", "morality-tier-line", (MORALITY_TEXT.tier_line || "The town sees you as: {tier}").replace("{tier}", tierLabel));
    tierLine.setAttribute("aria-label", (MORALITY_TEXT.aria_tier || "Name in town: {tier}").replace("{tier}", tierLabel));
    tierSection.append(tierIcon, tierLine);
    if (blurb) tierSection.append(el("p", "morality-blurb", blurb));
    card.append(tierSection);
    // Morality score
    const rawScore = h.morality != null ? h.morality : null;
    const scoreSection = el("div", "morality-score-section");
    scoreSection.append(el("h4", "room-h", MORALITY_TEXT.score_label || "Your name"));
    if (rawScore != null && Number.isFinite(+rawScore)) {
      const scoreVal = +rawScore;
      const scoreLine = el("p", "morality-score-line", (MORALITY_TEXT.score_line || "{n}").replace("{n}", String(scoreVal)));
      scoreLine.setAttribute("aria-label", (MORALITY_TEXT.aria_score || "Score {n}").replace("{n}", String(scoreVal)));
      scoreSection.append(scoreLine);
      // Visual scale bar
      const scaleWrap = el("div", "morality-scale");
      const scaleBar = el("div", "morality-scale-bar");
      const pct = Math.max(0, Math.min(100, ((scoreVal + 100) / 200) * 100));
      const marker = el("div", "morality-scale-marker");
      marker.style.left = pct + "%";
      marker.setAttribute("aria-label", (MORALITY_TEXT.scale_you || "You"));
      scaleBar.append(marker);
      scaleWrap.append(el("span", "morality-scale-label morality-scale-low", MORALITY_TEXT.scale_low || "Dark"));
      scaleWrap.append(scaleBar);
      scaleWrap.append(el("span", "morality-scale-label morality-scale-high", MORALITY_TEXT.scale_high || "Honest"));
      scoreSection.append(scaleWrap);
    } else {
      scoreSection.append(el("p", "note", MORALITY_TEXT.score_none || "You have no name here yet."));
    }
    card.append(scoreSection);
    // How it moves
    const howSection = el("div", "morality-how-section");
    howSection.append(el("h4", "room-h", MORALITY_TEXT.how_title || "How it moves"));
    howSection.append(el("p", "note", MORALITY_TEXT.how_up || "Honest work, kind deeds and fair dealing raise it."));
    howSection.append(el("p", "note", MORALITY_TEXT.how_down || "Theft, sabotage and dark work lower it."));
    howSection.append(el("p", "note", MORALITY_TEXT.how_slow || "It moves a little at a time. One deed will not undo many."));
    card.append(howSection);
    // Shadow Hall section
    const hallSection = el("div", "morality-hall-section");
    hallSection.append(el("h4", "room-h", MORALITY_TEXT.hall_title || "The Shadow Hall"));
    const inHall = !!h.shadow_hall;
    if (inHall) {
      hallSection.append(el("p", "morality-hall-line morality-hall-member", MORALITY_TEXT.hall_member || "You are in the Shadow Hall."));
    } else {
      hallSection.append(el("p", "morality-hall-line", MORALITY_TEXT.hall_none || "You are not in the Shadow Hall."));
      const eligible = tier === "shadow" || tier === "shady";
      if (eligible) {
        hallSection.append(el("p", "note morality-hall-open", MORALITY_TEXT.hall_open || "The hall will take you, if you ask."));
      } else {
        hallSection.append(el("p", "note", MORALITY_TEXT.hall_closed || "The hall does not take you yet."));
      }
    }
    card.append(hallSection);
    // Jail section
    const jailSection = el("div", "morality-jail-section");
    jailSection.append(el("h4", "room-h", MORALITY_TEXT.jail_title || "The cells"));
    const jailed = !!h.jailed;
    if (jailed) {
      const jailTime = h.jail_remaining != null ? clean(String(h.jail_remaining), 30) : "";
      if (jailTime) {
        jailSection.append(el("p", "morality-jail-line morality-jail-held", (MORALITY_TEXT.jail_held || "You are held for {time}.").replace("{time}", jailTime)));
      } else {
        jailSection.append(el("p", "morality-jail-line morality-jail-held", MORALITY_TEXT.jail_held || "You are held."));
      }
    } else {
      jailSection.append(el("p", "morality-jail-line", MORALITY_TEXT.jail_free || "You are free."));
    }
    jailSection.append(el("p", "note", MORALITY_TEXT.jail_why || "The guard holds those caught at dark work. A worse deed means a longer stay."));
    card.append(jailSection);
    moralityRoot.append(card);
  }

  // H115: Dropped Bags panel (System 19). What fallen heroes left behind.
  // No new hub_actions kind (read-only until engine System 19 actions land).
  // DROPBAG_TEXT from hub_dropbag_text (C-342). All DOM through el() — no innerHTML.
  const dropbagRoot = $("dropbagBody"), dropbagStat = $("dropbagStatus");
  const DROPBAG_ICONS = { fresh: "web/icons/places/dropbag_fresh.png", open: "web/icons/places/dropbag_open.png", gone: "web/icons/places/dropbag_gone.png", fading: "web/icons/places/dropbag_fading.png", gold: "web/icons/places/dropbag_gold.png", oil: "web/icons/places/dropbag_oil.png", potions: "web/icons/places/dropbag_potions.png" };
  function dropbagIcon(key) { var src = DROPBAG_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "dropbag-icon"; img.width = 22; img.height = 22; return img; }
  function paintDropbag() {
    if (!dropbagRoot) return;
    dropbagRoot.replaceChildren();
    if (authOn === null && !session) { dropbagRoot.append(el("p", "note", "Checking whether sign-in is open\u2026")); return; }
    if (!session) {
      dropbagRoot.append(el("p", "", DROPBAG_TEXT.sign_in || "Sign in to see your bag"));
      if (authOn === false) { dropbagRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      dropbagRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    dropbagRoot.append(top);
    const h = myHeroRow();
    const card = el("div", "dropbag-card");
    card.append(el("h3", "room-h", DROPBAG_TEXT.title || "Dropped Bags"));
    card.append(el("p", "note", DROPBAG_TEXT.intro || "When a hero falls, what they carried stays where they fell. The owner may fetch it first."));
    if (!h) {
      card.append(el("p", "note", DROPBAG_TEXT.unpublished || "The bag ledger has not reported in yet."));
      dropbagRoot.append(card);
      return;
    }
    // Your bag section
    const yourSection = el("div", "dropbag-yours");
    yourSection.append(el("h4", "room-h", DROPBAG_TEXT.yours || "Your bag"));
    const myBag = h.dropbag && typeof h.dropbag === "object" ? h.dropbag : null;
    if (!myBag) {
      yourSection.append(el("p", "note", DROPBAG_TEXT.yours_none || "You have no bag waiting."));
    } else {
      const bagInfo = el("div", "dropbag-info");
      var dbSt = myBag.gone ? "gone" : myBag.window_open ? "open" : "fresh"; var dbIc = dropbagIcon(dbSt); if (dbIc) bagInfo.append(dbIc);
      // Where it lies
      const floorN = myBag.floor != null ? String(myBag.floor) : "";
      if (floorN) {
        bagInfo.append(el("p", "dropbag-where", (DROPBAG_TEXT.floor_line || "Floor {n}").replace("{n}", floorN)));
      } else {
        bagInfo.append(el("p", "dropbag-where", DROPBAG_TEXT.floor_unknown || "Place unknown"));
      }
      // Contents
      const contentsDiv = el("div", "dropbag-contents");
      contentsDiv.append(el("span", "dropbag-contents-label", DROPBAG_TEXT.contents || "Inside"));
      const goldVal = myBag.gold != null ? myBag.gold : 0;
      const itemsVal = myBag.items != null ? myBag.items : 0;
      if (+goldVal > 0 || +itemsVal > 0) {
        if (+goldVal > 0) contentsDiv.append(el("span", "dropbag-gold", " " + (DROPBAG_TEXT.gold_line || "{gold} gold").replace("{gold}", String(goldVal))));
        if (+itemsVal > 0) contentsDiv.append(el("span", "dropbag-items", " " + (DROPBAG_TEXT.items_line || "{n} items").replace("{n}", String(itemsVal))));
      } else {
        contentsDiv.append(el("span", "dropbag-empty", " " + (DROPBAG_TEXT.empty_line || "Nothing inside.")));
      }
      bagInfo.append(contentsDiv);
      // Owner window
      const windowDiv = el("div", "dropbag-window");
      windowDiv.append(el("span", "dropbag-window-label", DROPBAG_TEXT.window_title || "Owner's time"));
      if (myBag.window_left) {
        const wt = clean(String(myBag.window_left), 30);
        const wLine = el("p", "dropbag-window-line", (DROPBAG_TEXT.window_left || "Only the owner may take it for {time} more.").replace("{time}", wt));
        wLine.setAttribute("aria-label", (DROPBAG_TEXT.aria_window || "Owner's time left: {time}").replace("{time}", wt));
        windowDiv.append(wLine);
      } else if (myBag.window_open) {
        windowDiv.append(el("p", "dropbag-window-line dropbag-window-open", DROPBAG_TEXT.window_open || "The owner's time has passed. Anyone may take it."));
      } else if (myBag.gone) {
        windowDiv.append(el("p", "dropbag-window-line dropbag-window-gone", DROPBAG_TEXT.window_gone || "The bag is gone."));
      }
      bagInfo.append(windowDiv);
      yourSection.append(bagInfo);
      if (DROPBAG_TEXT.repair_note) yourSection.append(el("p", "note dropbag-repair", DROPBAG_TEXT.repair_note));
    }
    card.append(yourSection);
    // Bags on the floor from town snapshot
    const t = last;
    const floorBags = (t && Array.isArray(t.dropbags)) ? t.dropbags : [];
    const floorSection = el("div", "dropbag-floor");
    floorSection.append(el("h4", "room-h", DROPBAG_TEXT.list || "Bags on the floor"));
    if (floorBags.length === 0) {
      floorSection.append(el("p", "note", DROPBAG_TEXT.list_empty || "No bags are waiting."));
    } else {
      const ul = el("ul", "room-list dropbag-list");
      floorBags.slice(0, 20).forEach(function(bag) {
        if (!bag || typeof bag !== "object") return;
        const li = el("li", "room-row dropbag-row");
        var fbSt = bag.window_open ? "open" : "fresh"; var fbIc = dropbagIcon(fbSt); if (fbIc) li.append(fbIc);
        const owner = bag.name ? clean(String(bag.name), 40) : "?";
        li.append(el("b", "dropbag-owner", (DROPBAG_TEXT.owner_line || "Bag of {name}").replace("{name}", owner)));
        // Floor
        const fn = bag.floor != null ? String(bag.floor) : "";
        if (fn) li.append(el("span", "dropbag-floor-n", " " + (DROPBAG_TEXT.floor_line || "Floor {n}").replace("{n}", fn)));
        else li.append(el("span", "dropbag-floor-n", " " + (DROPBAG_TEXT.floor_unknown || "Place unknown")));
        // Contents summary
        const bg = bag.gold != null ? +bag.gold : 0;
        const bi = bag.items != null ? +bag.items : 0;
        if (bg > 0) li.append(el("span", "dropbag-gold", " " + (DROPBAG_TEXT.gold_line || "{gold} gold").replace("{gold}", String(bg))));
        if (bi > 0) li.append(el("span", "dropbag-items", " " + (DROPBAG_TEXT.items_line || "{n} items").replace("{n}", String(bi))));
        // Window status
        if (bag.window_left) {
          li.append(el("span", "dropbag-window-brief", " " + (DROPBAG_TEXT.window_left || "Only the owner may take it for {time} more.").replace("{time}", clean(String(bag.window_left), 30))));
        } else if (bag.window_open) {
          li.append(el("span", "dropbag-window-brief dropbag-open", " " + (DROPBAG_TEXT.window_open || "The owner's time has passed. Anyone may take it.")));
        }
        ul.append(li);
      });
      floorSection.append(ul);
    }
    card.append(floorSection);
    dropbagRoot.append(card);
  }

  // H116: Town Events panel. Current, coming and recent events.
  // No hub_actions kind (read-only until engine events system lands).
  // EVENTS_TEXT from hub_events_text. All DOM through el() — no innerHTML.
  const eventsRoot = $("eventsBody"), eventsStat = $("eventsStatus");
  function paintEvents() {
    if (!eventsRoot) return;
    eventsRoot.replaceChildren();
    if (authOn === null && !session) { eventsRoot.append(el("p", "note", "Checking whether sign-in is open\u2026")); return; }
    if (!session) {
      eventsRoot.append(el("p", "", EVENTS_TEXT.sign_in || "Sign in to take part"));
      if (authOn === false) { eventsRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      eventsRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    eventsRoot.append(top);
    const h = myHeroRow();
    const card = el("div", "events-card");
    card.append(el("h3", "room-h", EVENTS_TEXT.title || "Town Events"));
    card.append(el("p", "note", EVENTS_TEXT.subtitle || "What is happening in town, and what has passed."));
    if (!h) {
      card.append(el("p", "note", EVENTS_TEXT.unpublished || "The town crier has not reported in yet."));
      eventsRoot.append(card);
      return;
    }
    // Town events from snapshot
    const t = last;
    const evArr = (t && Array.isArray(t.town_events)) ? t.town_events : [];
    // Split into now (status open/active), soon (status pending/scheduled), past (status over/ended)
    const now = [], soon = [], past = [];
    evArr.forEach(function(ev) {
      if (!ev || typeof ev !== "object") return;
      const st = (ev.status && typeof ev.status === "string") ? ev.status.toLowerCase() : "";
      if (st === "over" || st === "ended" || st === "lost" || st === "turned") past.push(ev);
      else if (st === "pending" || st === "scheduled" || st === "coming") soon.push(ev);
      else now.push(ev);
    });
    // Now section
    var nowSec = el("div", "events-now");
    nowSec.append(el("h4", "room-h", EVENTS_TEXT.now_title || "Now"));
    if (now.length === 0) {
      nowSec.append(el("p", "note", EVENTS_TEXT.now_none || "Nothing is happening in town."));
    } else {
      var ul = el("ul", "room-list events-list");
      now.slice(0, 10).forEach(function(ev) { ul.append(renderEvent(ev)); });
      nowSec.append(ul);
    }
    card.append(nowSec);
    // Soon section
    var soonSec = el("div", "events-soon");
    soonSec.append(el("h4", "room-h", EVENTS_TEXT.soon_title || "Coming"));
    if (soon.length === 0) {
      soonSec.append(el("p", "note", EVENTS_TEXT.soon_none || "Nothing is called for yet."));
    } else {
      var sul = el("ul", "room-list events-list");
      soon.slice(0, 10).forEach(function(ev) { sul.append(renderEvent(ev)); });
      soonSec.append(sul);
    }
    card.append(soonSec);
    // Past section
    var pastSec = el("div", "events-past");
    pastSec.append(el("h4", "room-h", EVENTS_TEXT.past_title || "Recent"));
    if (past.length === 0) {
      pastSec.append(el("p", "note", EVENTS_TEXT.past_empty || "Nothing has happened yet."));
    } else {
      var pul = el("ul", "room-list events-list");
      past.slice(0, 15).forEach(function(ev) { pul.append(renderEvent(ev)); });
      pastSec.append(pul);
    }
    card.append(pastSec);
    // Count line
    var total = evArr.length;
    if (total > 0) {
      var countText = total === 1
        ? (EVENTS_TEXT.count_one || "{n} event on record").replace("{n}", String(total))
        : (EVENTS_TEXT.count_n || "{n} events on record").replace("{n}", String(total));
      card.append(el("p", "note events-count", countText));
    }
    eventsRoot.append(card);
    // H135: count badge on the Events tab
    { const nb = $("nEvents"); if (nb) nb.textContent = evArr.length ? evArr.length : ""; }
  }
  // H134: event kind icons from art Icons-27 — page-owned constants, never snapshot text.
  var EVENT_ICONS = { dragon: "web/icons/events/ev_dragon.png", festival: "web/icons/events/ev_festival.png", fire: "web/icons/events/ev_fire.png", market: "web/icons/events/ev_market.png", quiet: "web/icons/events/ev_quiet.png", raid: "web/icons/events/ev_raid.png" };
  function renderEvent(ev) {
    var name = ev.name ? clean(String(ev.name), 60) : "";
    var kind = ev.kind ? clean(String(ev.kind), 20) : "";
    var status = ev.status ? clean(String(ev.status), 20) : "";
    var effect = ev.effect ? clean(String(ev.effect), 120) : "";
    var damage = ev.damage ? clean(String(ev.damage), 120) : "";
    var repaired = ev.repaired ? clean(String(ev.repaired), 120) : "";
    var li = el("li", "room-row events-row");
    var label = (EVENTS_TEXT.aria_event || "{name}, {state}").replace("{name}", name || "event").replace("{state}", status || "unknown");
    li.setAttribute("aria-label", label);
    // Kind icon (H134) — page-owned path, never snapshot text as src
    var evKindLower = kind ? kind.toLowerCase() : "";
    var evIconSrc = EVENT_ICONS[evKindLower];
    if (evIconSrc) { var evIco = document.createElement("img"); evIco.src = evIconSrc; evIco.alt = ""; evIco.className = "events-icon"; evIco.width = 18; evIco.height = 18; li.append(evIco); }
    // Kind badge
    if (kind) {
      var kindKey = "kind_" + kind.toLowerCase();
      var kindLabel = EVENTS_TEXT[kindKey] || kind;
      li.append(el("span", "events-kind tag", kindLabel));
    }
    // Name
    if (name) {
      li.append(el("b", "events-name", (EVENTS_TEXT.name_line || "{name}").replace("{name}", name)));
    }
    // Status badge
    if (status) {
      var statusKey = "status_" + status.toLowerCase();
      var statusLabel = EVENTS_TEXT[statusKey] || status;
      li.append(el("span", "events-status tag", statusLabel));
    }
    // Day
    if (ev.day != null) {
      li.append(el("span", "events-day note", (EVENTS_TEXT.day_line || "Day {n}").replace("{n}", clean(String(ev.day), 10))));
    }
    // Started/ended timing
    if (ev.started_ago) {
      li.append(el("span", "events-time note", (EVENTS_TEXT.started || "Began {time} ago").replace("{time}", clean(String(ev.started_ago), 30))));
    }
    if (ev.ends_in) {
      li.append(el("span", "events-time note", (EVENTS_TEXT.ends_in || "Ends in {time}").replace("{time}", clean(String(ev.ends_in), 30))));
    }
    if (ev.ended_ago) {
      li.append(el("span", "events-time note", (EVENTS_TEXT.ended || "Ended {time} ago").replace("{time}", clean(String(ev.ended_ago), 30))));
    }
    // Effect
    if (effect) {
      li.append(el("span", "events-effect note", (EVENTS_TEXT.effect_line || "{effect}").replace("{effect}", effect)));
    } else if (ev.effect === undefined && status && status.toLowerCase() !== "over") {
      li.append(el("span", "events-effect note", EVENTS_TEXT.effect_none || "No effect on the town."));
    }
    // Damage / repaired
    if (damage) {
      li.append(el("span", "events-damage note", (EVENTS_TEXT.damage_line || "Damage: {list}").replace("{list}", damage)));
    }
    if (repaired) {
      li.append(el("span", "events-repaired note", (EVENTS_TEXT.repaired_line || "Repaired: {list}").replace("{list}", repaired)));
    }
    return li;
  }
    // H117: Dice Table panel (hub_dice_text, 33 keys). Tavern dice game — stakes, throws, records.
    // H147: dice table icons — src from page-owned DICE_ICONS, safe for img.src (security invariant #2)
    var DICE_ICONS = { lose: "web/icons/dice/dice_lose.png", stake: "web/icons/dice/dice_stake.png", tie: "web/icons/dice/dice_tie.png", win: "web/icons/dice/dice_win.png" };
    function diceIcon(key) { var src = DICE_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "dice-icon"; img.width = 20; img.height = 20; return img; }
    const diceTableRoot = $("diceTableBody"), diceTableStat = $("diceTableStatus");
    function paintDiceTable() {
      if (!diceTableRoot) return;
      diceTableRoot.textContent = "";
      if (!me) {
        diceTableStat.textContent = DICE_TEXT.sign_in || "Sign in to play";
        return;
      }
      diceTableStat.textContent = DICE_TEXT.intro || "";
      const last = latestSnap();
      if (!last) { diceTableStat.textContent = DICE_TEXT.unpublished || "Unpublished"; return; }

      const card = document.createElement("div");
      card.className = "dice-table-card hub-card";

      // Title row
      const hdr = document.createElement("div");
      hdr.className = "hub-card-header";
      hdr.appendChild(el("h3", DICE_TEXT.title || "The Dice Table"));
      hdr.appendChild(el("p", DICE_TEXT.subtitle || ""));
      card.appendChild(hdr);

      const dt = last.dice_table;
      if (!dt || typeof dt !== "object") {
        card.appendChild(el("p", DICE_TEXT.unpublished || "Unpublished"));
        diceTableRoot.appendChild(card);
        return;
      }

      // Stake limits
      const limitsDiv = document.createElement("div");
      limitsDiv.className = "dice-table-limits";
      var dsIco2 = diceIcon("stake"); if (dsIco2) limitsDiv.appendChild(dsIco2);
      limitsDiv.appendChild(el("span", (DICE_TEXT.stake_min || "Min") + ": " + clean(String(dt.stake_min ?? "?"), 20)));
      limitsDiv.appendChild(el("span", (DICE_TEXT.stake_max || "Max") + ": " + clean(String(dt.stake_max ?? "?"), 20)));
      card.appendChild(limitsDiv);

      // Table — who is playing
      const tableDiv = document.createElement("div");
      tableDiv.className = "dice-table-players";
      tableDiv.appendChild(el("h4", DICE_TEXT.table || "At the Table"));
      const players = Array.isArray(dt.players) ? dt.players.slice(0, 20) : [];
      if (players.length === 0) {
        tableDiv.appendChild(el("p", DICE_TEXT.table_empty || "No one is playing"));
      } else {
        const ul = document.createElement("ul");
        for (const p of players) {
          const li = document.createElement("li");
          li.appendChild(el("span", clean(String(p.name ?? "?"), 40)));
          if (p.stake != null) { li.appendChild(el("span", " " + (DICE_TEXT.stake_label || "stake") + ": " + clean(String(p.stake), 20))); }
          ul.appendChild(li);
        }
        tableDiv.appendChild(ul);
      }
      card.appendChild(tableDiv);

      // Last throws
      const throwsDiv = document.createElement("div");
      throwsDiv.className = "dice-table-throws";
      throwsDiv.appendChild(el("h4", DICE_TEXT.last_title || "Last Throws"));
      const throws = Array.isArray(dt.last_throws) ? dt.last_throws.slice(0, 15) : [];
      if (throws.length === 0) {
        throwsDiv.appendChild(el("p", DICE_TEXT.last_empty || "No throws yet"));
      } else {
        const ul = document.createElement("ul");
        for (const t of throws) {
          const li = document.createElement("li");
          li.appendChild(el("span", clean(String(t.name ?? "?"), 40)));
          var dKey = String(t.result ?? "").toLowerCase(); if (dKey === "win" || dKey === "lose" || dKey === "tie") { var dtIco = diceIcon(dKey); if (dtIco) li.appendChild(dtIco); }
          li.appendChild(el("span", " " + clean(String(t.result ?? "?"), 60)));
          ul.appendChild(li);
        }
        throwsDiv.appendChild(ul);
      }
      card.appendChild(throwsDiv);

      // Viewer own section
      const ownDiv = document.createElement("div");
      ownDiv.className = "dice-table-own";
      ownDiv.appendChild(el("h4", DICE_TEXT.yours || "Your Play"));
      const own = (typeof dt.viewer === "object" && dt.viewer) ? dt.viewer : null;
      if (!own) {
        ownDiv.appendChild(el("p", DICE_TEXT.yours_none || "You have not played"));
      } else {
        if (own.pending) { ownDiv.appendChild(el("p", DICE_TEXT.pending || "Waiting for dealer...")); }
        if (own.last_throw != null) { ownDiv.appendChild(el("p", (DICE_TEXT.throw || "Throw") + ": " + clean(String(own.last_throw), 40))); }
        if (own.stake_line != null) { ownDiv.appendChild(el("p", (DICE_TEXT.stake_line || "Stake") + ": " + clean(String(own.stake_line), 40))); }
        if (own.dealer_throw != null) { ownDiv.appendChild(el("p", (DICE_TEXT.dealer_throw || "Dealer") + ": " + clean(String(own.dealer_throw), 40))); }
        if (own.outcome === "win") { var dwIco = diceIcon("win"); if (dwIco) ownDiv.appendChild(dwIco); ownDiv.appendChild(el("p", DICE_TEXT.win_line || "You won!")); }
        else if (own.outcome === "lose") { var dlIco = diceIcon("lose"); if (dlIco) ownDiv.appendChild(dlIco); ownDiv.appendChild(el("p", DICE_TEXT.lose_line || "You lost")); }
        else if (own.outcome === "tie") { var dtiIco = diceIcon("tie"); if (dtiIco) ownDiv.appendChild(dtiIco); ownDiv.appendChild(el("p", DICE_TEXT.tie_line || "A tie")); }
        // Record
        const recDiv = document.createElement("div");
        recDiv.className = "dice-table-record";
        recDiv.appendChild(el("h5", DICE_TEXT.record_title || "Record"));
        if (own.record != null) { recDiv.appendChild(el("p", (DICE_TEXT.record_line || "W/L") + ": " + clean(String(own.record), 60))); }
        if (own.net != null) { recDiv.appendChild(el("p", (DICE_TEXT.net_line || "Net") + ": " + clean(String(own.net), 40))); }
        if (own.streak != null) { recDiv.appendChild(el("p", (DICE_TEXT.streak_line || "Streak") + ": " + clean(String(own.streak), 40))); }
        ownDiv.appendChild(recDiv);
      }
      card.appendChild(ownDiv);

      diceTableRoot.appendChild(card);
    }


  // H118: Guild panel (hub_guild_text, 49 keys). Guild management — your guild,
  // vault, members roll, all guilds list.
  // No hub_actions kind (read-only until engine guild system lands).
  // GUILD_TEXT from hub_guild_text. All DOM through el() — no innerHTML.
  // H146: guild icons — src from page-owned GUILD_ICONS, safe for img.src (security invariant #2)
  var GUILD_ICONS = { leader: "web/icons/guild/guild_leader.png", officer: "web/icons/guild/guild_officer.png", member: "web/icons/guild/guild_member.png", recruit: "web/icons/guild/guild_recruit.png", vault_empty: "web/icons/guild/guild_vault_empty.png", vault_full: "web/icons/guild/guild_vault_full.png" };
  function guildIcon(key) { var src = GUILD_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "guild-icon"; img.width = 22; img.height = 22; return img; }
  const guildRoot = $("guildBody"), guildStat = $("guildStatus");
  function paintGuild() {
    if (!guildRoot) return;
    guildRoot.replaceChildren();
    if (authOn === null && !session) { guildRoot.append(el("p", "note", "Checking whether sign-in is open…")); return; }
    if (!session) {
      guildRoot.append(el("p", "", GUILD_TEXT.sign_in || "Sign in to see your guild"));
      if (authOn === false) { guildRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      var b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      guildRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    var top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    guildRoot.append(top);
    var h = myHeroRow();
    var card = el("div", "guild-card hub-card");
    card.append(el("h3", "room-h", GUILD_TEXT.title || "Guilds"));
    card.append(el("p", "note", GUILD_TEXT.intro || "A guild is a standing company. Members share a hall, a vault and a name."));
    if (!h) {
      card.append(el("p", "note", GUILD_TEXT.unpublished || "The guild rolls have not reported in yet."));
      guildRoot.append(card);
      return;
    }
    // Town-level guilds from snapshot
    var t = last;
    var guildData = (t && t.guilds && typeof t.guilds === "object") ? t.guilds : null;
    var allGuilds = (guildData && Array.isArray(guildData.list)) ? guildData.list : [];

    // Viewer's own guild (from hero row)
    var myGuild = (h.guild && typeof h.guild === "object") ? h.guild : null;

    // --- YOUR GUILD section ---
    var yoursDiv = el("div", "guild-yours");
    yoursDiv.append(el("h4", "room-h", GUILD_TEXT.yours || "Your guild"));
    if (!myGuild) {
      yoursDiv.append(el("p", "note", GUILD_TEXT.yours_none || "You belong to no guild."));
    } else {
      var gName = myGuild.name ? clean(String(myGuild.name), 60) : "";
      var gRank = myGuild.rank ? String(myGuild.rank).toLowerCase() : "";
      var gMotto = myGuild.motto ? clean(String(myGuild.motto), 120) : "";
      var gRep = myGuild.standing;
      var gMembers = myGuild.members;

      // Name
      if (gName) {
        yoursDiv.append(el("p", "guild-name", (GUILD_TEXT.name_line || "{name}").replace("{name}", gName)));
      }
      // Rank
      if (gRank) {
        var gMyRkIco = guildIcon(gRank); if (gMyRkIco) yoursDiv.append(gMyRkIco);
        var rankKey = "rank_" + gRank;
        var rankLabel = GUILD_TEXT[rankKey] || gRank;
        yoursDiv.append(el("p", "guild-rank note", rankLabel));
      }
      // Motto
      if (gMotto) {
        yoursDiv.append(el("p", "guild-motto", (GUILD_TEXT.motto || "“{motto}”").replace("{motto}", gMotto)));
      }
      // Standing
      if (gRep != null) {
        var repDiv = el("div", "guild-rep");
        repDiv.append(el("h5", "room-h", GUILD_TEXT.rep_title || "Standing"));
        repDiv.append(el("p", "", (GUILD_TEXT.rep_line || "Standing: {n}").replace("{n}", clean(String(gRep), 20))));
        repDiv.append(el("p", "note", GUILD_TEXT.rep_note || "Standing grows when members do the guild’s work."));
        yoursDiv.append(repDiv);
      }
      // Member count
      if (gMembers != null) {
        yoursDiv.append(el("p", "guild-members note", (GUILD_TEXT.members || "Members: {n}").replace("{n}", clean(String(gMembers), 10))));
      }

      // --- VAULT sub-section ---
      var vault = (myGuild.vault && typeof myGuild.vault === "object") ? myGuild.vault : null;
      var vaultDiv = el("div", "guild-vault");
      vaultDiv.append(el("h5", "room-h", GUILD_TEXT.vault_title || "Shared vault"));
      if (!vault) {
        var veIco = guildIcon("vault_empty"); if (veIco) vaultDiv.append(veIco);
        vaultDiv.append(el("p", "note", GUILD_TEXT.vault_empty || "The vault is empty."));
      } else {
        var vfIco = guildIcon("vault_full"); if (vfIco) vaultDiv.append(vfIco);
        if (vault.gold != null) {
          vaultDiv.append(el("p", "", (GUILD_TEXT.vault_gold || "Gold: {gold}").replace("{gold}", clean(String(vault.gold), 20))));
        }
        if (vault.items != null) {
          vaultDiv.append(el("p", "", (GUILD_TEXT.vault_items || "Items: {n}").replace("{n}", clean(String(vault.items), 20))));
        }
        vaultDiv.append(el("p", "note", GUILD_TEXT.vault_note || "What is in the vault belongs to the guild. Leaders say who may take."));
      }
      yoursDiv.append(vaultDiv);

      // --- MEMBERS ROLL sub-section ---
      var roll = (myGuild.roll && Array.isArray(myGuild.roll)) ? myGuild.roll : [];
      var rollDiv = el("div", "guild-roll");
      rollDiv.append(el("h5", "room-h", GUILD_TEXT.members_title || "Roll"));
      if (roll.length === 0) {
        rollDiv.append(el("p", "note", GUILD_TEXT.members_empty || "The roll is empty."));
      } else {
        var ul = el("ul", "room-list guild-member-list");
        roll.slice(0, 30).forEach(function(m) {
          if (!m || typeof m !== "object") return;
          var mName = m.name ? clean(String(m.name), 40) : "?";
          var mRank = m.rank ? String(m.rank).toLowerCase() : "";
          var mRankKey = "rank_" + mRank;
          var mRankLabel = GUILD_TEXT[mRankKey] || mRank;
          var li = el("li", "room-row guild-member-row");
          li.setAttribute("aria-label", (GUILD_TEXT.aria_guild || "Guild {name}, {n} members").replace("{name}", mName).replace("{n}", String(roll.length)));
          var gRkIco = guildIcon(mRank); if (gRkIco) li.append(gRkIco);
          li.append(el("b", "guild-member-name", mName));
          if (mRankLabel) { li.append(el("span", "guild-member-rank tag", mRankLabel)); }
          ul.append(li);
        });
        rollDiv.append(ul);
      }
      yoursDiv.append(rollDiv);
    }
    card.append(yoursDiv);

    // --- ALL GUILDS LIST ---
    var listDiv = el("div", "guild-list-section");
    listDiv.append(el("h4", "room-h", GUILD_TEXT.list || "Guilds in Bellmire"));
    if (allGuilds.length === 0) {
      listDiv.append(el("p", "note", GUILD_TEXT.list_empty || "No guilds have been founded."));
    } else {
      var gul = el("ul", "room-list guild-all-list");
      allGuilds.slice(0, 30).forEach(function(g) {
        if (!g || typeof g !== "object") return;
        var gn = g.name ? clean(String(g.name), 60) : "?";
        var gm = g.members;
        var gmotto = g.motto ? clean(String(g.motto), 120) : "";
        var li = el("li", "room-row guild-all-row");
        li.setAttribute("aria-label", (GUILD_TEXT.aria_guild || "Guild {name}, {n} members").replace("{name}", gn).replace("{n}", gm != null ? clean(String(gm), 10) : "?"));
        li.append(el("b", "guild-all-name", (GUILD_TEXT.name_line || "{name}").replace("{name}", gn)));
        if (gm != null) { li.append(el("span", "guild-all-members note", (GUILD_TEXT.members || "Members: {n}").replace("{n}", clean(String(gm), 10)))); }
        if (gmotto) { li.append(el("span", "guild-all-motto note", (GUILD_TEXT.motto || "“{motto}”").replace("{motto}", gmotto))); }
        gul.append(li);
      });
      listDiv.append(gul);
    }
    card.append(listDiv);

    // Pending note
    card.append(el("p", "note guild-pending-note", GUILD_TEXT.pending || "Sent. The guild clerk will answer when the game next checks in."));

    guildRoot.append(card);
  }


  // H119: Prestige panel (hub_prestige_text, 38 keys). Beginning again —
  // your mark, rank, count, level requirement, bonuses, season.
  // No hub_actions kind (read-only until engine prestige_reset kind lands).
  // PRES_TEXT from hub_prestige_text. All DOM through el() — no innerHTML.
  const presRoot = $("presBody"), presStat = $("presStatus");
  const PRESTIGE_ICONS = { newcomer: "web/icons/places/prestige_newcomer.png", proven: "web/icons/places/prestige_proven.png", veteran: "web/icons/places/prestige_veteran.png", elite: "web/icons/places/prestige_elite.png", legend: "web/icons/places/prestige_legend.png" };
  function prestigeIcon(key) { var src = PRESTIGE_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "prestige-icon"; img.width = 24; img.height = 24; return img; }
  function paintPrestige() {
    if (!presRoot) return;
    presRoot.replaceChildren();
    if (authOn === null && !session) { presRoot.append(el("p", "note", "Checking whether sign-in is open\u2026")); return; }
    if (!session) {
      presRoot.append(el("p", "", PRES_TEXT.sign_in || "Sign in to see your standing"));
      if (authOn === false) { presRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      var b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      presRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    var top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    presRoot.append(top);
    var h = myHeroRow();
    var card = el("div", "pres-card hub-card");
    card.append(el("h3", "room-h", PRES_TEXT.title || "Prestige"));
    card.append(el("p", "note", PRES_TEXT.intro || "A hero who has gone as far as they can may start again."));
    if (!h) {
      card.append(el("p", "note", PRES_TEXT.unpublished || "The registrar has not reported in yet."));
      presRoot.append(card);
      return;
    }
    // Prestige data from hero row
    var pData = (h.prestige && typeof h.prestige === "object") ? h.prestige : null;
    var pCount = pData ? pData.count : null;
    var pRank = pData ? pData.rank : null;
    var pRankName = pData ? pData.rank_name : null;
    var pNextName = pData ? pData.next_name : null;
    var pTotalRanks = pData ? pData.total : null;
    var pLevel = pData ? pData.level_need : null;
    var pReady = pData ? pData.ready : false;
    var pBonuses = (pData && Array.isArray(pData.bonuses)) ? pData.bonuses : [];
    var pKeeps = (pData && Array.isArray(pData.keeps)) ? pData.keeps : [];
    var pLoses = (pData && Array.isArray(pData.loses)) ? pData.loses : [];

    // --- YOUR MARK section ---
    var rankDiv = el("div", "pres-rank");
    rankDiv.append(el("h4", "room-h", PRES_TEXT.rank_title || "Your mark"));
    if (pRank == null || pRank === 0) {
      rankDiv.append(el("p", "note", PRES_TEXT.rank_none || "No mark yet."));
    } else {
      var rankLabel = (PRES_TEXT.rank_line || "Mark {n}: {name}").replace("{n}", clean(String(pRank), 10)).replace("{name}", pRankName ? clean(String(pRankName), 40) : "");
      var rankP = el("p", "", rankLabel);
      if (pTotalRanks != null) { rankP.setAttribute("aria-label", (PRES_TEXT.aria_rank || "Mark {n} of {total}").replace("{n}", clean(String(pRank), 10)).replace("{total}", clean(String(pTotalRanks), 10))); }
      rankDiv.append(rankP);
      var presKey = pRankName ? String(pRankName).toLowerCase().trim() : "newcomer"; var presIc = prestigeIcon(presKey); if (presIc) rankDiv.append(presIc);
    }
    if (pNextName) {
      rankDiv.append(el("p", "note", (PRES_TEXT.rank_next || "Next mark: {name}").replace("{name}", clean(String(pNextName), 40))));
    }
    card.append(rankDiv);

    // --- PRESTIGE COUNT ---
    var countDiv = el("div", "pres-count");
    if (pCount == null || pCount === 0) {
      countDiv.append(el("p", "note", PRES_TEXT.count_none || "Never begun again."));
    } else if (pCount === 1) {
      countDiv.append(el("p", "", PRES_TEXT.count_one || "Begun again once."));
    } else {
      countDiv.append(el("p", "", (PRES_TEXT.count_n || "Begun again {n} times.").replace("{n}", clean(String(pCount), 10))));
    }
    card.append(countDiv);

    // --- LEVEL REQUIREMENT ---
    var levelDiv = el("div", "pres-level");
    if (pReady) {
      levelDiv.append(el("p", "pres-ready", PRES_TEXT.ready || "You may begin again."));
    } else {
      levelDiv.append(el("p", "note", (PRES_TEXT.not_ready || "You are not ready. Reach level {level} first.").replace("{level}", pLevel != null ? clean(String(pLevel), 10) : "?")));
    }
    if (pLevel != null) {
      levelDiv.append(el("p", "note", (PRES_TEXT.level_need || "Needed: level {level}").replace("{level}", clean(String(pLevel), 10))));
    }
    if (h.level != null) {
      levelDiv.append(el("p", "note", (PRES_TEXT.level_now || "Your level: {level}").replace("{level}", clean(String(h.level), 10))));
    }
    card.append(levelDiv);

    // --- KEEPS / LOSES ---
    if (pKeeps.length > 0 || pLoses.length > 0) {
      var klDiv = el("div", "pres-keeps");
      if (pKeeps.length > 0) {
        var keepList = pKeeps.map(function(k) { return clean(String(k), 40); }).join(", ");
        klDiv.append(el("p", "", (PRES_TEXT.keeps || "You keep: {list}").replace("{list}", keepList)));
      } else {
        klDiv.append(el("p", "", (PRES_TEXT.keeps || "You keep: {list}").replace("{list}", PRES_TEXT.keeps_name || "your name and your marks")));
      }
      if (pLoses.length > 0) {
        var loseList = pLoses.map(function(k) { return clean(String(k), 40); }).join(", ");
        klDiv.append(el("p", "", (PRES_TEXT.loses || "You lose: {list}").replace("{list}", loseList)));
      } else {
        klDiv.append(el("p", "", (PRES_TEXT.loses || "You lose: {list}").replace("{list}", PRES_TEXT.loses_level || "your level")));
      }
      card.append(klDiv);
    }

    // --- BONUSES ---
    var bonusDiv = el("div", "pres-bonus");
    bonusDiv.append(el("h4", "room-h", PRES_TEXT.bonus_title || "What the mark gives"));
    if (pBonuses.length === 0) {
      bonusDiv.append(el("p", "note", PRES_TEXT.bonus_none || "Nothing yet."));
    } else {
      var bul = el("ul", "room-list pres-bonus-list");
      pBonuses.slice(0, 20).forEach(function(bLine) {
        var li = el("li", "room-row", (PRES_TEXT.bonus_line || "{bonus}").replace("{bonus}", clean(String(bLine), 80)));
        bul.append(li);
      });
      bonusDiv.append(bul);
    }
    card.append(bonusDiv);

    // --- SEASON ---
    var t = last;
    var sSeason = (t && t.season && typeof t.season === "object") ? t.season : null;
    var sDiv = el("div", "pres-season");
    sDiv.append(el("h4", "room-h", PRES_TEXT.season_title || "This season"));
    if (sSeason) {
      if (sSeason.number != null) {
        sDiv.append(el("p", "", (PRES_TEXT.season_line || "Season {n}").replace("{n}", clean(String(sSeason.number), 10))));
      }
      if (sSeason.ended) {
        sDiv.append(el("p", "note", PRES_TEXT.season_ended || "This season is over."));
      } else if (sSeason.ends) {
        sDiv.append(el("p", "note", (PRES_TEXT.season_ends || "The season ends in {time}.").replace("{time}", clean(String(sSeason.ends), 40))));
      }
    } else {
      sDiv.append(el("p", "note", PRES_TEXT.season_ended || "This season is over."));
    }
    card.append(sDiv);

    // --- NOTE ---
    card.append(el("p", "note", PRES_TEXT.note || "Beginning again cannot be undone."));

    // Pending note
    card.append(el("p", "note pres-pending", PRES_TEXT.pending || "Sent. The registrar will note it when the game next checks in."));

    presRoot.append(card);
  }

  // H120: Shadow Hall panel (System 44 morality engine). Dedicated view of the
  // hall, dark work board, jail status, and morality standing. Read-only until
  // shadow_join/shadow_leave/shadow_take hub_actions kinds land in the engine.
  // SHADOW_TEXT from hub_shadow_text (40 keys). All DOM through el() — no innerHTML.
  const shadowRoot = $("shadowBody"), shadowStat = $("shadowStatus");
  const SHADOW_ICONS = { cells: "web/icons/shadow/shadow_cells.png", duel: "web/icons/shadow/shadow_duel.png", hall_1: "web/icons/shadow/shadow_hall_1.png", hall_2: "web/icons/shadow/shadow_hall_2.png", hall_3: "web/icons/shadow/shadow_hall_3.png", job: "web/icons/shadow/shadow_job.png", job_extortion: "web/icons/shadow/shadow_job_extortion.png", job_forgery: "web/icons/shadow/shadow_job_forgery.png", job_sabotage: "web/icons/shadow/shadow_job_sabotage.png", job_smuggling: "web/icons/shadow/shadow_job_smuggling.png", record: "web/icons/shadow/shadow_record.png", steal: "web/icons/shadow/shadow_steal.png" };
  function shadowIcon(key) { var src = SHADOW_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "shadow-icon"; img.width = 22; img.height = 22; return img; }
  function paintShadow() {
    if (!shadowRoot) return;
    shadowRoot.replaceChildren();
    if (authOn === null && !session) { shadowRoot.append(el("p", "note", "Checking whether sign-in is open\u2026")); return; }
    if (!session) {
      shadowRoot.append(el("p", "", SHADOW_TEXT.sign_in || "Sign in to see the hall"));
      if (authOn === false) { shadowRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      var b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      shadowRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    var top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    shadowRoot.append(top);
    var h = myHeroRow();
    var card = el("div", "shadow-card hub-card");
    card.append(el("h3", "room-h", SHADOW_TEXT.title || "The Shadow Hall"));
    card.append(el("p", "note", SHADOW_TEXT.intro || "A second hall for those who take the dark work. The town does not speak of it, and those inside keep their own counsel."));
    if (!h) {
      card.append(el("p", "note", SHADOW_TEXT.unpublished || "The hall has not reported in yet."));
      shadowRoot.append(card);
      return;
    }

    // --- MEMBERSHIP section ---
    var memDiv = el("div", "shadow-member");
    var inHall = !!h.shadow_hall;
    if (inHall) {
      memDiv.append(el("p", "shadow-member-line shadow-in", SHADOW_TEXT.member || "You are in the Shadow Hall."));
    } else {
      memDiv.append(el("p", "shadow-member-line", SHADOW_TEXT.member_none || "You are not in the Shadow Hall."));
    }
    card.append(memDiv);

    // --- WHERE YOU STAND section ---
    var standDiv = el("div", "shadow-standing");
    standDiv.append(el("h4", "room-h", SHADOW_TEXT.standing_title || "Where you stand"));
    var rawAlign = h.alignment != null ? String(h.alignment).toLowerCase() : "";
    if (rawAlign === "shadow" || rawAlign === "shady") {
      standDiv.append(el("p", "shadow-stand-line shadow-dark", SHADOW_TEXT.standing_dark || "The town knows you by your deeds."));
    } else if (rawAlign === "neutral") {
      standDiv.append(el("p", "shadow-stand-line shadow-grey", SHADOW_TEXT.standing_grey || "The town is unsure of you."));
    } else {
      standDiv.append(el("p", "shadow-stand-line shadow-light", SHADOW_TEXT.standing_light || "The town knows you as honest."));
    }
    var rawScore = h.morality != null ? h.morality : null;
    if (rawScore != null && Number.isFinite(+rawScore)) {
      standDiv.append(el("p", "note", (SHADOW_TEXT.morality_line || "Name in the town: {n}").replace("{n}", clean(String(+rawScore), 10))));
    }
    standDiv.append(el("p", "note", SHADOW_TEXT.morality_note || "Honest work raises it. Dark work lowers it. The town keeps count."));
    card.append(standDiv);

    // --- HALL LEVEL section ---
    var hallDiv = el("div", "shadow-hall-info");
    var hallLvl = h.shadow_hall_level != null ? h.shadow_hall_level : null;
    if (hallLvl != null && Number.isFinite(+hallLvl)) {
      hallDiv.append(el("p", "", (SHADOW_TEXT.hall_level || "The hall is level {level}.").replace("{level}", clean(String(+hallLvl), 10))));
      var hallKey = +hallLvl >= 3 ? "hall_3" : +hallLvl >= 2 ? "hall_2" : "hall_1"; var hallIc = shadowIcon(hallKey); if (hallIc) hallDiv.append(hallIc);
    }
    hallDiv.append(el("p", "note", SHADOW_TEXT.hall_grow || "The hall grows as its members do."));
    hallDiv.append(el("p", "note", SHADOW_TEXT.hall_note || "What the hall takes, the town may take back."));
    card.append(hallDiv);

    // --- DARK BOARD section ---
    var boardDiv = el("div", "shadow-board");
    boardDiv.append(el("h4", "room-h", SHADOW_TEXT.board_title || "The dark board"));
    var darkBoard = (h.shadow_board && Array.isArray(h.shadow_board)) ? h.shadow_board : [];
    if (darkBoard.length === 0) {
      boardDiv.append(el("p", "note", SHADOW_TEXT.board_empty || "No dark work is posted."));
    } else {
      var boardList = el("ul", "room-list shadow-board-list");
      darkBoard.slice(0, 10).forEach(function(job) {
        if (!job || typeof job !== "object") return;
        var li = el("li", "room-row shadow-job");
        var jnLow = (job.name ? String(job.name) : "").toLowerCase().replace(/[^a-z]/g, ""); var jIc = shadowIcon("job_" + jnLow) || shadowIcon("job"); if (jIc) li.append(jIc);
        var jobName = job.name ? clean(String(job.name), 60) : "";
        var jobLine = el("p", "shadow-job-name", (SHADOW_TEXT.job_line || "{job}").replace("{job}", jobName));
        jobLine.setAttribute("aria-label", (SHADOW_TEXT.aria_job || "Dark work: {job}").replace("{job}", jobName));
        li.append(jobLine);
        if (job.pay != null) {
          li.append(el("p", "note shadow-job-detail", (SHADOW_TEXT.job_pay || "Pay: {pay}").replace("{pay}", clean(String(job.pay), 20))));
        }
        if (job.risk != null) {
          li.append(el("p", "note shadow-job-detail", (SHADOW_TEXT.job_risk || "Risk: {risk}").replace("{risk}", clean(String(job.risk), 20))));
        }
        boardList.append(li);
      });
      boardDiv.append(boardList);
    }
    card.append(boardDiv);

    // --- JAIL section ---
    var jailDiv = el("div", "shadow-jail");
    jailDiv.append(el("h4", "room-h", SHADOW_TEXT.jail_title || "The cells"));
    var cellIc = shadowIcon("cells"); if (cellIc) jailDiv.append(cellIc);
    var jailed = !!h.jailed;
    if (jailed) {
      var jailTime = h.jail_remaining != null ? clean(String(h.jail_remaining), 30) : "";
      if (jailTime) {
        jailDiv.append(el("p", "shadow-jail-line shadow-jail-held", (SHADOW_TEXT.jail_in || "You are held for {time}.").replace("{time}", jailTime)));
      } else {
        jailDiv.append(el("p", "shadow-jail-line shadow-jail-held", SHADOW_TEXT.jail_in || "You are held."));
      }
    } else {
      jailDiv.append(el("p", "shadow-jail-line", SHADOW_TEXT.jail_out || "You are free."));
    }
    card.append(jailDiv);

    shadowRoot.append(card);
  }

  // H129: Hall Business panel (hub_shadow_extras_text, 40 keys). Duels, light
  // fingers, paid work (smuggling/sabotage/extortion/forgery). Read-only viewer
  // of snapshot shadow-extras data. SHADOW_EXTRAS_TEXT from hub_shadow_extras_text.
  // All DOM through el() — no innerHTML.
  const shxRoot = $("shadowextrasBody"), shxStat = $("shadowextrasStatus");
  function paintShadowExtras() {
    if (!shxRoot) return;
    shxRoot.replaceChildren();
    if (authOn === null && !session) { shxRoot.append(el("p", "note", "Checking whether sign-in is open\u2026")); return; }
    if (!session) {
      shxRoot.append(el("p", "", SHADOW_EXTRAS_TEXT.sign_in || "Sign in to see the hall\u2019s business"));
      if (authOn === false) { shxRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      var b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      shxRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    var top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    shxRoot.append(top);
    var h = myHeroRow();
    var card = el("div", "shx-card hub-card");
    card.append(el("h3", "room-h", SHADOW_EXTRAS_TEXT.title || "Hall Business"));
    card.append(el("p", "note", SHADOW_EXTRAS_TEXT.intro || "Members of the Shadow Hall settle things their own way. The town looks the other way until it cannot."));
    if (!h) {
      card.append(el("p", "note", SHADOW_EXTRAS_TEXT.unpublished || "The hall has not reported in yet."));
      shxRoot.append(card);
      return;
    }

    // Members-only gate: non-members see the note and nothing else
    var inHall = !!h.shadow_hall;
    if (!inHall) {
      card.append(el("p", "shx-not-member", SHADOW_EXTRAS_TEXT.members_only || "Only members of the Shadow Hall may do this."));
      shxRoot.append(card);
      return;
    }

    // Cells warning: held members see a banner before the sections
    var held = !!h.jailed;
    if (held) {
      card.append(el("p", "shx-cells-warn", SHADOW_EXTRAS_TEXT.err_cells || "You cannot do that while you are held."));
    }

    // --- DUELS section ---
    var duelSec = el("div", "shx-section");
    var duelHead = el("div", "shx-section-head");
    var duelIco = document.createElement("img");
    duelIco.src = "web/icons/shadow/shadow_duel.png"; duelIco.alt = ""; duelIco.className = "shx-icon"; duelIco.width = 24; duelIco.height = 24;
    duelHead.appendChild(duelIco);
    duelHead.appendChild(el("span", "shx-section-title", SHADOW_EXTRAS_TEXT.duel_title || "Duels"));
    duelSec.appendChild(duelHead);
    duelSec.appendChild(el("p", "shx-help", SHADOW_EXTRAS_TEXT.duel_help || "Name a member and put gold on the table. The better blade takes it."));
    var duelWins = h.shadow_duel_wins != null ? h.shadow_duel_wins : null;
    if (duelWins != null && Number.isFinite(+duelWins)) {
      var dRow = el("div", "shx-row");
      var dRIco = document.createElement("img");
      dRIco.src = "web/icons/shadow/shadow_record.png"; dRIco.alt = ""; dRIco.className = "shx-icon-sm"; dRIco.width = 18; dRIco.height = 18;
      dRow.appendChild(dRIco);
      dRow.appendChild(el("span", "", (SHADOW_EXTRAS_TEXT.duel_record || "Duels won: {n}").replace("{n}", clean(String(+duelWins), 10))));
      duelSec.appendChild(dRow);
    } else {
      duelSec.appendChild(el("p", "note", SHADOW_EXTRAS_TEXT.duel_empty || "No duels have been fought."));
    }
    card.appendChild(duelSec);

    // --- LIGHT FINGERS section ---
    var stealSec = el("div", "shx-section");
    var stealHead = el("div", "shx-section-head");
    var stealIco = document.createElement("img");
    stealIco.src = "web/icons/shadow/shadow_steal.png"; stealIco.alt = ""; stealIco.className = "shx-icon"; stealIco.width = 24; stealIco.height = 24;
    stealHead.appendChild(stealIco);
    stealHead.appendChild(el("span", "shx-section-title", SHADOW_EXTRAS_TEXT.steal_title || "Light fingers"));
    stealSec.appendChild(stealHead);
    stealSec.appendChild(el("p", "shx-help", SHADOW_EXTRAS_TEXT.steal_help || "Lift a purse. A bad hand ends in the cells."));
    card.appendChild(stealSec);

    // --- PAID WORK section ---
    var jobsSec = el("div", "shx-section");
    var jobsHead = el("div", "shx-section-head");
    var jobsIco = document.createElement("img");
    jobsIco.src = "web/icons/shadow/shadow_job.png"; jobsIco.alt = ""; jobsIco.className = "shx-icon"; jobsIco.width = 24; jobsIco.height = 24;
    jobsHead.appendChild(jobsIco);
    jobsHead.appendChild(el("span", "shx-section-title", SHADOW_EXTRAS_TEXT.jobs_title || "Paid work"));
    jobsSec.appendChild(jobsHead);
    jobsSec.appendChild(el("p", "shx-help", SHADOW_EXTRAS_TEXT.jobs_help || "The hall pays for four kinds of work."));
    var jobTypes = [
      { key: "smuggling", icon: "shadow_job_smuggling.png" },
      { key: "sabotage",  icon: "shadow_job_sabotage.png" },
      { key: "extortion", icon: "shadow_job_extortion.png" },
      { key: "forgery",   icon: "shadow_job_forgery.png" }
    ];
    var jobGrid = el("div", "shx-job-grid");
    jobTypes.forEach(function(jt) {
      var jRow = el("div", "shx-job-row");
      var jIco = document.createElement("img");
      jIco.src = "web/icons/shadow/" + jt.icon; jIco.alt = ""; jIco.className = "shx-icon-sm"; jIco.width = 18; jIco.height = 18;
      jRow.appendChild(jIco);
      var textKey = "job_" + jt.key;
      jRow.appendChild(el("span", "shx-job-name", SHADOW_EXTRAS_TEXT[textKey] || jt.key));
      jRow.setAttribute("aria-label", (SHADOW_EXTRAS_TEXT.aria_job || "Hall work: {job}").replace("{job}", SHADOW_EXTRAS_TEXT[textKey] || jt.key));
      jobGrid.appendChild(jRow);
    });
    jobsSec.appendChild(jobGrid);
    card.appendChild(jobsSec);

    // --- CELLS note ---
    var cellsDiv = el("div", "shx-cells-note");
    var cellsIco = document.createElement("img");
    cellsIco.src = "web/icons/shadow/shadow_cells.png"; cellsIco.alt = ""; cellsIco.className = "shx-icon-sm"; cellsIco.width = 18; cellsIco.height = 18;
    cellsDiv.appendChild(cellsIco);
    cellsDiv.appendChild(el("span", "note", SHADOW_EXTRAS_TEXT.cells_note || "A member in the cells cannot do any of this."));
    card.appendChild(cellsDiv);

    shxRoot.append(card);
  }


  // H121: Encyclopedia panel (hub_encyclopedia_text, 36 keys). The Ledger of Things —
  // drops, materials, recipes discovery. Read-only viewer of snapshot encyclopedia data.
  // ENCY_TEXT from hub_encyclopedia_text. All DOM through el() — no innerHTML.
  // H147: encyclopedia/lore icons — src from page-owned LORE_ICONS, safe for img.src (security invariant #2)
  var LORE_ICONS = { book: "web/icons/lore/lore_book.png", chapters: "web/icons/lore/lore_chapters.png", crier: "web/icons/lore/lore_crier.png", empty: "web/icons/lore/lore_empty.png", plaque: "web/icons/lore/lore_plaque.png", stone: "web/icons/lore/lore_stone.png", turn: "web/icons/lore/lore_turn.png", unpublished: "web/icons/lore/lore_unpublished.png" };
  function loreIcon(key) { var src = LORE_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "lore-icon"; img.width = 20; img.height = 20; return img; }
  const encyRoot = $("encyBody"), encyStat = $("encyStatus");
  function paintEncyclopedia() {
    if (!encyRoot) return;
    encyRoot.replaceChildren();
    if (authOn === null && !session) { encyRoot.append(el("p", "note", "Checking whether sign-in is open…")); return; }
    if (!session) {
      encyRoot.append(el("p", "", ENCY_TEXT.signin_note || "Sign in to see which entries you have found."));
      if (authOn === false) { encyRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      var b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      encyRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    var top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    encyRoot.append(top);
    var h = myHeroRow();
    var card = el("div", "ency-card hub-card");
    var lbIco = loreIcon("book"); if (lbIco) card.append(lbIco);
    card.append(el("h3", "room-h", ENCY_TEXT.title || "The Ledger of Things"));
    card.append(el("p", "note", ENCY_TEXT.intro || "The town keeps a record of every drop and every recipe. You see what your hands have already met."));
    if (!h) {
      card.append(el("p", "note", ENCY_TEXT.unpublished || "The ledger has not reported in yet."));
      encyRoot.append(card);
      return;
    }

    // --- Sub-tab bar: Drops / Materials / Recipes ---
    var activeTab = "drops";
    var tabBar = el("div", "ency-tabs");
    var tabs = [
      { key: "drops",     label: ENCY_TEXT.tab_drops     || "Drops" },
      { key: "materials", label: ENCY_TEXT.tab_materials  || "Materials" },
      { key: "recipes",   label: ENCY_TEXT.tab_recipes    || "Recipes" }
    ];
    var tabBtns = {};
    tabs.forEach(function(t) {
      var btn = el("button", "chip" + (t.key === activeTab ? " on" : ""), t.label);
      btn.type = "button";
      btn.setAttribute("aria-pressed", t.key === activeTab ? "true" : "false");
      btn.addEventListener("click", function() {
        activeTab = t.key;
        renderContent();
      });
      tabBtns[t.key] = btn;
      tabBar.append(btn);
    });
    card.append(tabBar);

    // --- Search bar ---
    var searchVal = "";
    var searchRow = el("div", "ency-search-row");
    var searchBox = el("input", "suggest-input ency-search");
    searchBox.type = "text";
    searchBox.placeholder = ENCY_TEXT.search || "Search the ledger";
    searchBox.setAttribute("aria-label", ENCY_TEXT.search || "Search the ledger");
    searchBox.addEventListener("input", function() {
      searchVal = searchBox.value.toLowerCase().trim();
      renderContent();
    });
    searchRow.append(searchBox);
    card.append(searchRow);

    // --- Filter bar: All / Known / Unknown ---
    var activeFilter = "all";
    var filterBar = el("div", "ency-filters");
    var filters = [
      { key: "all",     label: ENCY_TEXT.filter_all     || "All" },
      { key: "known",   label: ENCY_TEXT.filter_known   || "Known" },
      { key: "unknown", label: ENCY_TEXT.filter_unknown  || "Not yet found" }
    ];
    var filterBtns = {};
    filters.forEach(function(f) {
      var btn = el("button", "chip" + (f.key === activeFilter ? " on" : ""), f.label);
      btn.type = "button";
      btn.setAttribute("aria-pressed", f.key === activeFilter ? "true" : "false");
      btn.addEventListener("click", function() {
        activeFilter = f.key;
        renderContent();
      });
      filterBtns[f.key] = btn;
      filterBar.append(btn);
    });
    card.append(filterBar);

    // --- Content area ---
    var contentDiv = el("div", "ency-content");
    card.append(contentDiv);

    // --- Detail overlay ---
    var detailDiv = el("div", "ency-detail");
    detailDiv.style.display = "none";
    card.append(detailDiv);

    // Footer note
    card.append(el("p", "note", ENCY_TEXT.note || "The ledger lists names and uses. Rates and prices are not shown."));

    function renderContent() {
      // Update tab button states
      Object.keys(tabBtns).forEach(function(k) {
        tabBtns[k].className = "chip" + (k === activeTab ? " on" : "");
        tabBtns[k].setAttribute("aria-pressed", k === activeTab ? "true" : "false");
      });
      Object.keys(filterBtns).forEach(function(k) {
        filterBtns[k].className = "chip" + (k === activeFilter ? " on" : "");
        filterBtns[k].setAttribute("aria-pressed", k === activeFilter ? "true" : "false");
      });
      detailDiv.style.display = "none";
      detailDiv.replaceChildren();
      contentDiv.replaceChildren();

      var items = [];
      if (activeTab === "drops") {
        items = (h.encyclopedia_drops && Array.isArray(h.encyclopedia_drops)) ? h.encyclopedia_drops : [];
      } else if (activeTab === "materials") {
        items = (h.encyclopedia_materials && Array.isArray(h.encyclopedia_materials)) ? h.encyclopedia_materials : [];
      } else {
        items = (h.encyclopedia_recipes && Array.isArray(h.encyclopedia_recipes)) ? h.encyclopedia_recipes : [];
      }

      // Count total and known
      var totalCount = items.length;
      var knownItems = items.filter(function(it) { return it && typeof it === "object" && it.known; });
      var knownCount = knownItems.length;

      // Apply filter
      var filtered = items.filter(function(it) {
        if (!it || typeof it !== "object") return false;
        if (activeFilter === "known" && !it.known) return false;
        if (activeFilter === "unknown" && it.known) return false;
        return true;
      });

      // Apply search
      if (searchVal) {
        filtered = filtered.filter(function(it) {
          var name = it.known ? (it.name || "").toLowerCase() : "";
          return name.indexOf(searchVal) !== -1;
        });
      }

      // Count line
      if (totalCount === 0) {
        var emptyKey = "empty_" + activeTab;
        var leIco = loreIcon("empty"); if (leIco) contentDiv.append(leIco);
        contentDiv.append(el("p", "note", ENCY_TEXT[emptyKey] || "No entries are recorded."));
        return;
      }
      if (knownCount > 0 || totalCount > 0) {
        var countLine = (ENCY_TEXT.count || "Found: {n} of {total}")
          .replace("{n}", String(knownCount))
          .replace("{total}", String(totalCount));
        contentDiv.append(el("p", "ency-count", countLine));
      }
      if (knownCount === 0) {
        contentDiv.append(el("p", "note", ENCY_TEXT.count_none || "Nothing found yet."));
      }

      if (filtered.length === 0 && searchVal) {
        contentDiv.append(el("p", "note", ENCY_TEXT.search_empty || "Nothing matches."));
        return;
      }

      // Entry list
      var list = el("ul", "room-list ency-list");
      filtered.slice(0, 50).forEach(function(it) {
        if (!it || typeof it !== "object") return;
        var li = el("li", "room-row ency-entry" + (it.known ? " ency-known" : " ency-unknown"));
        var entryName = it.known ? clean(String(it.name || ""), 60) : (ENCY_TEXT.unknown_name || "???");
        var state = it.known ? (ENCY_TEXT.known || "Known") : (ENCY_TEXT.unknown || "Not yet found");
        li.setAttribute("aria-label", (ENCY_TEXT.aria_entry || "{name}, {state}").replace("{name}", entryName).replace("{state}", state));
        if (it.known) { var ltIco = loreIcon("turn"); if (ltIco) li.append(ltIco); }
        var nameP = el("p", "ency-entry-name", entryName);
        li.append(nameP);
        li.append(el("span", "ency-entry-state", state));
        if (it.known) {
          li.style.cursor = "pointer";
          li.addEventListener("click", function() { showDetail(it); });
        }
        list.append(li);
      });
      contentDiv.append(list);
    }

    function showDetail(it) {
      detailDiv.replaceChildren();
      detailDiv.style.display = "block";
      var backBtn = el("button", "chip", ENCY_TEXT.detail_back || "Back");
      backBtn.type = "button";
      backBtn.addEventListener("click", function() {
        detailDiv.style.display = "none";
        detailDiv.replaceChildren();
      });
      detailDiv.append(backBtn);
      detailDiv.append(el("h4", "room-h", clean(String(it.name || ""), 60)));

      if (activeTab === "drops") {
        if (it.source)  detailDiv.append(el("p", "", (ENCY_TEXT.drop_from   || "Dropped by {name}").replace("{name}",  clean(String(it.source), 60))));
        if (it.place)   detailDiv.append(el("p", "", (ENCY_TEXT.drop_where  || "Found in {place}").replace("{place}",  clean(String(it.place), 60))));
        if (it.rarity)  detailDiv.append(el("p", "", (ENCY_TEXT.drop_rarity || "Rarity: {rarity}").replace("{rarity}", clean(String(it.rarity), 30))));
      } else if (activeTab === "materials") {
        if (it.recipe_count != null) {
          var n = +it.recipe_count;
          detailDiv.append(el("p", "", n > 0
            ? (ENCY_TEXT.mat_use || "Used in {n} recipes").replace("{n}", clean(String(n), 10))
            : (ENCY_TEXT.mat_use_none || "Not used in any recipe.")));
        }
        if (it.source) detailDiv.append(el("p", "", (ENCY_TEXT.mat_from || "Comes from {source}").replace("{source}", clean(String(it.source), 60))));
      } else {
        if (it.makes)  detailDiv.append(el("p", "", (ENCY_TEXT.recipe_makes || "Makes {item}").replace("{item}",  clean(String(it.makes), 60))));
        if (it.needs)  detailDiv.append(el("p", "", (ENCY_TEXT.recipe_needs || "Needs {list}").replace("{list}",  clean(String(it.needs), 120))));
        if (it.tier != null) detailDiv.append(el("p", "", (ENCY_TEXT.recipe_tier || "Tier {tier}").replace("{tier}",  clean(String(it.tier), 10))));
        if (it.place)  detailDiv.append(el("p", "", (ENCY_TEXT.recipe_at   || "Made at {place}").replace("{place}", clean(String(it.place), 60))));
        if (it.have_all) {
          detailDiv.append(el("p", "ency-have", ENCY_TEXT.recipe_have || "You hold what it needs."));
        } else if (it.lack) {
          detailDiv.append(el("p", "ency-lack", (ENCY_TEXT.recipe_lack || "You lack: {list}").replace("{list}", clean(String(it.lack), 120))));
        }
      }
    }

    renderContent();
    encyRoot.append(card);
  }

  // ================================================================ H122: VIEWER SHOPS PANEL (System 29)
  // Viewer-run stalls: a hero sets up a stall and sells items to other viewers.
  // Town stalls from snapshot (town.viewer_stalls[]), hero stall from hero fields.
  // No hub_actions kind yet (System 29 not shipped). Read-only until engine lands.
  // SHOP_VS_TEXT from hub_viewershop_text (C-348). All DOM through el() — no innerHTML.
  // H147: viewer shop icons — src from page-owned SHOP_ICONS, safe for img.src (security invariant #2)
  var SHOP_ICONS = { closed: "web/icons/shops/shop_closed.png", open: "web/icons/shops/shop_open.png", sold: "web/icons/shops/shop_sold.png", stocked: "web/icons/shops/shop_stocked.png" };
  function shopIcon(key) { var src = SHOP_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "shop-icon"; img.width = 20; img.height = 20; return img; }
  const vsRoot = $("viewershopBody"), vsStat = $("viewershopStatus");
  function paintViewershop() {
    if (!vsRoot) return;
    vsRoot.replaceChildren();
    if (authOn === null && !session) { vsRoot.append(el("p", "note", "Checking whether sign-in is open\u2026")); return; }
    if (!session) {
      vsRoot.append(el("p", "", SHOP_VS_TEXT.sign_in || "Sign in to run a stall"));
      if (authOn === false) { vsRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      vsRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    vsRoot.append(top);
    const h = myHeroRow();
    const card = el("div", "vs-card hub-card");
    card.append(el("h3", "room-h", SHOP_VS_TEXT.title || "Stalls"));
    card.append(el("p", "note", SHOP_VS_TEXT.intro || "Any hero may set up a stall and sell to the others. The town takes a small cut and keeps the street tidy."));
    if (!h) {
      card.append(el("p", "note", SHOP_VS_TEXT.unpublished || "The street has not reported in yet."));
      vsRoot.append(card);
      return;
    }

    // --- Browse stalls from town snapshot ---
    const t = last;
    const stalls = (t && Array.isArray(t.viewer_stalls)) ? t.viewer_stalls : [];
    const browseCard = el("div", "vs-browse");
    browseCard.append(el("h4", "room-h", SHOP_VS_TEXT.browse || "Stalls in the street"));
    if (stalls.length === 0) {
      browseCard.append(el("p", "note", SHOP_VS_TEXT.browse_empty || "No stalls are open."));
    } else {
      const ul = el("ul", "room-list vs-list");
      stalls.slice(0, 30).forEach(function(stall) {
        if (!stall || typeof stall !== "object") return;
        const li = el("li", "room-row vs-row");
        const stallName = stall.name ? clean(String(stall.name), 40) : "?";
        const ownerName = stall.owner ? clean(String(stall.owner), 30) : "?";
        const isYours = stall.owner && h.name && String(stall.owner).toLowerCase() === String(h.name).toLowerCase();
        const ownerLabel = isYours
          ? (SHOP_VS_TEXT.owner_yours || "Your stall")
          : (SHOP_VS_TEXT.owner || "{name}\u2019s stall").replace("{name}", ownerName);
        li.append(el("b", "vs-name", stallName));
        li.append(el("span", "vs-owner", " \u2014 " + ownerLabel));
        var shIco = shopIcon(stall.open ? "open" : "closed"); if (shIco) li.append(shIco);
        const status = stall.open ? (SHOP_VS_TEXT.status_open || "Open") : (SHOP_VS_TEXT.status_closed || "Closed");
        li.append(el("span", "vs-status" + (stall.open ? " vs-open" : " vs-closed"), " \u00b7 " + status));
        if (stall.stock_count != null) {
          li.append(el("span", "vs-count", " \u00b7 " + (SHOP_VS_TEXT.qty || "Quantity: {n}").replace("{n}", String(stall.stock_count)) ));
        }
        li.setAttribute("aria-label", (SHOP_VS_TEXT.aria_stall || "Stall of {name}, {n} items").replace("{name}", ownerName).replace("{n}", String(stall.stock_count || 0)));
        // Shelf items (if stall has stock array)
        if (stall.open && Array.isArray(stall.stock) && stall.stock.length > 0) {
          const shelf = el("ul", "room-list vs-shelf");
          stall.stock.slice(0, 10).forEach(function(item) {
            if (!item || typeof item !== "object") return;
            const sli = el("li", "room-row vs-shelf-item");
            const iName = item.name ? clean(String(item.name), 40) : "?";
            sli.append(el("span", "vs-item-name", iName));
            if (item.price != null) {
              sli.append(el("span", "vs-price", " " + (SHOP_VS_TEXT.price_each || "{gold} gold each").replace("{gold}", String(item.price))));
            }
            if (item.qty != null && item.qty > 1) {
              sli.append(el("span", "vs-qty", " \u00d7" + String(item.qty)));
            }
            if (item.sold) { var slIco = shopIcon("sold"); if (slIco) sli.append(slIco);
              sli.append(el("span", "vs-sold-tag", " " + (SHOP_VS_TEXT.sold || "Sold")));
            }
            shelf.append(sli);
          });
          li.append(shelf);
        }
        ul.append(li);
      });
      browseCard.append(ul);
    }
    card.append(browseCard);

    // --- Your stall (hero-level fields) ---
    const myStall = el("div", "vs-mine");
    myStall.append(el("h4", "room-h", SHOP_VS_TEXT.owner_yours || "Your stall"));
    const hasStall = !!h.stall_name;
    if (!hasStall) {
      myStall.append(el("p", "note", SHOP_VS_TEXT.stall_none || "You have no stall."));
    } else {
      const sName = clean(String(h.stall_name), 40);
      myStall.append(el("p", "vs-mystall-name", (SHOP_VS_TEXT.stall_name || "Stall name") + ": " + sName));
      var msIco = shopIcon(!!h.stall_open ? "open" : "closed"); if (msIco) myStall.append(msIco);
      const myOpen = !!h.stall_open;
      myStall.append(el("span", "vs-status" + (myOpen ? " vs-open" : " vs-closed"),
        myOpen ? (SHOP_VS_TEXT.status_open || "Open") : (SHOP_VS_TEXT.status_closed || "Closed")));
      // Shelf
      const myShelf = (h.stall_stock && Array.isArray(h.stall_stock)) ? h.stall_stock : [];
      const shelfDiv = el("div", "vs-my-shelf");
      shelfDiv.append(el("h5", "room-h", SHOP_VS_TEXT.shelf || "On the shelf"));
      if (myShelf.length === 0) {
        shelfDiv.append(el("p", "note", SHOP_VS_TEXT.shelf_empty || "The shelf is empty."));
      } else {
        const sul = el("ul", "room-list vs-shelf");
        myShelf.slice(0, 20).forEach(function(item) {
          if (!item || typeof item !== "object") return;
          const sli = el("li", "room-row vs-shelf-item");
          const iName = item.name ? clean(String(item.name), 40) : "?";
          sli.append(el("span", "vs-item-name", iName));
          if (item.price != null) sli.append(el("span", "vs-price", " " + (SHOP_VS_TEXT.price_each || "{gold} gold each").replace("{gold}", String(item.price))));
          if (item.qty != null && item.qty > 1) sli.append(el("span", "vs-qty", " \u00d7" + String(item.qty)));
          sul.append(sli);
        });
        shelfDiv.append(sul);
      }
      myStall.append(shelfDiv);
      // Earnings
      if (h.stall_earned != null && h.stall_earned > 0) {
        myStall.append(el("p", "vs-earned", (SHOP_VS_TEXT.earned || "Waiting for you: {gold} gold").replace("{gold}", String(h.stall_earned))));
      }
      // Recent sales
      const sales = (h.stall_history && Array.isArray(h.stall_history)) ? h.stall_history : [];
      if (sales.length > 0) {
        const histDiv = el("div", "vs-history");
        histDiv.append(el("h5", "room-h", SHOP_VS_TEXT.history || "Recent sales"));
        const hul = el("ul", "room-list vs-sales");
        sales.slice(0, 10).forEach(function(sale) {
          if (!sale || typeof sale !== "object") return;
          const hli = el("li", "room-row vs-sale-row");
          const line = (SHOP_VS_TEXT.sold_line || "{item} sold to {name} for {gold} gold.")
            .replace("{item}", clean(String(sale.item || "?"), 40))
            .replace("{name}", clean(String(sale.buyer || "?"), 30))
            .replace("{gold}", String(sale.gold || 0));
          hli.append(el("span", "", line));
          hul.append(hli);
        });
        histDiv.append(hul);
        myStall.append(histDiv);
      } else {
        myStall.append(el("p", "note", SHOP_VS_TEXT.history_empty || "No sales yet."));
      }
    }
    card.append(myStall);

    // Footer notes
    if (SHOP_VS_TEXT.cut_note) card.append(el("p", "note vs-note", SHOP_VS_TEXT.cut_note));
    if (SHOP_VS_TEXT.price_note) card.append(el("p", "note vs-note", SHOP_VS_TEXT.price_note));
    vsRoot.append(card);
  }

  // ================================================================ H123: STARTER KIT PANEL
  // The guild post's day-one kit: what every new hero gets, first-steps checklist,
  // recently enlisted heroes, and tips for getting started.
  // STARTER_TEXT from hub_starter_text (C-348). All DOM through el() — no innerHTML.
  const starterRoot = $("starterBody"), starterStat = $("starterStatus");
  function paintStarter() {
    if (!starterRoot) return;
    starterRoot.replaceChildren();
    if (authOn === null && !session) { starterRoot.append(el("p", "note", "Checking whether sign-in is open\u2026")); return; }
    if (!session) {
      starterRoot.append(el("p", "", STARTER_TEXT.sign_in || "Sign in to see your kit"));
      if (authOn === false) { starterRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      var b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      starterRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    var top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    starterRoot.append(top);
    var h = myHeroRow();
    var card = el("div", "starter-card hub-card");
    card.append(el("h3", "room-h", STARTER_TEXT.title || "Your Starter Kit"));
    card.append(el("p", "note", STARTER_TEXT.intro || "Every new hero leaves the guild post with the same plain kit. It is not much. It is enough to start."));
    card.append(el("p", "note starter-sub", STARTER_TEXT.subtitle || "Plain steel, leather and a little coin."));
    if (!h) {
      card.append(el("p", "note", STARTER_TEXT.unpublished || "The starter kit has not reported in yet."));
      starterRoot.append(card);
      return;
    }

    // --- Your kit summary ---
    var kitSection = el("div", "starter-kit");
    kitSection.append(el("h4", "room-h", STARTER_TEXT.yours || "Your kit"));
    if (h.kit_given) {
      kitSection.append(el("p", "starter-given", STARTER_TEXT.kit_given || "Your kit was handed over at the post."));
    } else {
      kitSection.append(el("p", "note", STARTER_TEXT.kit_none || "No kit has been handed to you yet."));
    }

    // Kit items list (weapon, armour, gold, potions, oil from hero sheet)
    var kitList = el("ul", "room-list starter-items");
    var wName = (h.weapon && h.weapon.name) ? clean(String(h.weapon.name), 40) : null;
    if (wName) {
      var wLi = el("li", "room-row starter-row");
      wLi.append(el("img", "starter-icon", ""));
      wLi.lastChild.src = "web/icons/starter/starter_step_wear.png"; wLi.lastChild.alt = "";
      wLi.lastChild.width = 24; wLi.lastChild.height = 24; wLi.lastChild.loading = "lazy";
      wLi.append(el("span", "", (STARTER_TEXT.weapon_line || "Weapon: {item}").replace("{item}", wName)));
      kitList.append(wLi);
    }
    var aName = (h.armour && h.armour.name) ? clean(String(h.armour.name), 40) : ((h.armor && h.armor.name) ? clean(String(h.armor.name), 40) : null);
    if (aName) {
      var aLi = el("li", "room-row starter-row");
      aLi.append(el("img", "starter-icon", ""));
      aLi.lastChild.src = "web/icons/starter/starter_step_wear.png"; aLi.lastChild.alt = "";
      aLi.lastChild.width = 24; aLi.lastChild.height = 24; aLi.lastChild.loading = "lazy";
      aLi.append(el("span", "", (STARTER_TEXT.armour_line || "Armour: {item}").replace("{item}", aName)));
      kitList.append(aLi);
    }
    if (h.gold != null) {
      var gLi = el("li", "room-row starter-row");
      gLi.append(el("img", "starter-icon", ""));
      gLi.lastChild.src = "web/icons/starter/starter_potion_oil.png"; gLi.lastChild.alt = "";
      gLi.lastChild.width = 24; gLi.lastChild.height = 24; gLi.lastChild.loading = "lazy";
      gLi.append(el("span", "", (STARTER_TEXT.gold_line || "Gold: {gold}").replace("{gold}", String(h.gold))));
      kitList.append(gLi);
    }
    if (h.potions != null && +h.potions > 0) {
      var pLi = el("li", "room-row starter-row");
      pLi.append(el("img", "starter-icon", ""));
      pLi.lastChild.src = "web/icons/starter/starter_potion_oil.png"; pLi.lastChild.alt = "";
      pLi.lastChild.width = 24; pLi.lastChild.height = 24; pLi.lastChild.loading = "lazy";
      pLi.append(el("span", "", (STARTER_TEXT.potion_line || "Potions: {n}").replace("{n}", String(h.potions))));
      kitList.append(pLi);
    }
    if (h.oil != null && +h.oil > 0) {
      var oLi = el("li", "room-row starter-row");
      oLi.append(el("img", "starter-icon", ""));
      oLi.lastChild.src = "web/icons/starter/starter_potion_oil.png"; oLi.lastChild.alt = "";
      oLi.lastChild.width = 24; oLi.lastChild.height = 24; oLi.lastChild.loading = "lazy";
      oLi.append(el("span", "", (STARTER_TEXT.oil_line || "Oil: {n}").replace("{n}", String(h.oil))));
      kitList.append(oLi);
    }
    if (kitList.children.length === 0) {
      kitSection.append(el("p", "note", STARTER_TEXT.kit_list_empty || "The post has not reported its kit."));
    } else {
      kitSection.append(el("p", "room-h starter-list-h", STARTER_TEXT.kit_list || "What the post gives"));
      kitSection.append(kitList);
    }
    card.append(kitSection);

    // --- First steps checklist ---
    var stepsSection = el("div", "starter-steps");
    stepsSection.append(el("h4", "room-h", STARTER_TEXT.first_steps || "First steps"));
    var steps = [
      { key: "step_wear",   icon: "web/icons/starter/starter_step_wear.png",   check: function() { return wName != null; } },
      { key: "step_quest",  icon: "web/icons/starter/starter_step_quest.png",  check: function() { return h.quest && String(h.quest).length > 0; } },
      { key: "step_delve",  icon: "web/icons/starter/starter_step_delve.png",  check: function() { return h.delves != null && +h.delves > 0; } },
      { key: "step_return", icon: "web/icons/starter/starter_step_return.png", check: function() { return h.kills != null && +h.kills > 0; } }
    ];
    var stepList = el("ul", "room-list starter-checklist");
    for (var si = 0; si < steps.length; si++) {
      var s = steps[si];
      var done = s.check();
      var sli = el("li", "room-row starter-step" + (done ? " starter-done" : ""));
      sli.append(el("img", "starter-icon", ""));
      sli.lastChild.src = s.icon; sli.lastChild.alt = "";
      sli.lastChild.width = 24; sli.lastChild.height = 24; sli.lastChild.loading = "lazy";
      sli.append(el("span", "starter-step-label", STARTER_TEXT[s.key] || s.key));
      sli.append(el("span", "starter-step-status" + (done ? " done" : ""), done ? (STARTER_TEXT.step_done || "Done") : (STARTER_TEXT.step_todo || "Not yet")));
      sli.setAttribute("aria-label", (STARTER_TEXT.aria_kit || "{item}").replace("{item}", STARTER_TEXT[s.key] || s.key) + " \u2014 " + (done ? (STARTER_TEXT.step_done || "Done") : (STARTER_TEXT.step_todo || "Not yet")));
      stepList.append(sli);
    }
    stepsSection.append(stepList);
    card.append(stepsSection);

    // --- Recently enlisted heroes from the town snapshot ---
    var recentSection = el("div", "starter-recent");
    recentSection.append(el("h4", "room-h", STARTER_TEXT.new_title || "New to Bellmire"));
    var allHeroes = arr(last && last.payload && last.payload.heroes);
    // Collect heroes at level 1 as "recently enlisted"
    var newHeroes = [];
    for (var ni = 0; ni < allHeroes.length && newHeroes.length < 10; ni++) {
      var nh = allHeroes[ni];
      if (nh && +nh.level === 1 && nh.delves != null && +nh.delves <= 1) {
        newHeroes.push(nh);
      }
    }
    if (newHeroes.length === 0) {
      recentSection.append(el("p", "note", STARTER_TEXT.new_recent_empty || "No one has enlisted lately."));
    } else {
      recentSection.append(el("p", "note", STARTER_TEXT.new_recent || "Newly enlisted"));
      var nul = el("ul", "room-list starter-new-list");
      for (var ri = 0; ri < newHeroes.length; ri++) {
        var rh = newHeroes[ri];
        var rli = el("li", "room-row starter-new-row");
        rli.append(el("img", "starter-icon", ""));
        rli.lastChild.src = "web/icons/starter/starter_new_enlisted.png"; rli.lastChild.alt = "";
        rli.lastChild.width = 24; rli.lastChild.height = 24; rli.lastChild.loading = "lazy";
        var rName = clean(String(rh.name || "?"), 30);
        rli.append(el("span", "starter-new-name", (STARTER_TEXT.new_line || "{name} took the guild\u2019s kit.").replace("{name}", rName)));
        nul.append(rli);
      }
      recentSection.append(nul);
    }
    card.append(recentSection);

    // --- Tips ---
    var tipsSection = el("div", "starter-tips");
    var tipKeys = ["tip_wear", "tip_oil", "tip_potion", "tip_bank", "tip_sell", "tip_next"];
    var hasTips = false;
    for (var ti = 0; ti < tipKeys.length; ti++) {
      if (STARTER_TEXT[tipKeys[ti]]) { hasTips = true; break; }
    }
    if (hasTips) {
      var tipUl = el("ul", "room-list starter-tip-list");
      for (var ti2 = 0; ti2 < tipKeys.length; ti2++) {
        var tipVal = STARTER_TEXT[tipKeys[ti2]];
        if (tipVal) {
          var tli = el("li", "room-row starter-tip");
          tli.append(el("span", "starter-tip-text", tipVal));
          tipUl.append(tli);
        }
      }
      tipsSection.append(tipUl);
    }
    card.append(tipsSection);

    starterRoot.append(card);
  }


  // ================================================================ H124: REPUTATION PANEL
  // Standing with townsfolk (per-NPC reputation counts). Engine: REP_NPCS, REP_AT tiers.
  // REP_TEXT from hub_reputation_text (C-348). All DOM through el() — no innerHTML.
  // snapshot_pub does not yet export per-NPC reputation — panel handles absence gracefully.
  const repRoot = $("reputationBody"), repStat = $("reputationStatus");
  const REP_NPCS = ["smithy", "innkeeper", "fishmonger", "chandler", "trader"];
  const REP_AT = [10, 25, 50, 100];
  const REP_STATE_KEYS = ["state_stranger", "state_known", "state_friendly", "state_trusted", "state_valued"];
  const REP_ICONS = {
    stranger: "web/icons/reputation/rep_known.png",
    known:    "web/icons/reputation/rep_known.png",
    friendly: "web/icons/reputation/rep_friendly.png",
    trusted:  "web/icons/reputation/rep_friendly.png",
    valued:   "web/icons/reputation/rep_friendly.png",
    cold:     "web/icons/reputation/rep_cold.png",
    hostile:  "web/icons/reputation/rep_hostile.png"
  };
  function repTier(n) {
    n = +n || 0;
    if (n < 0) return n <= -50 ? "hostile" : "cold";
    for (var i = REP_AT.length - 1; i >= 0; i--) { if (n >= REP_AT[i]) return REP_STATE_KEYS[i + 1].replace("state_", ""); }
    return "stranger";
  }
  function repStateLabel(tier) {
    return REP_TEXT["state_" + tier] || tier;
  }
  function paintReputation() {
    if (!repRoot) return;
    repRoot.replaceChildren();
    if (authOn === null && !session) { repRoot.append(el("p", "note", "Checking whether sign-in is open…")); return; }
    if (!session) {
      repRoot.append(el("p", "", REP_TEXT.sign_in || "Sign in to see your standing"));
      if (authOn === false) { repRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      var b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      repRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    var top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    repRoot.append(top);
    var h = myHeroRow();
    var card = el("div", "rep-card hub-card");
    card.append(el("h3", "room-h", REP_TEXT.title || "Standing in Town"));
    card.append(el("p", "note", REP_TEXT.intro || "Townsfolk keep their own counts."));
    card.append(el("p", "note rep-sub", REP_TEXT.subtitle || "Who thinks well of you, and who does not."));
    if (!h) {
      card.append(el("p", "note", REP_TEXT.unpublished || "The standing ledger has not reported in yet."));
      repRoot.append(card);
      return;
    }
    var rep = h.reputation;
    if (!rep || typeof rep !== "object") {
      card.append(el("p", "note", REP_TEXT.unpublished || "The standing ledger has not reported in yet."));
      repRoot.append(card);
      return;
    }

    // --- Your standing with each NPC ---
    var standSection = el("div", "rep-standings");
    standSection.append(el("h4", "room-h", REP_TEXT.yours || "Your standing"));
    var hasAny = false;
    var npcList = el("ul", "room-list rep-npc-list");
    for (var ni = 0; ni < REP_NPCS.length; ni++) {
      var npc = REP_NPCS[ni];
      var pts = rep[npc];
      if (pts == null) continue;
      hasAny = true;
      pts = +pts || 0;
      var tier = repTier(pts);
      var label = repStateLabel(tier);
      var npcName = clean(String(npc), 30);
      var roleName = npcName.charAt(0).toUpperCase() + npcName.slice(1);
      var li = el("li", "room-row rep-npc-row");
      var icon = el("img", "rep-icon", "");
      icon.src = REP_ICONS[tier] || REP_ICONS.stranger;
      icon.alt = ""; icon.width = 28; icon.height = 28; icon.loading = "lazy";
      li.append(icon);
      var info = el("span", "rep-npc-info");
      info.append(el("span", "rep-npc-name", (REP_TEXT.npc_line || "{name}, {role}").replace("{name}", roleName).replace("{role}", roleName)));
      info.append(el("span", "rep-state rep-state-" + tier, label));
      info.append(el("span", "rep-pts note", (REP_TEXT.points_line || "{n} points").replace("{n}", String(pts))));
      li.append(info);
      li.setAttribute("aria-label", (REP_TEXT.aria_standing || "Standing with {name}: {state}").replace("{name}", roleName).replace("{state}", label));
      npcList.append(li);
    }
    if (!hasAny) {
      standSection.append(el("p", "note", REP_TEXT.yours_none || "No one in town has formed a view of you yet."));
    } else {
      standSection.append(npcList);
    }
    card.append(standSection);

    // --- How standing moves ---
    var howSection = el("div", "rep-how");
    howSection.append(el("h4", "room-h", REP_TEXT.how_title || "How standing moves"));
    if (REP_TEXT.how_help) howSection.append(el("p", "rep-how-line", REP_TEXT.how_help));
    if (REP_TEXT.how_harm) howSection.append(el("p", "rep-how-line", REP_TEXT.how_harm));
    card.append(howSection);

    // --- Perks ---
    var perkSection = el("div", "rep-perks");
    perkSection.append(el("h4", "room-h", REP_TEXT.perk_title || "What it earns"));
    var perkStrs = [];
    for (var pi = 0; pi < REP_AT.length; pi++) {
      var pTier = REP_STATE_KEYS[pi + 1].replace("state_", "");
      var pLabel = repStateLabel(pTier);
      var perkDesc = (REP_TEXT.perk_line || "{effect}").replace("{effect}", pLabel + ": " + (pi + 1) * 2 + "% discount");
      perkStrs.push(perkDesc);
    }
    if (perkStrs.length > 0) {
      var pul = el("ul", "room-list rep-perk-list");
      for (var pk = 0; pk < perkStrs.length; pk++) {
        var pli = el("li", "room-row rep-perk-row");
        var pIcon = el("img", "rep-icon", "");
        pIcon.src = "web/icons/reputation/rep_perk.png";
        pIcon.alt = ""; pIcon.width = 24; pIcon.height = 24; pIcon.loading = "lazy";
        pli.append(pIcon);
        pli.append(el("span", "rep-perk-text", perkStrs[pk]));
        pul.append(pli);
      }
      perkSection.append(pul);
    } else {
      perkSection.append(el("p", "note", REP_TEXT.perk_none || "Nothing yet."));
    }
    if (REP_TEXT.perk_hidden) perkSection.append(el("p", "note rep-hidden", REP_TEXT.perk_hidden));
    card.append(perkSection);

    repRoot.append(card);
  }


  // ================================================================ H125: GOLD SINKS PANEL
  // "Where Gold Goes" — read-only breakdown of costs in town.
  // GOLDSINKS_TEXT from hub_gold_sinks_text. All DOM through el() — no innerHTML.
  // snapshot_pub does not yet export per-hero gold_sinks — panel handles absence gracefully.
  const gsRoot = $("goldsinksBody"), gsStat = $("goldsinksStatus");
  const GS_CATS = ["repair", "forge", "oil", "respec", "reroll", "dye", "room", "tax"];
  const GS_ICONS = {
    repair: "web/icons/gold_sinks/sink_repair.png",
    forge:  "web/icons/gold_sinks/sink_forge.png",
    oil:    "web/icons/gold_sinks/sink_oil.png",
    respec: "web/icons/gold_sinks/sink_respec.png",
    reroll: "web/icons/gold_sinks/sink_reroll.png",
    dye:    "web/icons/gold_sinks/sink_dye.png",
    room:   "web/icons/gold_sinks/sink_room.png",
    tax:    "web/icons/gold_sinks/sink_tax.png"
  };
  function paintGoldSinks() {
    if (!gsRoot) return;
    gsRoot.replaceChildren();
    if (authOn === null && !session) { gsRoot.append(el("p", "note", "Checking whether sign-in is open\u2026")); return; }
    if (!session) {
      gsRoot.append(el("p", "", GOLDSINKS_TEXT.sign_in || "Sign in to see your costs"));
      if (authOn === false) { gsRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      var b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      gsRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    var top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    gsRoot.append(top);
    var h = myHeroRow();
    var card = el("div", "gs-card hub-card");
    card.append(el("h3", "room-h", GOLDSINKS_TEXT.title || "Where Gold Goes"));
    card.append(el("p", "note", GOLDSINKS_TEXT.intro || "Gold leaves the purse in a few set places. Here they are in one list."));
    card.append(el("p", "note gs-sub", GOLDSINKS_TEXT.subtitle || "The smithy, the repair bench and the tax collector."));

    // --- Your purse ---
    if (h && h.gold != null) {
      var purseRow = el("div", "gs-purse");
      purseRow.append(el("h4", "room-h", GOLDSINKS_TEXT.yours || "Your purse"));
      purseRow.append(el("p", "gs-gold", (GOLDSINKS_TEXT.gold_line || "{gold} gold").replace("{gold}", String(h.gold))));
      card.append(purseRow);
    }

    if (!h) {
      card.append(el("p", "note", GOLDSINKS_TEXT.unpublished || "The cost ledger has not reported in yet."));
      gsRoot.append(card);
      return;
    }

    // --- Cost categories ---
    var costsSection = el("div", "gs-costs");
    costsSection.append(el("h4", "room-h", GOLDSINKS_TEXT.list || "Costs in town"));
    var sinks = h.gold_sinks;
    if (!sinks || typeof sinks !== "object") {
      costsSection.append(el("p", "note", GOLDSINKS_TEXT.list_empty || "No costs have been reported."));
    } else {
      var hasCost = false;
      var costList = el("ul", "room-list gs-cost-list");
      for (var ci = 0; ci < GS_CATS.length; ci++) {
        var cat = GS_CATS[ci];
        var catData = sinks[cat];
        if (catData == null) continue;
        hasCost = true;
        var gold = typeof catData === "object" ? (+catData.gold || 0) : (+catData || 0);
        var item = typeof catData === "object" && catData.item ? String(catData.item) : null;
        var catTitle = GOLDSINKS_TEXT[cat + "_title"] || cat.charAt(0).toUpperCase() + cat.slice(1);
        var lineKey = cat + "_line";
        var lineTpl = GOLDSINKS_TEXT[lineKey] || "{gold} gold";
        var lineText = lineTpl.replace("{gold}", String(gold));
        if (item) lineText = lineText.replace("{item}", clean(item, 40));
        var li = el("li", "room-row gs-row");
        var icon = el("img", "gs-icon", "");
        icon.src = GS_ICONS[cat] || "";
        icon.alt = ""; icon.width = 32; icon.height = 32; icon.loading = "lazy";
        li.append(icon);
        var info = el("span", "gs-info");
        info.append(el("span", "gs-cat-name", catTitle));
        info.append(el("span", "gs-cat-line", lineText));
        li.append(info);
        li.setAttribute("aria-label", (GOLDSINKS_TEXT.aria_cost || "{name}: {gold} gold").replace("{name}", catTitle).replace("{gold}", String(gold)));
        costList.append(li);
      }
      if (!hasCost) {
        costsSection.append(el("p", "note", GOLDSINKS_TEXT.list_empty || "No costs have been reported."));
      } else {
        costsSection.append(costList);
      }
      // Tax note
      if (sinks.tax != null && GOLDSINKS_TEXT.tax_note) {
        costsSection.append(el("p", "note gs-tax-note", GOLDSINKS_TEXT.tax_note));
      }
    }
    card.append(costsSection);

    // --- Spent so far ---
    var spentSection = el("div", "gs-spent");
    spentSection.append(el("h4", "room-h", GOLDSINKS_TEXT.spent_title || "Spent so far"));
    if (sinks && typeof sinks === "object" && sinks.spent != null) {
      spentSection.append(el("p", "gs-spent-line", (GOLDSINKS_TEXT.spent_line || "{gold} gold spent").replace("{gold}", String(sinks.spent))));
    } else {
      spentSection.append(el("p", "note", GOLDSINKS_TEXT.spent_none || "You have spent nothing yet."));
    }
    card.append(spentSection);

    gsRoot.append(card);
  }

  // H126: Fishing panel ("The Ford") -- read-only display, no hub_actions kind yet.
  // FISHING_TEXT from hub_fishing_text. All DOM through el() -- no innerHTML.
  const fishRoot = $("fishingBody"), fishStat = $("fishingStatus");
  const FISH_SPECIES = ["mud_carp","river_perch","bellmire_trout","silver_pike","mountain_char","glowfin_eel","grinning_carp"];
  const FISH_RARITY = { mud_carp: "Common, 2g", river_perch: "Common, 3g", bellmire_trout: "Uncommon, 6g", silver_pike: "Uncommon, 9g", mountain_char: "Rare, 18g", glowfin_eel: "Very Rare, 40g", grinning_carp: "Legendary, 120g" };
  const FISH_ICONS = {
    mud_carp:       "web/icons/fishing/mud_carp.png",
    river_perch:    "web/icons/fishing/river_perch.png",
    bellmire_trout: "web/icons/fishing/bellmire_trout.png",
    silver_pike:    "web/icons/fishing/silver_pike.png",
    mountain_char:  "web/icons/fishing/mountain_char.png",
    glowfin_eel:    "web/icons/fishing/glowfin_eel.png",
    grinning_carp:  "web/icons/fishing/grinning_carp.png",
    bait:           "web/icons/fishing/fish_bait.png",
    cast:           "web/icons/fishing/fish_cast.png",
    catch_icon:     "web/icons/fishing/fish_catch.png",
    sell:           "web/icons/fishing/fish_sell.png",
    record:         "web/icons/fishing/fish_record.png",
    river_low:      "web/icons/fishing/fish_low.png",
    river_high:     "web/icons/fishing/fish_high.png",
    river_still:    "web/icons/fishing/fish_still.png"
  };
  function paintFishing() {
    if (!fishRoot) return;
    fishRoot.replaceChildren();
    if (authOn === null && !session) { fishRoot.append(el("p", "note", "Checking whether sign-in is open...")); return; }
    if (!session) {
      fishRoot.append(el("p", "", FISHING_TEXT.sign_in || "Sign in to see the ford"));
      if (authOn === false) { fishRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      var b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      fishRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    var top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    fishRoot.append(top);
    var h = myHeroRow();
    var card = el("div", "fi-card hub-card");
    card.append(el("h3", "room-h", FISHING_TEXT.title || "The Ford"));
    card.append(el("p", "note", FISHING_TEXT.intro || "The ford at the low bridge, where patient hands try their luck."));
    card.append(el("p", "note fi-sub", FISHING_TEXT.subtitle || "Line, hook and a patient hour."));
    /* river status */
    var rivSec = el("div", "fi-river");
    rivSec.append(el("h4", "room-h", FISHING_TEXT.river_title || "River"));
    var rivRow = el("div", "fi-row");
    var rivImg = el("img", "fi-icon"); rivImg.width = 32; rivImg.height = 32; rivImg.alt = ""; rivImg.loading = "lazy";
    var rivState = (h && h.fishing) ? h.fishing.river : "still";
    if (rivState === "low") rivImg.src = FISH_ICONS.river_low;
    else if (rivState === "high") rivImg.src = FISH_ICONS.river_high;
    else rivImg.src = FISH_ICONS.river_still;
    rivRow.append(rivImg);
    var rivText = FISHING_TEXT["river_" + (rivState || "still")] || "The water is calm.";
    rivRow.append(el("span", "fi-river-line", rivText));
    rivSec.append(rivRow);
    if (FISHING_TEXT.time_line) rivSec.append(el("p", "note fi-time", FISHING_TEXT.time_line));
    card.append(rivSec);
    /* your catch */
    var catSec = el("div", "fi-catch");
    catSec.append(el("h4", "room-h", FISHING_TEXT.yours || "Your Catch"));
    if (h && h.fishing && h.fishing.count > 0) {
      var catRow = el("div", "fi-row");
      var catImg = el("img", "fi-icon"); catImg.src = FISH_ICONS.catch_icon; catImg.width = 32; catImg.height = 32; catImg.alt = ""; catImg.loading = "lazy";
      catRow.append(catImg);
      var catInfo = el("span", "fi-info");
      catInfo.append(el("span", "fi-catch-count", (FISHING_TEXT.catch_count || "Total caught: ") + String(h.fishing.count)));
      if (h.fishing.best) catInfo.append(el("span", "fi-catch-best", (FISHING_TEXT.catch_best || "Best: ") + clean(h.fishing.best, 30)));
      catRow.append(catInfo);
      catSec.append(catRow);
    } else if (h) {
      catSec.append(el("p", "note", FISHING_TEXT.yours_none || FISHING_TEXT.catch_none || "No fish caught yet."));
    }
    card.append(catSec);
    if (!h) {
      card.append(el("p", "note", FISHING_TEXT.unpublished || "The fishing ledger has not reported in yet."));
    }
    /* species almanac */
    var spSec = el("div", "fi-species");
    spSec.append(el("h4", "room-h", "Species"));
    var spList = el("ul", "room-list fi-species-list");
    for (var si = 0; si < FISH_SPECIES.length; si++) {
      var sp = FISH_SPECIES[si];
      var spRow = el("li", "room-row fi-row");
      var spImg = el("img", "fi-icon"); spImg.src = FISH_ICONS[sp] || ""; spImg.width = 32; spImg.height = 32; spImg.alt = ""; spImg.loading = "lazy";
      spRow.append(spImg);
      var spInfo = el("span", "fi-info");
      var spLabel = sp.split("_").map(function(w) { return w.charAt(0).toUpperCase() + w.slice(1); }).join(" ");
      spInfo.append(el("span", "fi-species-name", spLabel));
      if (FISH_RARITY[sp]) spInfo.append(el("span", "fi-species-rarity", FISH_RARITY[sp]));
      spRow.append(spInfo);
      spRow.setAttribute("aria-label", spLabel + (FISH_RARITY[sp] ? " - " + FISH_RARITY[sp] : ""));
      spList.append(spRow);
    }
    spSec.append(spList);
    card.append(spSec);
    /* records */
    var recSec = el("div", "fi-records");
    recSec.append(el("h4", "room-h", FISHING_TEXT.record_title || "Records"));
    if (h && h.fishing && h.fishing.records && h.fishing.records.length) {
      for (var ri = 0; ri < h.fishing.records.length; ri++) {
        var recRow = el("div", "fi-row");
        var recImg = el("img", "fi-icon"); recImg.src = FISH_ICONS.record; recImg.width = 32; recImg.height = 32; recImg.alt = ""; recImg.loading = "lazy";
        recRow.append(recImg);
        recRow.append(el("span", "fi-record-line", clean(h.fishing.records[ri], 60)));
        recSec.append(recRow);
      }
    } else {
      recSec.append(el("p", "note", FISHING_TEXT.record_empty || "No records yet."));
    }
    card.append(recSec);
    /* ladder */
    var ladSec = el("div", "fi-ladder");
    ladSec.append(el("h4", "room-h", FISHING_TEXT.ladder_title || "Ladder"));
    if (h && h.fishing && h.fishing.ladder && h.fishing.ladder.length) {
      for (var ldi = 0; ldi < h.fishing.ladder.length; ldi++) {
        var ent = h.fishing.ladder[ldi];
        var ladRow = el("div", "fi-row");
        ladRow.append(el("span", "fi-ladder-rank", String(ent.rank || "-")));
        ladRow.append(el("span", "fi-ladder-name", clean(ent.name || "", 24)));
        ladRow.append(el("span", "fi-ladder-score", String(ent.score || 0)));
        ladSec.append(ladRow);
      }
    } else {
      ladSec.append(el("p", "note", FISHING_TEXT.ladder_empty || "No anglers yet."));
    }
    card.append(ladSec);
    /* tips */
    var tipSec = el("div", "fi-tips");
    tipSec.append(el("h4", "room-h", "Tips"));
    if (FISHING_TEXT.tip_one) tipSec.append(el("p", "note fi-tip", FISHING_TEXT.tip_one));
    if (FISHING_TEXT.tip_two) tipSec.append(el("p", "note fi-tip", FISHING_TEXT.tip_two));
    if (FISHING_TEXT.tip_three) tipSec.append(el("p", "note fi-tip", FISHING_TEXT.tip_three));
    card.append(tipSec);
    fishRoot.append(card);
  }

  // H127: Specialize panel ("Paths of the Trade") — read-only display of hero's
  // specialization path, available paths for their class, lock status.
  // SPECIALIZE_TEXT from hub_specialize_text. All DOM through el() — no innerHTML.
  const specRoot = $("specializeBody"), specStat = $("specializeStatus");
  function paintSpecialize() {
    if (!specRoot) return;
    specRoot.replaceChildren();
    const T = SPECIALIZE_TEXT;
    if (authOn === null && !session) { specRoot.append(el("p", "note", "Checking whether sign-in is open…")); return; }
    if (!session) {
      specRoot.append(el("p", "", T.sign_in || "Sign in to view your hero’s path."));
      if (authOn === false) { specRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      specRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    const h = myHeroRow();
    if (!h) { specRoot.append(el("p", "panel-empty", T.error_no_hero || "No hero found.")); return; }
    const cls = cleanName(h.class || "").toLowerCase();
    const lvl = Number(h.level) || 0;
    const specName = cleanName(h.spec_name || "");
    const unlocked = lvl >= SPEC_AT;
    const classPaths = PATHS[cls];
    const frag = document.createDocumentFragment();
    /* intro */
    const intro = (T.intro || "At level {level}, a hero may choose a specialization path.").replace(/\{level\}/g, String(SPEC_AT));
    if (specStat) specStat.textContent = intro;
    /* hero info card */
    var card = el("div", "sp-card");
    /* class row */
    var row = el("div", "sp-row");
    var ico = document.createElement("img"); ico.src = "web/icons/specialize/spec_ledger.png"; ico.alt = ""; ico.width = 24; ico.height = 24; ico.className = "sp-icon";
    row.append(ico);
    var info = el("div", "sp-info"); info.append(el("span", "sp-label", T.class_line || "Class"), el("span", "sp-value", cleanName(h.class || ""))); row.append(info);
    card.append(row);
    /* level row */
    row = el("div", "sp-row");
    ico = document.createElement("img"); ico.src = "web/icons/specialize/spec_fork.png"; ico.alt = ""; ico.width = 24; ico.height = 24; ico.className = "sp-icon";
    row.append(ico);
    info = el("div", "sp-info"); info.append(el("span", "sp-label", T.level_line || "Level"), el("span", "sp-value", String(lvl))); row.append(info);
    card.append(row);
    /* current path row */
    row = el("div", "sp-row");
    ico = document.createElement("img"); ico.src = specName ? "web/icons/specialize/spec_chosen.png" : (unlocked ? "web/icons/specialize/spec_open.png" : "web/icons/specialize/spec_locked.png"); ico.alt = ""; ico.width = 24; ico.height = 24; ico.className = "sp-icon";
    row.append(ico);
    info = el("div", "sp-info"); info.append(el("span", "sp-label", T.yours || "Your Path"), el("span", "sp-value", specName || (T.yours_none || "You have not chosen a path yet."))); row.append(info);
    card.append(row);
    frag.append(card);
    /* lock banner */
    if (!unlocked) {
      var lockMsg = (T.locked || "Paths unlock at level {level}.").replace(/\{level\}/g, String(SPEC_AT));
      frag.append(el("p", "sp-lock", lockMsg));
    }
    /* available paths list */
    frag.append(el("h3", "sp-list-head", T.list || "Available Paths"));
    if (!classPaths || classPaths.length === 0) {
      frag.append(el("p", "panel-empty", T.list_empty || "No paths are defined for this class."));
    } else {
      var pathsWrap = el("div", "sp-paths"); pathsWrap.setAttribute("role", "list");
      for (var pi = 0; pi < classPaths.length; pi++) {
        var stem = classPaths[pi][0], dispName = classPaths[pi][1];
        var pRow = el("div", "sp-path-row"); pRow.setAttribute("role", "listitem");
        pRow.setAttribute("aria-label", (T.aria_path || "Specialization path") + ": " + cleanName(dispName));
        ico = document.createElement("img"); ico.src = "web/icons/specialize/spec_list.png"; ico.alt = ""; ico.width = 20; ico.height = 20; ico.className = "sp-icon";
        pRow.append(ico);
        info = el("div", "sp-info"); info.append(el("span", "sp-path-name", cleanName(dispName)));
        if (specName && specName.toLowerCase() === dispName.toLowerCase()) {
          info.append(el("span", "sp-badge sp-badge-chosen", T.path_chosen || "Chosen"));
        } else if (!unlocked) {
          info.append(el("span", "sp-badge sp-badge-locked", T.locked_short || "Locked"));
        } else {
          info.append(el("span", "sp-badge sp-badge-open", T.open_short || "Open"));
        }
        pRow.append(info);
        pathsWrap.append(pRow);
      }
      frag.append(pathsWrap);
    }
    /* respec note */
    frag.append(el("p", "sp-note", T.respec_note || "Respecialization is not available."));
    specRoot.append(frag);
  }

        // H111: Deeds panel (System 32). Achievement tracking — earned deeds, locked deeds, titles.
  // No new hub_actions kind (read-only until engine System 32 lands).
  // DEEDS_TEXT from hub_achievements_text (C-342). All DOM through el() — no innerHTML.
  const deedsRoot = $("deedsBody"), deedsStat = $("deedsStatus");
  const DEED_ICONS = { earned: "web/icons/places/deed_earned.png", locked: "web/icons/places/deed_locked.png", fifty_errands: "web/icons/places/deed_fifty_errands.png", first_dawn: "web/icons/places/deed_first_dawn.png", first_errand: "web/icons/places/deed_first_errand.png", first_prestige: "web/icons/places/deed_first_prestige.png", month_keeper: "web/icons/places/deed_month_keeper.png", night_owl: "web/icons/places/deed_night_owl.png", proven_rank: "web/icons/places/deed_proven_rank.png", shadow_sworn: "web/icons/places/deed_shadow_sworn.png", streak_seven: "web/icons/places/deed_streak_seven.png", streak_three: "web/icons/places/deed_streak_three.png", ten_errands: "web/icons/places/deed_ten_errands.png", veteran_rank: "web/icons/places/deed_veteran_rank.png", virtuous: "web/icons/places/deed_virtuous.png", week_walker: "web/icons/places/deed_week_walker.png" };
  function deedIcon(key) { var src = DEED_ICONS[key]; if (!src) return null; var img = document.createElement("img"); img.src = src; img.alt = ""; img.className = "deed-icon"; img.width = 20; img.height = 20; return img; }
  function paintDeeds() {
    if (!deedsRoot) return;
    deedsRoot.replaceChildren();
    if (authOn === null && !session) { deedsRoot.append(el("p", "note", "Checking whether sign-in is open\u2026")); return; }
    if (!session) {
      deedsRoot.append(el("p", "", DEEDS_TEXT.sign_in || "Sign in to see your deeds"));
      if (authOn === false) { deedsRoot.append(el("p", "note", "Sign-in is not switched on yet.")); return; }
      const b = el("button", "chip on room-login", "Log in with Twitch"); b.type = "button"; b.addEventListener("click", login);
      deedsRoot.append(b, el("p", "note quiet", "This page never sees your Twitch password."));
      return;
    }
    const top = el("p", "mhline"); top.append(el("span", "mhlabel", "Signed in as "), el("b", "mhname", who()));
    deedsRoot.append(top);
    const h = myHeroRow();
    const card = el("div", "deeds-card");
    card.append(el("h3", "room-h", DEEDS_TEXT.title || "Deeds"));
    card.append(el("p", "note", DEEDS_TEXT.intro || "The town keeps a record of what you have done. Some deeds earn a title."));
    if (!h) {
      card.append(el("p", "note", DEEDS_TEXT.unpublished || "The record has not reported in yet."));
      deedsRoot.append(card);
      return;
    }
    // Title section — show current title if hero has one
    const heroTitle = h.title != null ? String(h.title) : null;
    const titleCard = el("div", "deeds-title-section");
    if (heroTitle) {
      titleCard.append(el("p", "deeds-title-line", (DEEDS_TEXT.title_line || "Title: {title}").replace("{title}", clean(heroTitle, 40))));
    } else {
      titleCard.append(el("p", "deeds-title-none note", DEEDS_TEXT.title_none || "No title chosen."));
    }
    card.append(titleCard);
    // Deeds list from hero snapshot
    const deedsList = h.deeds != null && Array.isArray(h.deeds) ? h.deeds : null;
    if (deedsList == null) {
      card.append(el("p", "note", DEEDS_TEXT.unpublished || "The record has not reported in yet."));
      deedsRoot.append(card);
      return;
    }
    const earnedDeeds = deedsList.filter(function(d) { return d && d.earned; });
    const lockedDeeds = deedsList.filter(function(d) { return d && !d.earned; });
    const total = deedsList.length;
    const earnedCount = earnedDeeds.length;
    { const nb = $("nDeeds"); if (nb) nb.textContent = earnedCount ? earnedCount : ""; }
    // Count line
    if (earnedCount > 0) {
      card.append(el("p", "deeds-count", (DEEDS_TEXT.count || "Deeds earned: {n} of {total}").replace("{n}", String(earnedCount)).replace("{total}", String(total))));
    } else {
      card.append(el("p", "deeds-count note", DEEDS_TEXT.count_none || "No deeds earned yet."));
    }
    // Filter buttons
    const filterRow = el("div", "deeds-filters");
    var deedFilter = "all";
    function paintDeedList() {
      var listWrap = card.querySelector(".deeds-list-wrap");
      if (listWrap) listWrap.remove();
      listWrap = el("div", "deeds-list-wrap");
      var showing = deedsList;
      if (deedFilter === "earned") showing = earnedDeeds;
      else if (deedFilter === "locked") showing = lockedDeeds;
      if (showing.length === 0) {
        listWrap.append(el("p", "note", deedFilter === "earned" ? (DEEDS_TEXT.count_none || "No deeds earned yet.") : (DEEDS_TEXT.recent_empty || "Nothing recent.")));
      } else {
        const ul = el("ul", "room-list deeds-list");
        showing.forEach(function(d) {
          if (!d) return;
          const name = d.name != null ? clean(String(d.name), 60) : "???";
          const isEarned = !!d.earned;
          const isHidden = !!d.hidden && !isEarned;
          const li = el("li", "deeds-row" + (isEarned ? " deed-earned" : " deed-locked"));
          li.setAttribute("aria-label", (DEEDS_TEXT.aria_deed || "{name}, {state}").replace("{name}", name).replace("{state}", isEarned ? (DEEDS_TEXT.earned || "Earned") : (DEEDS_TEXT.locked || "Not yet earned")));
          var dKey = isHidden ? "locked" : (function(){ var n = (d.name != null ? String(d.name) : "").toLowerCase().replace(/\bof\b|\bthe\b|\ba\b/g, "").replace(/[^a-z0-9]+/g, "_").replace(/^_|_$/g, ""); return DEED_ICONS[n] ? n : (isEarned ? "earned" : "locked"); })(); var dIc = deedIcon(dKey); if (dIc) li.append(dIc);
          if (isHidden) {
            li.append(el("span", "deed-name deed-hidden-name", DEEDS_TEXT.hidden || "A hidden deed. Keep walking."));
          } else {
            li.append(el("b", "deed-name", name));
            if (d.how && !isEarned) li.append(el("span", "deed-how note", " \u2014 " + clean(String(d.how), 80)));
            if (isEarned && d.earned_on) li.append(el("span", "deed-date note", " \u2014 " + (DEEDS_TEXT.earned_on || "Earned {date}").replace("{date}", clean(String(d.earned_on), 20))));
            if (!isEarned && d.total != null && d.n != null) {
              li.append(el("span", "deed-progress note", " (" + (DEEDS_TEXT.progress || "{n} of {total}").replace("{n}", String(d.n)).replace("{total}", String(d.total)) + ")"));
            }
          }
          const badge = el("span", "deed-badge tag", isEarned ? (DEEDS_TEXT.earned || "Earned") : (DEEDS_TEXT.locked || "Not yet earned"));
          li.append(badge);
          ul.append(li);
        });
        listWrap.append(ul);
      }
      card.append(listWrap);
    }
    function setFilter(f) {
      deedFilter = f;
      filterRow.querySelectorAll("button").forEach(function(btn) {
        btn.className = "chip" + (btn.dataset.filter === f ? " on" : "");
      });
      paintDeedList();
    }
    var btnAll = el("button", "chip on", DEEDS_TEXT.filter_all || "All"); btnAll.type = "button"; btnAll.dataset.filter = "all";
    btnAll.addEventListener("click", function() { setFilter("all"); });
    var btnEarned = el("button", "chip", DEEDS_TEXT.filter_earned || "Earned"); btnEarned.type = "button"; btnEarned.dataset.filter = "earned";
    btnEarned.addEventListener("click", function() { setFilter("earned"); });
    var btnLocked = el("button", "chip", DEEDS_TEXT.filter_locked || "Not yet earned"); btnLocked.type = "button"; btnLocked.dataset.filter = "locked";
    btnLocked.addEventListener("click", function() { setFilter("locked"); });
    filterRow.append(btnAll, btnEarned, btnLocked);
    card.append(filterRow);
    paintDeedList();
    // Recent deeds section
    const recentDeeds = earnedDeeds.filter(function(d) { return d && d.recent; });
    if (recentDeeds.length > 0) {
      const rCard = el("div", "deeds-recent");
      rCard.append(el("h4", "room-h", DEEDS_TEXT.recent || "Recent deeds"));
      const rul = el("ul", "room-list deeds-list");
      recentDeeds.slice(0, 5).forEach(function(d) {
        const li = el("li", "deeds-row deed-earned deed-recent-item");
        var rdKey = (function(){ var n = (d.name ? String(d.name) : "").toLowerCase().replace(/\bof\b|\bthe\b|\ba\b/g, "").replace(/[^a-z0-9]+/g, "_").replace(/^_|_$/g, ""); return DEED_ICONS[n] ? n : "earned"; })(); var rdIc = deedIcon(rdKey); if (rdIc) li.append(rdIc);
        li.append(el("b", "deed-name", clean(String(d.name || ""), 60)));
        if (d.earned_on) li.append(el("span", "deed-date note", " \u2014 " + (DEEDS_TEXT.earned_on || "Earned {date}").replace("{date}", clean(String(d.earned_on), 20))));
        rul.append(li);
      });
      rCard.append(rul);
      card.append(rCard);
    }
    deedsRoot.append(card);
  }

  // H109 (SV): init block moved here from ~line 8287 to fix
  // "Cannot access 'dailyRoot' before initialization" in paintDaily.
  // All panel const <x>Root declarations are above this point now.
  session = loadSession();
  paint();
  Promise.all([probeAuth(), finishLogin()]).then(() => { paint(); sync(); bridgeLogin(); });
  new MutationObserver(sync).observe($("room"), { attributes: true, attributeFilter: ["class"] });
  new MutationObserver(sync).observe($("bank"), { attributes: true, attributeFilter: ["class"] });
  if ($("daily")) new MutationObserver(sync).observe($("daily"), { attributes: true, attributeFilter: ["class"] });
  if ($("scout")) new MutationObserver(sync).observe($("scout"), { attributes: true, attributeFilter: ["class"] });
  if ($("craft")) new MutationObserver(sync).observe($("craft"), { attributes: true, attributeFilter: ["class"] });
  if ($("rally")) new MutationObserver(sync).observe($("rally"), { attributes: true, attributeFilter: ["class"] });
  if ($("notices")) new MutationObserver(sync).observe($("notices"), { attributes: true, attributeFilter: ["class"] });
  if ($("train")) new MutationObserver(sync).observe($("train"), { attributes: true, attributeFilter: ["class"] });
  if ($("bets")) new MutationObserver(sync).observe($("bets"), { attributes: true, attributeFilter: ["class"] });
  if ($("retreat")) new MutationObserver(sync).observe($("retreat"), { attributes: true, attributeFilter: ["class"] });
  if ($("errand")) new MutationObserver(sync).observe($("errand"), { attributes: true, attributeFilter: ["class"] });
  if ($("deeds")) new MutationObserver(sync).observe($("deeds"), { attributes: true, attributeFilter: ["class"] });
  if ($("bounty")) new MutationObserver(sync).observe($("bounty"), { attributes: true, attributeFilter: ["class"] });

})();
