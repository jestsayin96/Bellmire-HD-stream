# The Menagerie (Phase C, 18 Dec)

`scripts/menagerie.gd`. Six open pens near the square (no building), each with its animal walking and "adopted by" signs.
![sheet](phase_c/sheet.png)

| pet | tier | how it is adopted |
|---|---|---|
| Penguin, Lamb | common | channel points: "Bellmire: Adopt a penguin" / "Adopt a lamb" (2,000; text = name) |
| Husky pup, Fawn | uncommon | Power-up "Bellmire: Adoption voucher (uncommon)", suggested 500 bits, text on |
| Polar bear cub | rare | Power-up "Bellmire: Adoption voucher (rare)", suggested 1,500 |
| Baby dragon | legendary | Power-up "Bellmire: Adoption voucher (legendary)", suggested 5,000 |

The viewer types the animal with the Power-up, or uses the voucher on the hub. Nothing is random. Adoptions are
numbered, one pet walks with the hero (change on the hub), and ownership is in the supporters file, so it survives the
reset. The eight free familiars (corgi, pug, fox, cat, duck, hen, pig, shiba) are unchanged.

Tested with faked events: 20 heroes with 20 adopted pets ran at the same frame rate as without (58 against 58 FPS).
Not tried against Twitch; the hub form was not clicked signed in. Pet outfits belong to Phase D.
