# Bank building icons t1-t3 (System 25, hub Bank panel)

The hub Bank panel is live but the bank had one generic icon (places/bank.png). The building ladder
(town_bank_t1/t2/t3.glb) was merged in TL-87 with no hub icons. buildingicons.py, run with --only bank,
now gives the same 64px + 128px tier icons every other town building has:

  assets/icons/buildings/bank_t1.png, bank_t2.png, bank_t3.png  (64px)
  assets/icons/buildings/bank_t1_128.png, bank_t2_128.png, bank_t3_128.png  (128px, desk distance)
  assets/icons/buildings/bank.png  (= t1 default)

Look: t1 timber-frame cottage under a pale plain roof; t2 red tile, stone footing, shutters;
t3 cut stone, iron fence, lit barred window, crates at the door. Wear tracks tier.
Checks: 3/3 renders opaque (>8% at 256px, >12% at 64/128), 64px and 128px border clear (0.0), readback matched.
Known soft spot: the t1 roof reads pale and flat at 64px (plain, not wrong); a roof-tint pass is optional.

HUB WIRING (not art's lane): web/icons/buildings/ does not exist - no building icons are mirrored
into web/icons yet. Whoever owns the hub copy step should add buildings/ (all types, incl. bank_t1-3).
