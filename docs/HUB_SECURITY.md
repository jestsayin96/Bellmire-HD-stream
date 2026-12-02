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

## Previous builds

- H100: el() 871, innerHTML 17, eval 0, Function 0. CSP unchanged.
  Text dicts (C-338 + C-339) — LORE_FROZEN, never snapshot.
