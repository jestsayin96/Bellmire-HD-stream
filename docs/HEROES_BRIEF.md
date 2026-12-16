NEW BRIEF: all characters become realistic (Mr E, Dec 16 2026, 01:55)
Heroes AND townsfolk AND NPCs move to the Universal Base Characters. The KayKit chibi set stays as fallback behind a flag.
Working rules as docs/MASTER_BRIEF.md: item by item in order; docs/HEROES_CHECKLIST.md (todo/done/needs-Mr-E, commit id, screenshot);
commit after each item; never push; one Godot instance; parse-check every script; tabs/4-space rules per file; do not touch app.js,
style.css, index.html or data/*.json; no Quaternius file committed without its licence in licenses/ plus a dated page copy;
Dragon stays out. Don't stop midway; stop only for Mr E's decisions. End with docs/HEROES_REPORT.md and a PushNotification.

1. KNIGHT TEST HERO, in plate, male and female, from the Universal base. Try in order: (a) free Ranger outfit as base layer;
   (b) own plate pieces (breastplate, pauldrons, bracers, greaves, helm) modelled in Blender over the Superhero body, weights
   copied from the body (Data Transfer), so they deform with UAL clips; (c) rigid CC0 props at bones (helm at Head, shield/sword
   at hand_l/hand_r) from the Grab3D basket zip Mr E downloaded (CC0 1.0 licence inside; Stuffin3D is AI-generated, 30k tris
   each: skip). Play Idle_Loop, Walk_Loop, Sword_Attack, Sword_Idle, Hit_Chest, Death01. Screenshots: front, side, mid-attack,
   at game camera height. Look for armour stretching, clipping or floating.
2. DECISION POINT: if the Knight deforms well, continue with own armour. If it looks bad, STOP this item and write in the
   checklist what failed, so Mr E can decide on Modular Character Outfits Source ($15-20). Buy nothing.
3. Other classes: Barbarian, Rogue, Ranger, Mage and every other class in roster.gd CLASSES. Outfit recolours and props (cloak,
   hood, staff, bow). UAL has no bow or two-handed-axe clip: use the closest, list gaps.
4. Re-attach weapons and gear to hand_r/hand_l with held rotation/position tuned per item (gear.gd equip(), held_rot,
   held_pos). Check every weapon, shield, staff, lantern.
5. Extend the Universal alias table (rig.gd) so every clip name heroes use resolves to a UAL clip. List any missing.
6. Heroes tellable apart at RTS camera (class colours, hat or cloak, readable name tags). Scale as villagers (125%).
7. One flag, UNIVERSAL_HEROES := false, next to UNIVERSAL_TOWNSFOLK. Both on and off must run without errors.
8. Frame rate: [PROF] with 5 realistic heroes plus the realistic crowd versus chibi.
9. Soak several minutes, log check, report: what Mr E must decide (flag flip, Outfits Source, weakest classes) and commits to push.
