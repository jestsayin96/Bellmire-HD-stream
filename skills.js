// Skills (hub v120): every calling's abilities and paths, from data/abilities.js. Built with textContent only.
(function () {
  "use strict";
  const A = window.ABILITIES;
  const body = document.getElementById("skillsBody");
  const chips = document.getElementById("skillsChips");
  if (!A || !body || !chips) return;
  const ICON = { strike: "⚔", area: "✺", volley: "➶", ward: "⛨", haste: "⚡", heal: "✚", healall: "✚" };
  const cap = (s) => String(s || "").charAt(0).toUpperCase() + String(s || "").slice(1);
  const el = (tag, cls, text) => {
    const n = document.createElement(tag);
    if (cls) n.className = cls;
    if (text !== undefined) n.textContent = text;
    return n;
  };
  let picked = "";

  const hero = () => (typeof window.hubHero === "function" ? window.hubHero() : null);

  function row(list, icon, name, level, text, have, lv) {
    const li = el("li", "skill" + (lv === null ? "" : have ? " have" : " locked"));
    li.append(el("span", "skill-ico", icon));
    const d = el("div");
    d.append(el("strong", "", name), el("span", "skill-lv", "level " + level + (lv === null ? "" : have ? " · unlocked" : " · locked")));
    d.append(el("p", "", text));
    li.append(d);
    list.append(li);
  }

  function draw() {
    const h = hero();
    const mine = h && A.classes[String(h.class)] ? String(h.class) : "";
    if (!picked) picked = mine || "knight";
    chips.textContent = "";
    Object.keys(A.classes).forEach((c) => {
      const b = el("button", "chip" + (c === picked ? " on" : ""), cap(c) + (c === mine ? " (yours)" : ""));
      b.type = "button";
      b.setAttribute("aria-pressed", c === picked ? "true" : "false");
      b.addEventListener("click", () => { picked = c; draw(); });
      chips.append(b);
    });
    body.textContent = "";
    const c = A.classes[picked];
    const lv = mine === picked ? Number(h.level) || 1 : null;
    if (lv !== null) body.append(el("p", "note", "Your " + cap(picked) + " is level " + lv + ". Abilities ready themselves in a fight: the time shown is how long each rests after use."));
    body.append(el("h3", "", "Abilities"));
    const list = el("ul", "skills");
    c.actives.forEach((a) => row(list, ICON[a.kind] || "◆", a.name, a.level, a.text + " Rests " + a.cooldown + " s.", lv !== null && lv >= a.level, lv));
    if (c.passive && A.passives[c.passive]) row(list, "◇", A.passives[c.passive].name, 1, "Always on: " + A.passives[c.passive].text + ".", lv !== null, lv);
    Object.keys(c.unlocks).forEach((at) => {
      const p = A.passives[c.unlocks[at]];
      if (p) row(list, "◇", p.name, at, "Always on: " + p.text + ".", lv !== null && lv >= Number(at), lv);
    });
    body.append(list);
    if (c.signature) body.append(el("p", "", "Signature move, every fourth swing: " + c.signature + "."));
    if (c.spells.length) body.append(el("p", "", "Spells: " + Array.from(new Set(c.spells)).map(cap).join(", ") + "."));
    body.append(el("h3", "", "Paths (choose one, once, at level " + A.spec_levels[0] + ")"));
    const wrap = el("div", "paths");
    c.paths.forEach((p) => {
      const box = el("div", "path");
      box.append(el("h4", "", p.name + (lv !== null && h.spec_name === p.name ? " (yours)" : "")));
      const ul = el("ul", "skills");
      p.gifts.forEach((g, i) => {
        const q = A.passives[g];
        if (q) row(ul, "◇", q.name, A.spec_levels[i], q.text + ".", lv !== null && h.spec_name === p.name && lv >= A.spec_levels[i], lv);
      });
      box.append(ul);
      wrap.append(box);
    });
    body.append(wrap);
  }

  const cl = document.getElementById("creditsBody");
  (window.CREDITS || []).forEach((r) => {
    const li = el("li", "skill"), d = el("div");
    d.append(el("strong", "", r.pack), el("p", "", r.author + " · " + r.licence + " · " + r.url));
    li.append(d);
    if (cl) cl.append(li);
  });

  draw();
  document.getElementById("tab-skills").addEventListener("click", () => { picked = ""; draw(); });
})();
