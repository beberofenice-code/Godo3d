class_name BrianFight
extends CrabenPart
## Mission 9 of Craben, "Brian": he waits between the stores behind the kitchen. The freezer makes him slow, see
## scripts/craben/brian_boss.gd. His name tag opens the staff doors on the second floor.

const ORDERS := ["he_waits", "begin"]
const BRIAN := Vector3(-25.6, DOWN, -32.0)
const LOOKS := -0.6
const FREEZER := Vector3(-24.28, DOWN, -36.62)
const CRATE := Vector3(-28.3, DOWN + 0.92, -25.0)
const BADGE := "badge_brian"
const TAG_SAYS := "A name tag: \"BRIAN. HERE TO HELP.\" It opens the staff doors on the second floor."
const HARRY_SAYS := "Harry: \"He brought them their coffee, every night. He only wanted to be liked.\""
const FULL := "You cannot carry more bottles."
const SMELLS := "It is Brian. He sniffs at everything that falls."

enum Stage { WAIT, FIGHT, DONE }

var stage := Stage.WAIT
var brian: BrianBoss
var freezer := Freezer.new()

var _seen := false


func lay_out() -> void:
	freezer.name = "Freezer"
	freezer.position = FREEZER
	add_child(freezer)
	brian = preload("res://scenes/characters/brian_boss.tscn").instantiate()
	brian.name = "Boss"
	brian.player = player
	brian.freezer = freezer
	add_child(brian)
	brian.go_away()
	brian.died.connect(_on_died)
	freezer.was_shut.connect(brian.shut_in)
	use("bottle_crate", CRATE, 90.0, Vector3(0.7, 0.45, 0.6), "BottleCrate", _ask_crate, _take_bottle).alone = true
	_level.bullets(Vector3(-25.0, DOWN + 0.92, -25.1), 30.0, 6, "KitchenBullets")
	_level.bandage(Vector3(-26.4, DOWN + 0.92, -25.0), 0.0, "KitchenBandage1")
	_level.bandage(Vector3(-26.8, DOWN + 0.92, -25.15), 70.0, "KitchenBandage2")


func is_fighting() -> bool:
	return stage == Stage.FIGHT


func _ask_crate() -> String:
	return "Take a bottle"


func _take_bottle() -> void:
	if not player.fight.has_room() or player.fight.count("bottle") >= 3:
		player.hud.show_message(FULL)
		return
	player.fight.take("bottle", Arms.KINDS.bottle.left)
	Settings.buzz(30)


## He is there as soon as the hair is gone.
func _physics_process(_delta: float) -> void:
	if stage == Stage.WAIT:
		if brian.away and _level.is_hair_gone:
			SharedWorld.agree(self, "he_waits")
		elif not brian.away and not brian.waits or not brian.away and brian.state != Hunter.State.PATROL:
			SharedWorld.agree(self, "begin")
	elif stage == Stage.FIGHT and not _seen and brian.global_position.distance_to(player.global_position) < 9.0 and sees(brian.global_position):
		_seen = true
		player.hud.show_message(SMELLS)


func he_waits() -> void:
	if stage == Stage.WAIT and brian.away:
		SharedHunters.hand(brian, 1)
		brian.settle(BRIAN, LOOKS)


func begin() -> void:
	if stage == Stage.WAIT:
		stage = Stage.FIGHT
		brian.waits = false


func _on_died() -> void:
	stage = Stage.DONE
	_drop_tag()
	_level.checkpoint("the food stores")
	await pause(3.0)
	player.hud.show_subtitle(HARRY_SAYS)


func _drop_tag() -> void:
	if player.items.has(BADGE):
		return
	var tag := _level.thing(Pickup.new(), "name_tag", brian.beside(), randf_range(0.0, 360.0), Vector3(0.6, 0.35, 0.6), "NameTag") as Pickup
	tag.item = BADGE
	tag.prompt = "Take the name tag"
	tag.taken_message = TAG_SAYS
	tag.taken.connect(func() -> void: _level.checkpoint("the food stores"))
	Sounds.at(tag, "take_key", Vector3.ZERO, 2.0)


# ---------------------------------------------------------------- kept with the level

func save_state() -> Dictionary:
	var at := brian.global_position
	return {"stage": stage, "at": [at.x, at.y, at.z], "facing": brian.rotation.y, "freezer": freezer.is_open}


func load_state(state: Dictionary) -> void:
	if int(state.stage) != Stage.DONE:
		return
	stage = Stage.DONE
	brian.lie_there(Vector3(state.at[0], state.at[1], state.at[2]), state.facing)


## Once he has his things again.
func after_resume() -> void:
	if stage == Stage.DONE:
		_drop_tag()
