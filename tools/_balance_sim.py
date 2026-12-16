#!/usr/bin/env python3
"""30-day gold model (brief D4). A Monte Carlo of viewers' purses using the game's own constants; it does NOT run
the game, so treat it as a shape check, not a measurement. Behaviour assumptions are listed in ASSUME below.

    python tools/_balance_sim.py > docs/BALANCE_SIM.md
"""
import random, statistics

# ---- constants copied from the scripts (roster.gd, errand.gd, dice_table.gd, bank.gd, daily.gd, delve.gd)
START_GOLD = 50
WEAPON_COST = [0, 60, 160, 420, 1100]
ARMOUR_COST = [0, 50, 150, 400, 1000]
POTION, OIL, ROOM = 35, 12, 25
ERRAND_PAY = (10, 20)
DICE_WIN_AT, DICE_MIN, DICE_MAX = 8, 5, 100
P_DICE_WIN = sum(1 for a in range(1, 7) for b in range(1, 7) if a + b >= DICE_WIN_AT) / 36.0
INTEREST, INTEREST_CAP = 0.01, 500
CHECKIN = [(5, 15), (15, 40), (50, 150)]
TAX = 0.10

ASSUME = {
    "stream days per month": 20, "hours streamed": 4, "chance a viewer turns up": 0.5,
    "errands per visit": (1, 8), "delves per visit": (0, 3), "party size": 4, "floors per delve": "3 + 2 per gear tier",
    "monster kills per floor (split)": 4, "chance of a hoard per floor": 0.25, "potions bought per delve": 1,
    "death per delve": 0.12, "dice throws per visit": (0, 4), "Exchange trades per viewer per week": 1,
    "banks what exceeds": 200,
}


def run(n, seed=1, days=30):
    r = random.Random(seed)
    v = [{"g": START_GOLD, "bank": 0, "w": 1, "a": 1, "streak": 0, "keen": r.uniform(0.4, 1.6)} for _ in range(n)]
    flow = {}
    def f(k, x):
        flow[k] = flow.get(k, 0) + x
    stream_days = set(r.sample(range(days), round(days * ASSUME["stream days per month"] / 30)))
    for day in range(days):
        for h in v:
            if h["bank"] > 0:
                e = min(int(h["bank"] * INTEREST), INTEREST_CAP)
                h["bank"] += e
                f("in: bank interest", e)
            if day not in stream_days or r.random() > min(1.0, ASSUME["chance a viewer turns up"] * h["keen"]):
                h["streak"] = 0
                continue
            h["streak"] += 1
            tier = 0 if h["streak"] < 4 else 1 if h["streak"] < 14 else 2
            if r.random() < 0.4:
                g = r.randint(*CHECKIN[tier]); h["g"] += g; f("in: check-in", g)
            for _ in range(r.randint(*ASSUME["errands per visit"])):
                g = r.choice(ERRAND_PAY); h["g"] += g; f("in: errands", g)
            for _ in range(r.randint(*ASSUME["delves per visit"])):
                if h["g"] >= POTION:
                    h["g"] -= POTION; f("out: potions", POTION)
                if h["g"] >= OIL and r.random() < 0.5:
                    h["g"] -= OIL; f("out: oil", OIL)
                floors = 3 + 2 * (h["w"] + h["a"] - 2)
                got = 0
                for fl in range(1, floors + 1):
                    got += int(4 * (3 + fl) / ASSUME["party size"])                       # kills: 3 + floor each
                    if r.random() < ASSUME["chance of a hoard per floor"]:
                        got += int(fl * 11 / ASSUME["party size"])                        # hoard: floor x 11, split
                if r.random() < ASSUME["death per delve"]:
                    f("out: lost on death (bag not reclaimed)", h["g"] // 2); h["g"] -= h["g"] // 2
                else:
                    h["g"] += got; f("in: delve loot", got)
                    cost = int(floors * 1.5)                                              # mending worn gear
                    cost = min(cost, h["g"]); h["g"] -= cost; f("out: repair", cost)
            for _ in range(r.randint(*ASSUME["dice throws per visit"])):
                stake = min(DICE_MAX, max(DICE_MIN, h["g"] // 20))
                if h["g"] < stake:
                    break
                if r.random() < P_DICE_WIN:
                    h["g"] += stake; f("in: dice winnings", stake)
                else:
                    h["g"] -= stake; f("out: dice losses", stake)
            for slot, table in (("w", WEAPON_COST), ("a", ARMOUR_COST)):
                nxt = h[slot] + 1
                if nxt < len(table) and h["g"] + h["bank"] >= table[nxt] * 1.15:
                    take = max(0, table[nxt] - h["g"]); h["bank"] -= take; h["g"] += take
                    h["g"] -= table[nxt]; h[slot] = nxt; f("out: gear", table[nxt])
            if r.random() < ASSUME["Exchange trades per viewer per week"] / 4.0 and h["g"] >= 40:
                price = r.randint(20, max(21, min(300, h["g"])))
                tax = max(1, int(price * TAX))
                h["g"] -= price
                r.choice(v)["bank"] += price - tax
                f("out: Exchange tax", tax)
            if h["g"] >= ROOM and r.random() < 0.15:
                h["g"] -= ROOM; f("out: inn", ROOM)
            if h["g"] > ASSUME["banks what exceeds"]:
                h["bank"] += h["g"] - 200; h["g"] = 200
    return v, flow


def main():
    print("# 30-day balance model (brief D4)\n")
    print("`python tools/_balance_sim.py`. A model using the game's constants, not a run of the game.\n")
    print("Assumptions: " + "; ".join("%s = %s" % (k, x) for k, x in ASSUME.items()) + ".\n")
    for n in (10, 50, 200):
        v, flow = run(n)
        worth = sorted(h["g"] + h["bank"] for h in v)
        inn = sum(x for k, x in flow.items() if k.startswith("in"))
        out = sum(x for k, x in flow.items() if k.startswith("out"))
        maxed = sum(1 for h in v if h["w"] == 4 and h["a"] == 4)
        print("## %d viewers\n" % n)
        print("Gold in %d, out %d (sinks take %.0f%%). Purse + bank after 30 days: median %d, top %d, bottom %d. "
              "%d of %d own the best forged gear.\n" % (inn, out, 100.0 * out / max(1, inn), statistics.median(worth),
                                                        worth[-1], worth[0], maxed, n))
        print("| flow | gold | per viewer |\n|---|---|---|")
        for k, x in sorted(flow.items(), key=lambda kv: (-kv[0].startswith("in"), -kv[1])):
            print("| %s | %d | %d |" % (k, x, x // n))
        print()


if __name__ == "__main__":
    main()
