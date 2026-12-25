# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## The drawing board: rooms find each other, nothing floats, nothing a
## stranger sends can do harm, and what is drawn stands up when it is built.

var b: Blueprint


func before_each() -> void:
	b = Blueprint.new()
	b.load_plan(CastlePlan.fresh("test"))


func _put(kind: String, id: String, x: float, y: float) -> void:
	b.put(kind, id, Vector2(x, y))
	b.commit()


func _box(i: int) -> Rect2:
	return CastlePlan.box(b.doc["rooms"][i])


func test_rooms_stand_on_the_ground_and_share_walls() -> void:
	_put("room", "hall", 32.0, 6.0)
	assert_eq(_box(0).position.y, 0.0, "it came down")
	_put("room", "study", 36.5, 2.0)
	assert_almost_eq(_box(1).position.x, _box(0).end.x, 0.001, "next door")
	var walls: int = 0
	for p: Dictionary in PlanBuilder.build(b.doc)["parts"]:
		if p["style"] == "ashlar":
			walls += 1
	assert_eq(walls, 9, "three walls of three courses, not four")


func test_rooms_stack_and_the_roof_moves_up() -> void:
	_put("room", "hall", 32.0, 1.0)
	_put("room", "study", 32.3, 5.0)
	assert_eq(_box(1).position.x, _box(0).position.x, "wall on wall")
	assert_almost_eq(_box(1).position.y, _box(0).end.y + CastlePlan.SLAB, 0.001)
	var roofs: Array = _roofs()
	assert_eq(roofs.size(), 1, "one roof, on top")
	assert_gt(float(roofs[0]["pos"][1]), _box(1).end.y)


func _roofs() -> Array:
	return (PlanBuilder.build(b.doc)["parts"] as Array).filter(
		func(p: Dictionary) -> bool: return p["style"] in ["roof", "spire", "thatch"]
	)


func test_neighbours_share_a_roof() -> void:
	_put("room", "hall", 32.0, 1.0)
	_put("room", "hall", 36.4, 1.0)
	assert_eq(_roofs().size(), 1)
	b.choose({"kind": "room", "i": 1})
	b.set_field("top", "spire")
	assert_eq(_roofs().size(), 2, "one of them wants to be taller")


func test_a_room_takes_everything_along() -> void:
	_put("room", "hall", 32.0, 1.0)
	_put("room", "study", 32.0, 5.0)
	_put("person", "odo", 32.0, 4.5)
	_put("piece", "barrel", 31.4, 1.0)
	var was: Vector2 = Units.vec2(b.doc["people"][0]["at"])
	assert_almost_eq(was.y, _box(1).position.y, 0.01, "upstairs")
	b.choose({"kind": "room", "i": 0})
	b.drag(Vector2(6.0, 0.0))
	b.commit()
	assert_almost_eq(_box(1).position.x, _box(0).position.x, 0.001)
	assert_almost_eq(float(b.doc["people"][0]["at"][0]) - was.x, 6.0, 0.05)
	assert_gt(float(b.doc["pieces"][0]["at"][0]), 36.0)


func test_what_loses_its_floor_comes_down() -> void:
	_put("room", "hall", 32.0, 1.0)
	_put("room", "study", 32.0, 5.0)
	_put("person", "odo", 32.0, 4.5)
	b.choose({"kind": "room", "i": 0})
	b.remove()
	assert_eq(_box(0).position.y, 0.0)
	assert_almost_eq(float(b.doc["people"][0]["at"][1]), 0.0, 0.01)
	b.undo()
	assert_eq((b.doc["rooms"] as Array).size(), 2)
	assert_gt(_box(1).position.y, 2.0)
	b.redo()
	assert_eq((b.doc["rooms"] as Array).size(), 1)


func test_a_wall_moves_all_the_way_up() -> void:
	_put("room", "hall", 32.0, 1.0)
	_put("room", "hall", 36.4, 1.0)
	_put("room", "study", 32.0, 5.0)
	b.choose({"kind": "room", "i": 0})
	b.stretch("right", Vector2(_box(0).end.x + 1.0, 1.0))
	b.commit()
	assert_almost_eq(_box(1).position.x, _box(0).end.x, 0.001, "still neighbours")
	assert_almost_eq(_box(2).end.x, _box(0).end.x, 0.001, "still one above the other")
	b.choose({"kind": "room", "i": 0})
	b.stretch("top", Vector2(0.0, 4.0))
	b.commit()
	assert_almost_eq(_box(1).size.y, 4.0, 0.001, "a row is equally high")
	assert_almost_eq(_box(2).position.y, 4.0 + CastlePlan.SLAB, 0.001)


func test_a_slope_gets_a_footing() -> void:
	_put("room", "hall", 32.0, 1.0)
	b.use_site("hill")
	assert_almost_eq(_box(0).position.y, 4.0, 0.01, "it went up with the hill")
	b.choose({"kind": "room", "i": 0})
	b.drag(Vector2(5.0, 0.0))
	b.commit()
	var c: Dictionary = PlanBuilder.build(b.doc)
	assert_true((c["parts"] as Array).any(func(p: Dictionary) -> bool: return p.has("static")))


func test_a_moat_has_water_in_it() -> void:
	_put("room", "hall", 34.0, 1.0)
	b.use_site("moat")
	var c := CastleData.parse(PlanBuilder.build(b.doc))
	assert_eq(c.water.size(), 1)
	assert_lt(float(c.water[0]["x1"]), _box(0).position.x)
	assert_lt(float(c.water[0]["y"]), 0.0)


func test_lamps_hang_from_ceilings() -> void:
	_put("room", "hall", 32.0, 1.0)
	_put("piece", "chandelier", 32.0, 2.0)
	var c: Dictionary = PlanBuilder.build(b.doc)
	assert_eq((c["links"] as Array).size(), 1)
	assert_eq(c["links"][0]["a"], "s0")
	assert_eq(b.faults().size(), 1, "only that there is nobody in it")
	_put("piece", "bell", 45.0, 3.0)
	assert_eq(b.faults().size(), 2, "and that a bell wants something to hang from")


func test_faults_name_the_culprits() -> void:
	assert_true(bool(b.faults()[0]["stop"]), "nobody at home")
	_put("person", "odo", 30.0, 1.0)
	assert_eq(b.faults(), [] as Array[Dictionary])
	_put("piece", "crate", 34.0, 0.4)
	b.doc["pieces"].append((b.doc["pieces"][0] as Dictionary).duplicate(true))
	var f: Array[Dictionary] = b.faults()
	assert_eq(f.size(), 1)
	assert_eq((f[0]["els"] as Array).size(), 2)
	assert_false(bool(f[0]["stop"]))


func test_editing_forgets_the_par_but_words_do_not() -> void:
	_put("person", "odo", 30.0, 1.0)
	b.doc["par"] = CastlePlan.par_from(4)
	b.set_plan("name", "Somewhere Else")
	assert_true(b.doc.has("par"))
	_put("piece", "keg", 34.0, 0.4)
	assert_false(b.doc.has("par"))


func test_codes_bring_back_the_same_castle() -> void:
	var p: Dictionary = CastlePlan.example("x")
	p["name"] = "Schloß Über-Ärger"
	p["lines"] = ["He built it out of spite.", "And brick."]
	p["wind"] = -3.5
	p["par"] = CastlePlan.par_from(4)
	p["pieces"].append(
		{"kind": "beam", "at": [40.0, 3.0], "size": [3.0, 0.3], "rot": 30.0, "nailed": true}
	)
	p = CastlePlan.clean(p)
	var code: String = PlanCode.encode(p)
	assert_lt(code.length(), 700, "short enough for a message")
	var back: Dictionary = PlanCode.decode(code)
	assert_eq(str(back["error"]), "")
	var q: Dictionary = back["plan"]
	q["id"] = p["id"]
	assert_eq(JSON.stringify(q), JSON.stringify(p))


func test_damaged_codes_are_refused() -> void:
	var code: String = PlanCode.encode(CastlePlan.example("x"))
	for bad: String in [
		"",
		"SF2",
		"SF2.a.b",
		code.left(-3),
		code.replace("SF2", "SF9"),
		code.insert(20, "A"),
		"SR1.x.y.z"
	]:
		assert_ne(str(PlanCode.decode(bad)["error"]), "", bad.left(20))


## Whatever a stranger puts into a plan, what comes out of `clean` can be
## built, and is of a size this computer survives.
func test_nothing_strange_gets_through() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var odd: Array = [
		null,
		-1,
		1e30,
		NAN,
		INF,
		"",
		"../../etc/passwd",
		[],
		{},
		[1],
		[NAN, 1e9],
		true,
		"wood",
		[[1, 2], [3]],
		"\u202Eevil"
	]
	for round: int in 300:
		var p: Dictionary = CastlePlan.example("x")
		for k: int in 6:
			var where: Variant = p
			while true:
				var keys: Array = (
					(where as Dictionary).keys()
					if where is Dictionary
					else range((where as Array).size())
				)
				if keys.is_empty():
					break
				var key: Variant = keys[rng.randi() % keys.size()]
				if (where[key] is Dictionary or where[key] is Array) and rng.randf() < 0.75:
					where = where[key]
					continue
				if not key in ["format", "version"]:
					where[key] = odd[rng.randi() % odd.size()]
				break
		var c: Dictionary = CastlePlan.clean(p)
		assert_false(c.is_empty())
		var data := CastleData.parse(PlanBuilder.build(c))
		for part: Dictionary in data.parts:
			var at: Vector2 = part["pos"]
			var s: Vector2 = part["size"]
			if not (
				at.is_finite()
				and s.is_finite()
				and s.x > 0.05
				and s.y > 0.05
				and at.length() < 200.0
			):
				fail_test("round %d: %s" % [round, part])
				return
		assert_eq(JSON.stringify(CastlePlan.clean(c)), JSON.stringify(c), "clean stays clean")


func test_everything_in_the_catalogue_exists() -> void:
	for e: Dictionary in Catalogue.list("pieces") + Catalogue.list("walls"):
		assert_true(Data.materials.has(e["material"]), str(e["id"]))
	for what: Array in [["pieces", "piece"], ["rooms", "room"], ["walls", "wall"], ["tops", "top"]]:
		for e: Dictionary in Catalogue.list(what[0]):
			var pic: String = "res://art/icons/build/%s-%s.webp" % [what[1], e["id"]]
			assert_true(ResourceLoader.exists(pic), pic)
	for e: Dictionary in Catalogue.list("people"):
		assert_true(ResourceLoader.exists("res://art/icons/%s.webp" % e["id"]), str(e["id"]))
	for e: Dictionary in Catalogue.list("roles"):
		assert_true(ActorView.ROLES.has(e["id"]) or e["id"] == "sleep", str(e["id"]))
	for e: Dictionary in Catalogue.list("skies"):
		assert_true(FileAccess.file_exists("res://data/looks/%s.json" % e["id"]), str(e["id"]))
	# Everybody who was in the way during the campaign may be invited again.
	for id: String in Campaign.order():
		for a: Dictionary in CastleData.load_file("res://data/castles/%s.json" % id).actors:
			if a["kind"] == "royal" and a["look"] != "knight":
				assert_eq(
					str(Catalogue.find("people", str(a["look"])).get("name", "")), str(a["name"])
				)


func test_classic_castles_open_on_the_new_board() -> void:
	var lv: Dictionary = Data.load_level("greenmantle-06").source
	var back: Dictionary = PlanCode.decode(ShareCode.encode(lv))
	assert_eq(str(back["error"]), "")
	assert_true(bool(back["old"]))
	var p: Dictionary = back["plan"]
	assert_eq((p["pieces"] as Array).size(), (lv["blocks"] as Array).size())
	assert_eq((p["people"] as Array).size(), (lv["enemies"] as Array).size())
	assert_true(CastleData.parse(PlanBuilder.build(p)).is_valid())


func test_the_shelf_keeps_castles() -> void:
	Shelf.root = "user://test_shelf"
	var p: Dictionary = CastlePlan.clean(CastlePlan.example(Shelf.new_id()))
	assert_true(Shelf.save(p))
	DirAccess.make_dir_recursive_absolute(Shelf.old_folder())
	Shelf.write(Shelf.old_folder().path_join("old.json"), Data.load_level("greenmantle-02").source)
	var all: Array[Dictionary] = Shelf.list()
	assert_eq(all.size(), 2)
	var back: Dictionary = Shelf.read(Shelf.path_of(str(p["id"])))["plan"]
	assert_eq(JSON.stringify(back), JSON.stringify(p))
	for e: Dictionary in all:
		Shelf.throw_away(str(e["path"]))
	assert_eq(Shelf.list().size(), 0)
	DirAccess.remove_absolute(Shelf.old_folder())
	DirAccess.remove_absolute(Shelf.folder())
	Shelf.root = ""


## Different tops side by side meet over the wall between them.
func test_roofs_keep_to_their_own_side() -> void:
	_put("person", "odo", 25.0, 1.0)
	for x: float in [30.0, 34.4, 38.8]:
		_put("room", "hall", x, 1.0)
	for tops: Array in [
		["spire", "battlements", "slate"], ["thatch", "slate", "spire"], ["flat", "spire", "flat"]
	]:
		for i: int in 3:
			b.doc["rooms"][i]["top"] = tops[i]
		assert_eq(b.faults(), [] as Array[Dictionary], str(tops))
