# Hub Security Audit — H101 (Bank panel, System 25)

## Invariants

1. **el()/textContent only** — every snapshot/viewer string reaches the DOM
   through createElement + textContent (the `el()` helper). Never innerHTML
   for any snapshot value.
2. **No snapshot field as URL/src/href/style** — snapshot data is never
   interpolated into URLs, src, href, selectors or inline styles.
3. **Strict CSP** — `default-src 'none'`; no `unsafe-inline`, no
   `unsafe-eval`. Minimum additions only.
4. **Honest states** — `?state=empty`, `?state=fail`, `?state=stale`,
   `?mock=chronicle`, `?mock=crowd`, `?open=1` all render correctly.

## Counts (H101)

| Metric              | Count | Notes                                              |
|---------------------|-------|----------------------------------------------------|
| `el()` uses         | 859   | All snapshot/viewer strings go through here         |
| `innerHTML`         | 18    | All page-owned strings; never snapshot data         |
| `eval()`            | 0     | None                                                |
| `new Function()`    | 0     | None                                                |
| CSP                 | Strict| `default-src 'none'` — unchanged                   |

## Bank panel (H101) security notes

- **paintBank()**: all DOM built with `el()`/textContent. No innerHTML.
- **BANK_TEXT**: sourced from `LORE_FROZEN.hub_bank_text` — page-owned,
  frozen at load, never from snapshot.
- **hero.bank_balance / hero.gold**: rendered via el()/textContent only.
- **bank_deposit / bank_withdraw amounts**: validated as `parseInt(v, 10)`,
  must be integer > 0 before `send()`. Sent as `args: { amount: n }` where
  n is a validated integer.
- **No new CSP origins** added.
- **No snapshot field used as URL, src, href, selector or style.**
- **Cache-bust**: style.css v37, app.js v47.

## Starter Kit panel (H123) security notes

- **paintStarter()**: all DOM built with `el()`/textContent. No innerHTML.
- **STARTER_TEXT**: sourced from `LORE_FROZEN.hub_starter_text` — page-owned,
  frozen at load, never from snapshot.
- **hero.weapon, hero.armour, hero.gold, hero.potions, hero.oil, hero.level,
  hero.delves, hero.kills, hero.quest**: all rendered via el()/textContent
  only. `clean()` applied to all name strings.
- **Icon paths**: all static string literals from `web/icons/starter/` whitelist.
  `s.icon` reads from a hardcoded `steps[]` array — never from snapshot data.
- **Recently enlisted**: iterates `last.payload.heroes`, renders each name
  through `clean()` + `el()`. Capped at 10 entries.
- **No new CSP origins** added.
- **No snapshot field used as URL, src, href, selector or style.**
- **No new innerHTML sites.**

## Hall Business panel (H129) security notes

- **paintShadowExtras()**: all DOM built with `el()`/textContent. No innerHTML.
- **SHADOW_EXTRAS_TEXT**: sourced from `LORE_FROZEN.hub_shadow_extras_text` — page-owned,
  frozen at load, never from snapshot.
- **hero.shadow_hall, hero.jailed, hero.shadow_duel_wins**: all rendered via
  el()/textContent only. `clean()` applied to numeric duel_wins via `String(+duelWins)`.
- **Icon paths**: all static string literals from `web/icons/shadow/` —
  `shadow_duel.png`, `shadow_steal.png`, `shadow_job.png`, `shadow_record.png`,
  `shadow_cells.png`, `shadow_job_smuggling.png`, `shadow_job_sabotage.png`,
  `shadow_job_extortion.png`, `shadow_job_forgery.png`. Never from snapshot data.
- **Job types**: iterated from hardcoded `jobTypes[]` array — keys and icon filenames
  are page-owned string literals, never from snapshot.
- **aria-label**: built from SHADOW_EXTRAS_TEXT (page-owned) + textKey lookup
  (page-owned key). Never snapshot data in attribute.
- **No new CSP origins** added.
- **No snapshot field used as URL, src, href, selector or style.**
- **No new innerHTML sites.**

## Previous builds

- H100: el() 871, innerHTML 17, eval 0, Function 0. CSP unchanged.
  Text dicts (C-338 + C-339) — LORE_FROZEN, never snapshot.
