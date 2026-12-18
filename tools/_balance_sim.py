#!/usr/bin/env python3
"""Gold, XP and rank model, old rules against new (economy pass 18 Dec). It uses the game's constants but does not
run the game. Calibrated on the 18 Dec soak: a solo floor-1 delve paid 41 gold and 61 XP for 7 kills.

    python tools/_balance_sim.py > docs/BALANCE_SIM.md
"""
import random, statistics

WEAPON = [0, 60, 160, 420, 1100]
ARMOUR = [0, 50, 150, 400, 1000]
POTION, OIL, RESERVE = 35, 12, 36
KILLS_PER_FLOOR = 6            # solo (soak: 7 on a floor-1 delve)
KEEP, UPKEEP_RATE = 150, 0.30
PARTY = 4
CHECKIN = [(5, 15), (15, 40), (50, 150)]
LETTERS = [("S", 11500), ("A", 900), ("B", 520), ("C", 280), ("D", 120), ("E", 40), ("F", 0)]
TRIPS_H, ERRANDS_H, BEASTS_H = 5, 4, 1          # per ACTIVE hour (a trip with the walk each way is about 7 minutes)
DAYS, HOURS_DAY = 20, 4


def need(level):
    return 60 + level * 20 + level * level * 18


def need_old(level):
    return 100 + level * 60 + level * level * 12


class Hero:
    def __init__(self, r, style):
        self.style = style
        self.gold, self.level, self.xp, self.w, self.a = 50, 1, 0, 1, 1
        self.kills, self.deep, self.mb, self.lords = 0, 1, 0, 0
        self.total_xp = 0
        self.src_g, self.src_x, self.out = {}, {}, {}

    def inc(self, d, k, v):
        d[k] = d.get(k, 0) + v


def depth_for(h):
    return min(8, 1 + (h.level - 1) // 3 + max(0, h.w - 1))       # soak and roster: floors 1-3 at level 4


def paced(h, xp, win, new):
    if not new:
        return xp
    room = max(0, 380 + 12 * h.level - win[0])
    win[0] += xp
    full = min(xp, room)
    return full + -(-(xp - full) // 4)


def award(h, src, gold, xp, win, new):
    h.gold += gold
    h.inc(h.src_g, src, gold)
    got = paced(h, int(xp), win, new)
    h.xp += got
    h.total_xp += got
    h.inc(h.src_x, src, got)
    curve = need if new else need_old
    while h.xp >= curve(h.level):
        h.xp -= curve(h.level)
        h.level += 1


def lvl_factor(level, floor, new):
    return max(0.2, min(1.0, 1.0 - 0.15 * max(0, level - (2 * max(1, floor) + 3)))) if new else 1.0


def pay(h, what, cost):
    if h.gold >= cost:
        h.gold -= cost
        h.inc(h.out, what, cost)
        return True
    return False


def forge(h, tier):
    slot = "a" if h.a <= h.w else "w"
    table = ARMOUR if slot == "a" else WEAPON
    nxt = getattr(h, slot) + 1
    if nxt < len(table) and nxt <= tier and h.gold - table[nxt] >= RESERVE:
        pay(h, "forge", table[nxt])
        setattr(h, slot, nxt)


def upkeep(h, tier, new):
    if not new:
        return
    slot = "a" if h.a <= h.w else "w"
    table = ARMOUR if slot == "a" else WEAPON
    nxt = getattr(h, slot) + 1
    keep = KEEP
    if nxt < len(table) and nxt <= tier:
        keep = max(KEEP, table[nxt] + RESERVE)
    cost = int((h.gold - keep) * UPKEEP_RATE)
    if cost > 0:
        pay(h, "upkeep", cost)


def delve(h, r, win, new, tier, party):
    if h.style == "engaged":
        pay(h, "potions", POTION)
        if r.random() < 0.5:
            pay(h, "oil", OIL)
    elif h.style == "casual" and r.random() < 0.33:
        pay(h, "potions", POTION)
    top = depth_for(h)
    n = PARTY if party else 1
    for fl in range(1, top + 1):
        kills = KILLS_PER_FLOOR if not party else r.randint(3, 7)
        for _ in range(kills):
            g = 2 + fl // 2 if new else 3 + fl
            award(h, "delve kills", g, (6 + 2 * fl) * lvl_factor(h.level, fl, new), win, new)
        h.kills += kills
        cap = min(fl, 8) if new else fl
        if r.random() < 1.0 / n:                                    # the floor search: whoever searches keeps it
            award(h, "hoards and chests", int(cap * 11 * r.uniform(0.8, 1.35)), 0, win, new)
        if r.random() < 0.3 / n:
            award(h, "hoards and chests", cap * 9 + r.randint(4, 18), 0, win, new)
        award(h, "floor cleared", 0, fl * 5, win, new)
        if fl >= 3 and r.random() < 0.05:
            h.mb += 1
        if fl % 5 == 0 and r.random() < 0.15:
            h.lords += 1
    h.deep = max(h.deep, top)
    forge(h, tier)
    upkeep(h, tier, new)


def hour(h, r, new, tier):
    win = [0]
    for i in range(TRIPS_H):
        delve(h, r, win, new, tier, party=r.random() < 0.4)
    seen = {}
    for _ in range(ERRANDS_H):
        job = r.randrange(5)
        base = r.choice((6, 12) if new else (10, 20))
        k = seen.get(job, 0)
        seen[job] = k + 1
        g = max(1, round(base * [1, .75, .5, .35, .25][min(k, 4)])) if new else base
        award(h, "errands", g, 15 if new else 0, win, new)
        upkeep(h, tier, new)
    for _ in range(BEASTS_H):
        g = r.randint(2, 6)
        award(h, "beasts", g, g * lvl_factor(h.level, 1, new), win, new)
        h.kills += 1
    if h.style != "idle" and r.random() < (0.5 if h.style == "engaged" else 0.2):      # dice: 15 in 36 win double
        stake = min(100, max(5, h.gold // 20))
        if pay(h, "dice", stake) and r.random() < 15 / 36:
            award(h, "dice", stake * 2, 0, win, new)


def points(h):
    return h.deep * 12 + h.kills + h.mb * 15 + h.lords * 60 + (h.w + h.a) * 10


def month(n, new, seed=1, months=1):
    r = random.Random(seed)
    styles = ["idle"] * 4 + ["casual"] * 4 + ["engaged"] * 2
    out = []
    for i in range(n):
        h = Hero(r, styles[i % 10])
        keen = r.uniform(0.4, 1.6)
        for day in range(DAYS * months):
            tier = 1 if day < 10 else 2 if day < 30 else 3
            if r.random() > min(1.0, 0.5 * keen):
                continue
            if r.random() < 0.4:
                g = r.randint(*CHECKIN[min(2, day // 4)])
                award(h, "check-in", g, 0, [0], new)
            for _ in range(r.randint(1, HOURS_DAY)):
                hour(h, r, new, tier)
        out.append(h)
    return out


def hours_to(levels, new, runs=40):
    got = {L: [] for L in levels}
    for s in range(runs):
        r = random.Random(100 + s)
        h = Hero(r, "casual")
        hrs = 0
        want = list(levels)
        while want and hrs < 600:
            hour(h, r, new, 1 if hrs < 15 else 2 if hrs < 60 else 3)
            hrs += 1
            while want and h.level >= want[0]:
                got[want.pop(0)].append(hrs)
    return {L: statistics.median(v) if v else None for L, v in got.items()}


def rank_hours(new, runs=20):
    res = {k: [] for k, _ in LETTERS if k != "F"}
    for s in range(runs):
        r = random.Random(500 + s)
        h = Hero(r, "casual")
        want = [x for x in reversed(LETTERS) if x[0] != "F"]
        hrs = 0
        while want and hrs < 600:
            hour(h, r, new, 1 if hrs < 15 else 2 if hrs < 60 else 3)
            hrs += 1
            while want and points(h) >= want[0][1]:
                res[want.pop(0)[0]].append(hrs)
    return {k: statistics.median(v) if v else None for k, v in res.items()}


def main():
    print("# Economy model, old rules against new\n")
    print("`python tools/_balance_sim.py`. A model on the game's constants, not a run of the game. Assumptions per "
          "active hour: %d delves (40%% in a party of four), %d jobs, %d beast; 20 stream days a month, a viewer turns "
          "up half the time for 1 to 4 active hours. Viewers: 40%% never spend, 40%% spend a little, 20%% spend every "
          "trip.\n" % (TRIPS_H, ERRANDS_H, BEASTS_H))
    print("## Purses after one month\n\n| viewers | rules | median purse | idle | casual | engaged | share of income leaving | median level |\n|---|---|---|---|---|---|---|---|")
    for n in (10, 50, 200):
        for new in (False, True):
            v = month(n, new)
            inn = sum(sum(h.src_g.values()) for h in v)
            out = sum(sum(h.out.values()) for h in v)
            med = lambda st: statistics.median([h.gold for h in v if h.style == st])
            print("| %d | %s | %d | %d | %d | %d | %d%% | %d |" % (n, "new" if new else "old",
                  statistics.median(h.gold for h in v), med("idle"), med("casual"), med("engaged"),
                  round(100 * out / inn), statistics.median(h.level for h in v)))
    print("\n## Active hours to reach a level (target: 5 at about 3, 10 at about 15, 20 at about 60)\n")
    L = list(range(2, 11)) + [20, 30]
    a, b = hours_to(L, False), hours_to(L, True)
    print("| level | " + " | ".join(map(str, L)) + " |\n|" + "---|" * (len(L) + 1))
    print("| old | " + " | ".join(str(a[x]) for x in L) + " |")
    print("| new | " + " | ".join(str(b[x]) for x in L) + " |")
    print("\n## Active hours to each letter rank\n")
    a, b = rank_hours(False), rank_hours(True)
    keys = ["E", "D", "C", "B", "A", "S"]
    print("| rank | " + " | ".join(keys) + " |\n|" + "---|" * 7)
    print("| old | " + " | ".join(str(a[k]) for k in keys) + " |")
    print("| new | " + " | ".join(str(b[k]) for k in keys) + " |")
    print("\n## Per hero per active hour, by source (casual hero, first 40 hours)\n")
    for new in (False, True):
        r = random.Random(7)
        h = Hero(r, "casual")
        for i in range(40):
            hour(h, r, new, 1 if i < 15 else 2)
        print("| %s rules | gold/h | XP/h |\n|---|---|---|" % ("new" if new else "old"))
        for k in sorted(set(h.src_g) | set(h.src_x)):
            print("| %s | %d | %d |" % (k, h.src_g.get(k, 0) / 40, h.src_x.get(k, 0) / 40))
        print("| **total** | %d | %d |\n" % (sum(h.src_g.values()) / 40, h.total_xp / 40))
    print("## Deep party ceiling: gold per member from one delve, party of four, average\n")
    print("| floor reached | 5 | 10 | 15 | 20 |\n|---|---|---|---|---|")
    for new in (False, True):
        row = []
        for top in (5, 10, 15, 20):
            g = 0.0
            for fl in range(1, top + 1):
                cap = min(fl, 8) if new else fl
                g += 5 * (2 + fl // 2 if new else 3 + fl) + (cap * 11 * 1.05 + 0.3 * (cap * 9 + 11)) / 4
            row.append(int(g))
        print("| %s | %s |" % ("new" if new else "old", " | ".join(map(str, row))))


if __name__ == "__main__":
    main()
