# Build Progress

D-S276: morality + shadow hall foundation (System 44)
  - scripts/morality.gd: class Morality extends Node — score tracking
    (MIN -100 to MAX 100), alignment tiers (shadow/shady/neutral/good/virtuous),
    shadow hall join/leave, jail with severity-scaled duration.
  - town.gd: wired var morality: Morality, node setup after dropbag.
  - snapshot_pub.gd: _sheet() publishes morality, alignment, shadow_hall,
    jailed fields to hub profile.
  - Parse: 0 errors. Gate: clean headless.
