# TRAINING GROUND ICONS (System 17) - hubicons16.py

4 state icons at 128px for the train / train_lesson / train_graduate / train_skip hub actions.
Files: `assets/icons/training/` and `web/icons/training/` (identical copies), renders in `renders/art/hub16_icons/`.

| key | meaning | tier / wear | rarity rim |
|---|---|---|---|
| train_enrolled | recruit signed up | 1 - straw dummy, rope, wooden sword | common |
| train_lesson | lesson learned | 2 - iron-ringed painted target, steel practice blade | uncommon |
| train_graduated | passed out | 3 - gilt sword on stone, wax-sealed paper | rare |
| train_skipped | skipped the course | 1, worse than enrolled - dummy lies untouched in the dirt | common |

Wear tracks how far the recruit got. No figures, the thing itself.

## Checks
- every 256 render: opaque over 4 percent, border alpha under 0.02, subject span over 60 percent of frame; the 128 downsample re-checked the same way; subject-without-plinth over 5 percent.
- front / side / back (0/90/180) of all four rendered and LOOKED AT. First pass: the lesson target was a flat white slab (cylinder scale axes wrong), caught by eye, rebuilt; second pass reads as a target from the front.
- Back of the target is plain board - correct.

## Report
{"train_enrolled": {"name": "Training: Enrolled", "group": "training", "rarity": "common", "opaque": 0.219, "span": 0.641, "subject_frac": 0.097}, "train_lesson": {"name": "Training: Lesson Learned", "group": "training", "rarity": "uncommon", "opaque": 0.235, "span": 0.637, "subject_frac": 0.143}, "train_graduated": {"name": "Training: Graduated", "group": "training", "rarity": "rare", "opaque": 0.197, "span": 0.637, "subject_frac": 0.12}, "train_skipped": {"name": "Training: Skipped", "group": "training", "rarity": "common", "opaque": 0.158, "span": 0.637, "subject_frac": 0.075}}

## Wiring for the game build / hub (not done by art)
Hub training panel can map the action kind to `icons/training/<key>.png`: train -> train_enrolled, train_lesson -> train_lesson, train_graduate -> train_graduated, train_skip -> train_skipped.
