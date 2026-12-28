class_name Looks
## How the player has dressed the survivors who belong to no story, Erol and Kent. A look is one number for each of PARTS:
## which of its colors. Kept in user://looks.cfg, and in co-op told to the others with the pick, see scripts/net/network.gd.

const PARTS: Array[String] = ["hair", "top", "legs", "shoes", "cap", "glasses"]
const NAMES: Array[String] = ["HAIR", "SHIRT", "PANTS", "SHOES", "CAP", "GLASSES"]
## Clear means he wears none.
const NONE := Color.TRANSPARENT
const COLORS: Dictionary[String, Array] = {
	"hair": [Color("1c1a1b"), Color("3a271c"), Color("6b4326"), Color("a5562c"), Color("d2b06a"), Color("8d9296"), Color("a3262a"), Color("2f5fa8")],
	"top": [Color("eceae3"), Color("24272b"), Color("7b838a"), Color("27405f"), Color("a32e28"), Color("3f6b45"), Color("c9962f"), Color("6a4a86")],
	"legs": [Color("a9b4bd"), Color("22252b"), Color("2b3950"), Color("46688c"), Color("a08a63"), Color("55603f"), Color("5a4232"), Color("dcdad3")],
	"shoes": [Color("e6e4dd"), Color("1f2124"), Color("a32e28"), Color("2f5fa8"), Color("7b838a"), Color("5a4232"), Color("c9962f"), Color("3f6b45")],
	"cap": [NONE, Color("24272b"), Color("eceae3"), Color("a32e28"), Color("27405f"), Color("3f6b45"), Color("c9962f"), Color("6a4a86")],
	"glasses": [NONE, Color("1f2124"), Color("eceae3"), Color("a32e28"), Color("2f5fa8"), Color("c9962f"), Color("8d9296"), Color("5a4232")],
}
## What they come in. Nobody else can be dressed.
const FIRST := {
	"erol": [0, 0, 2, 1, 0, 0],
	"kent": [0, 0, 0, 0, 0, 0],
}
## Which part each surface of the model belongs to.
const SURFACES := {"Hair": "hair", "Crown": "hair", "Top": "top", "Legs": "legs", "Shoes": "shoes", "Cap": "cap", "Glasses": "glasses"}

static var path := "user://looks.cfg"


static func can_dress(character_id: String) -> bool:
	return FIRST.has(character_id)


## Empty for whoever cannot be dressed.
static func of(character_id: String) -> Array:
	if not can_dress(character_id):
		return []
	var file := ConfigFile.new()
	file.load(path)
	return clean(character_id, file.get_value("looks", character_id, []))


static func keep(character_id: String, look: Array) -> Error:
	var file := ConfigFile.new()
	file.load(path)
	file.set_value("looks", character_id, clean(character_id, look))
	return file.save(path)


## Whatever a file or another phone says, this is a look that he can wear.
static func clean(character_id: String, look: Variant) -> Array:
	if not can_dress(character_id):
		return []
	var good: Array = FIRST[character_id].duplicate()
	if look is Array and look.size() == PARTS.size():
		for i in PARTS.size():
			if look[i] is int and look[i] >= 0 and look[i] < COLORS[PARTS[i]].size():
				good[i] = look[i]
	return good


static func color(look: Array, part: String) -> Color:
	return COLORS[part][look[PARTS.find(part)]]
