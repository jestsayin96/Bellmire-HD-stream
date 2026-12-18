extends RefCounted
## B1: a hero's familiar. One small animal that trots at the hero's heel through the town. The viewer picks the kind and
## names it (!pet, or the hub: My Hero > My Room > More > group Familiar); it is stored on the hero as
## hero["familiar"] = {"kind": "fox", "name": "Biscuit"}. The body is an Animal (scripts/animal.gd) with pet_of set.
## kind -> the key in Town.ANIMALS
const KINDS := {"corgi": "Corgi", "pug": "Pug", "fox": "Fox", "cat": "Cat", "duck": "Duck", "hen": "Hen", "pig": "Pig", "shiba": "Shiba",
		"penguin": "Penguin", "lamb": "Lamb", "husky": "HuskyPup", "fawn": "Fawn", "polarcub": "PolarCub", "drake": "Drake"}
## adopted at the Menagerie (bits or points), never picked for free
const ADOPTED := ["penguin", "lamb", "husky", "fawn", "polarcub", "drake"]
## how much bigger than the yard animal a familiar is drawn, so it reads beside a person (the yard pug is 14 cm)
const SIZE := {"corgi": 1.0, "pug": 1.7, "fox": 1.25, "cat": 1.4, "duck": 0.9, "hen": 1.4, "pig": 0.75, "shiba": 1.0}
## the corgi and the duck models have their origin mid-body: lifted this far so their feet are on the ground
const LIFT := {"corgi": 0.42, "duck": 0.46}
const BLURB := {
	"corgi": "short legs, big opinions", "pug": "snores through every fight", "fox": "sly, and never far",
	"cat": "goes where it likes, which is beside you", "duck": "waddles loyally", "hen": "a loud little guard",
	"pig": "follows anyone who carries food", "shiba": "proud, quick, a little aloof",
}
const NAMES := ["Biscuit", "Pip", "Moss", "Tansy", "Bramble", "Nutmeg", "Dusty", "Clover", "Pickle", "Sorrel", "Wick", "Juniper"]

static func kinds_line() -> String:
	return ", ".join(KINDS.keys().filter(func(k): return not ADOPTED.has(k)))

static func pick_name(uid: String) -> String:
	return NAMES[hash(uid) % NAMES.size()]
