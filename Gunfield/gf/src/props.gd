class_name Props
const L := [
	["Steel target", "@steel", 0., "metal"], ["Paper target", "@paper", 0., "wood"],
	["Oil barrel", "Barrel_01", 24., "metal"], ["Blue barrel", "Barrel_02", 24., "metal"], ["Old drum", "barrel_03", 20., "metal"],
	["Wooden crate", "wooden_crate_01", 22., "wood"], ["Slatted crate", "wooden_crate_02", 18., "wood"], ["Military crate", "wooden_military_crate", 26., "wood"], ["Old army crate", "old_military_crate", 24., "wood"], ["Ammo box", "ammo_box", 7., "metal"],
	["Road barrier", "concrete_road_barrier", 0., "stone"], ["Road barrier long", "concrete_road_barrier_02", 0., "stone"],
	["Tyre", "old_tyre", 9., "wood"], ["Red jerrycan", "metal_jerrycan", 5., "metal"], ["Green jerrycan", "metal_jerrycan_green", 5., "metal"], ["Plastic jerrycan", "plastic_jerrycan", 3., "wood"],
	["Plastic crate", "plastic_crate_01", 3., "wood"], ["Trash can", "metal_trash_can", 8., "metal"], ["Propane tank", "propane_tank", 16., "metal"], ["Generator", "portable_generator", 38., "metal"], ["Toolbox", "metal_toolbox", 7., "metal"],
	["Picnic table", "wooden_picnic_table", 45., "wood"], ["Table", "WoodenTable_01", 18., "wood"], ["Fancy chair", "WoodenChair_01", 6., "wood"], ["Plastic chair", "plastic_monobloc_chair_01", 3., "wood"], ["Bench", "painted_wooden_bench", 25., "wood"], ["Sofa", "sofa_02", 40., "wood"],
	["Cardboard box", "cardboard_box_01", 2., "wood"], ["Wine barrel", "wine_barrel_01", 38., "wood"], ["Barrels", "wooden_barrels_01", 40., "wood"], ["Bucket", "wooden_bucket_01", 3., "wood"], ["Watering can", "watering_can_metal_01", 2., "metal"], ["Boombox", "boombox", 4., "wood"],
	["Food cans", "russian_food_cans_01", .5, "metal"], ["Rusty can", "can_rusted", .3, "metal"], ["Tree stump", "tree_stump_01", 0., "wood"], ["Fallen trunk", "dead_tree_trunk", 0., "wood"], ["Rocks", "rock_moss_set_01", 0., "stone"],
	["Old bed", "old_bed_frame", 45., "metal"], ["Painted cabinet", "painted_wooden_cabinet", 50., "wood"], ["Old shelves", "painted_wooden_shelves", 25., "wood"], ["Bookshelf", "wooden_bookshelf_worn", 45., "wood"], ["Wooden drawer", "vintage_wooden_drawer_01", 40., "wood"], ["Electric stove", "electric_stove", 48., "metal"], ["Masonry heater", "scandinavian_masonry_heater", 0., "stone"], ["Old TV", "Television_01", 18., "wood"], ["Old table", "painted_wooden_table", 20., "wood"], ["Wooden chair", "painted_wooden_chair_01", 5., "wood"],
	["Oil lamp", "vintage_oil_lamp", 1.2, "metal"], ["Picture", "hanging_picture_frame_01", 1.5, "wood"], ["Pot", "pot_enamel_01", 2., "metal"], ["Ladder", "wooden_ladder", 14., "wood"], ["Fire pit", "stone_fire_pit", 0., "stone"],
	["Covered car", "covered_car", 0., "metal"], ["Wrecked sedan", "@car0", 0., "metal"], ["Wrecked car", "@car2", 0., "metal"], ["Rusty truck", "@truck", 0., "metal"], ["Van", "@van", 0., "metal"], ["Pirozhok", "@izh", 0., "metal"], ["Hay bale", "@hay", 0., "wood"], ["Army tent", "@tent", 0., "wood"], ["Watchtower", "@tower", 0., "wood"], ["Well", "@well", 0., "stone"], ["Log house", "@log2", 0., "wood"], ["Barn", "@barn", 0., "wood"],
]
const SPLIT := ["russian_food_cans_01", "wooden_barrels_01", "rock_moss_set_01"]
static var cache := {}

static func pieces(f: String) -> Array:
	if cache.has(f):
		return cache[f]
	var q: Node3D = load("res://a/ph/%s/%s.gltf" % [f, f]).instantiate()
	var out := []
	for m: MeshInstance3D in q.find_children("*", "MeshInstance3D", true, false):
		var x := Transform3D()
		var n: Node = m
		while n is Node3D:
			x = (n as Node3D).transform * x
			n = n.get_parent()
		out.append([m.mesh, x, m.mesh.create_convex_shape(true, true)])
	q.free()
	if f in SPLIT:
		out.sort_custom(func(a: Array, b: Array) -> bool: return a[0].get_aabb().get_volume() > b[0].get_aabb().get_volume())
		if f != "rock_moss_set_01":
			out = out.slice(0, 6)
	cache[f] = out
	return out

static func make(i: int) -> Array:
	var d: Array = L[i]
	if (d[1] as String).begins_with("@"):
		if d[1] in ["@steel", "@paper"]:
			return [target(d[1] == "@steel")]
		var sb := Town.solid(d[1].substr(1), d[3])
		var ab: AABB = (Town.parts(d[1].substr(1))[0][0] as Mesh).get_aabb()
		sb.set_meta("prop", d[0])
		sb.set_meta("half", .02)
		sb.set_meta("rad", Vector2(ab.size.x, ab.size.z).length() * .5)
		return [sb]
	var ps := pieces(d[1])
	var out := []
	var groups := []
	if d[1] in SPLIT:
		for p: Array in ps:
			groups.append([p])
	else:
		groups = [ps]
	for gr: Array in groups:
		var b: PhysicsBody3D = RigidBody3D.new() if d[2] > 0. else StaticBody3D.new()
		b.set_meta("mat", d[3])
		b.set_meta("prop", d[0])
		var box := AABB()
		var first := true
		for p: Array in gr:
			var bb: AABB = p[1] * (p[0] as Mesh).get_aabb()
			box = bb if first else box.merge(bb)
			first = false
		var c := box.get_center()
		for p: Array in gr:
			var m := MeshInstance3D.new()
			m.mesh = p[0]
			m.transform = p[1]
			m.position -= c
			b.add_child(m)
			var s := CollisionShape3D.new()
			s.shape = p[2]
			s.transform = m.transform
			b.add_child(s)
		b.set_meta("half", box.size.y * .5)
		b.set_meta("rad", Vector2(box.size.x, box.size.z).length() * .5)
		if b is RigidBody3D:
			b.mass = d[2]
			b.continuous_cd = d[2] < 8.
			b.linear_damp = .05
			b.angular_damp = .6
			var pm := PhysicsMaterial.new()
			pm.friction = .8
			pm.bounce = .08
			b.physics_material_override = pm
		out.append(b)
	return out

static func target(steel: bool) -> Node3D:
	var root := StaticBody3D.new()
	root.set_meta("mat", "wood")
	root.set_meta("prop", "target")
	root.set_meta("half", 0.)
	root.set_meta("rad", .5)
	var post := StandardMaterial3D.new()
	post.albedo_texture = load("res://a/ph/wooden_crate_01/textures/wooden_crate_01_diff_1k.jpg") if ResourceLoader.exists("res://a/ph/wooden_crate_01/textures/wooden_crate_01_diff_1k.jpg") else null
	post.uv1_triplanar = true
	post.roughness = .95
	for x: float in ([-.42, .42] if steel else [-.24, .24]):
		var bm := BoxMesh.new()
		bm.size = Vector3(.07, 1.75 if steel else 1.2, .07)
		bm.material = post
		add_box(root, bm, Vector3(x, bm.size.y * .5, 0))
	if steel:
		var bar := BoxMesh.new()
		bar.size = Vector3(1., .07, .07)
		bar.material = post
		add_box(root, bar, Vector3(0, 1.75, 0))
		var plate := RigidBody3D.new()
		plate.mass = 9.
		plate.set_meta("mat", "metal")
		plate.set_meta("gong", true)
		plate.angular_damp = .7
		var pm := CylinderMesh.new()
		pm.top_radius = .23
		pm.bottom_radius = .23
		pm.height = .014
		pm.radial_segments = 40
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(.62, .60, .56)
		sm.metallic = .55
		sm.roughness = .62
		pm.material = sm
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.rotation.x = PI / 2
		plate.add_child(mi)
		var c := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = .23
		cy.height = .02
		c.shape = cy
		c.rotation.x = PI / 2
		plate.add_child(c)
		plate.position = Vector3(0, 1.3, 0)
		root.add_child(plate)
		for x: float in [-.12, .12]:
			var ch := CylinderMesh.new()
			ch.top_radius = .004
			ch.bottom_radius = .004
			ch.height = .27
			var cm := MeshInstance3D.new()
			cm.mesh = ch
			cm.material_override = sm
			cm.position = Vector3(x, .3, 0)
			plate.add_child(cm)
		var j := HingeJoint3D.new()
		j.position = Vector3(0, 1.72, 0)
		j.rotation.y = PI / 2
		root.add_child(j)
		plate.name = "plate"
		j.node_a = NodePath("..")
		j.node_b = NodePath("../plate")
	else:
		var sheet := BoxMesh.new()
		sheet.size = Vector3(.56, .86, .012)
		var mm := StandardMaterial3D.new()
		mm.albedo_texture = paper()
		mm.roughness = 1.
		mm.uv1_scale = Vector3(3, 2, 1)
		sheet.material = mm
		add_box(root, sheet, Vector3(0, 1.32, .042))
	return root

static func paper() -> ImageTexture:
	var im := Image.create(384, 384, true, Image.FORMAT_RGB8)
	for y in 384:
		for x in 384:
			var u := (x / 384. - .5) * .56
			var v := (.5 - y / 384.) * .86
			var c := Color(.80, .74, .60)
			var body := absf(u) < .2 and v < .16 and v > -.40 or absf(u) < .075 and v >= .16 and v < .34 or Vector2(u, v - .12).length() < .2 and v < .16
			if body:
				c = Color(.10, .10, .10)
				var r := Vector2(u, v + .06).length()
				for k: float in [.05, .1, .15]:
					if absf(r - k) < .002:
						c = Color(.75, .72, .62)
				if r < .012:
					c = Color(.75, .72, .62)
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

static func add_box(root: Node3D, m: BoxMesh, p: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = p
	root.add_child(mi)
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = m.size
	c.shape = b
	c.position = p
	root.add_child(c)
