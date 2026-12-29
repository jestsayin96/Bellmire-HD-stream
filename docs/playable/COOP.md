# Playing together (prototype, 28 Dec)

One host, one guest (room for 3). Esc > Play together: Host shows a 7-letter code; the guest types it and joins.
By default it listens **on this PC only** (127.0.0.1). `JESTS_COOP_LAN=1` on the host lets the home network in;
Windows will ask about the firewall the first time. Nothing forwards a router port, and a code for an internet
address is refused.

## What is shared
| shared | not shared |
|---|---|
| seeing each other move and swing | the scar (solo; blocked while connected) |
| the creatures south of town: the host runs them | town folk, shops, quests (each game runs its own) |
| damage from both, and the creature's death; both are paid | heals or buffs on each other, chat |

Tested with two copies on this PC: joined at once, guest moved 99 m on the host's screen, 19 hits sent, 17 applied,
creature died on both.

## Weak points
- The host trusts the guest's position, damage (capped at 60% of a creature per blow, within 30 m) and hero sheet.
  Fine between friends; not fine for strangers.
- No heavy (ringed) blows at a guest yet. No reconnect. Never tried between two PCs or with a real second person.
- The guest needs the same game version and their own save.

## To put a server on the spare laptop (jestai)
1. A server mode with no player of its own: today the host is a player (`arena.gd` is built around one hero).
   Split creature thinking out of `arena.gd`, or run a host with an idle hero as a stop-gap.
2. A headless export or `Godot --headless --path <repo>` with `JESTS_PLAY=1 JESTS_COOP=host JESTS_COOP_LAN=1`
   (not tried: the town has never been run as a server, and headless still loads every mesh).
3. A save for each guest on the server, so progress belongs to the server and not the guest's file.
4. Server-side rolls for hits and damage.
5. Playing from outside the house needs either a port forwarded or a private network such as Tailscale.
   Both are Mr E's decision; neither is set up.
