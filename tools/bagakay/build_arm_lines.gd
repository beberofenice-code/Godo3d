extends SceneTree
## The black lines on an arm, laid onto it: assets/bagakay/arm_lines.res for the carpenter, one more for thinner arms, in
## the space of the bone. Run it again after tools/build_bagakay_people.py:
##   godot --headless --path . -s tools/bagakay/build_arm_lines.gd

const OUT := "res://assets/bagakay/arm_lines%s.res"
## The others need them in the church: scripts/bagakay/sick.gd.
const WHO := {"carpenter": "", "teacher": "_slim"}
const LINES := 6
const STEPS := 26
const ABOVE := 0.002
const ABOVE_CLOTH := 0.008


func _initialize() -> void:
	for who: String in WHO:
		_draw_on(who, OUT % WHO[who], 0.10 if who == "carpenter" else 0.16)
	quit()


## wide: how far from the bone the skin or a sleeve may be, in m.
func _draw_on(who: String, to: String, wide: float) -> void:
	var body: Node3D = load("res://assets/characters/bagakay/%s.glb" % who).instantiate()
	root.add_child(body)
	var bones: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	var shown: MeshInstance3D = body.find_children("*", "MeshInstance3D", true, false)[0]
	var bone := bones.find_bone("LeftLowerArm")
	# From the mesh as it was made into the space of the bone.
	var into := Transform3D()
	for i in shown.skin.get_bind_count():
		if shown.skin.get_bind_name(i) == "LeftLowerArm" or shown.skin.get_bind_bone(i) == bone:
			into = shown.skin.get_bind_pose(i)
	var faces := shown.mesh.get_faces()
	for i in faces.size():
		faces[i] = into * faces[i]
	var hand := bones.get_bone_rest(bones.find_bone("LeftHand")).origin
	var long := hand.length()
	var up := -hand / long
	var near := PackedVector3Array()
	for i in range(0, faces.size(), 3):
		var c := (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
		var t := (c - hand).dot(up)
		if t > -0.08 and t < long + 0.12 and (c - hand - up * t).length() < wide:
			near.append_array([faces[i], faces[i + 1], faces[i + 2]])
	print("%d triangles of the arm, %.2f m long" % [near.size() / 3, long])
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.BACK).normalized()
	var front := side.cross(up)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for line in LINES:
		var last := []
		for i in STEPS + 1:
			var t := i / float(STEPS)
			var a := line * TAU / LINES + 0.5 * sin(t * 9.0 + line * 2.1) + 0.2 * sin(t * 23.0 + line) + t * 0.7
			var out := side * cos(a) + front * sin(a)
			var axis := hand + up * (t * long * 0.97)
			var most := 0.0
			for k in range(0, near.size(), 3):
				var hit: Variant = Geometry3D.ray_intersects_triangle(axis, out, near[k], near[k + 1], near[k + 2])
				if hit != null:
					most = maxf(most, (hit - axis).length())
			if most == 0.0:
				last = []
				continue
			var now := [axis + out * (most + (ABOVE if wide < 0.12 else ABOVE_CLOTH)), out, up.cross(out).normalized(), t * 0.95 + 0.05 * (line % 3) * t]
			if last:
				for one: Array in [[last, -1.0], [last, 1.0], [now, 1.0], [last, -1.0], [now, 1.0], [now, -1.0]]:
					var p: Array = one[0]
					tool.set_normal(p[1])
					tool.set_tangent(Plane(p[2], 1.0))
					tool.set_uv(Vector2(one[1], p[3]))
					tool.add_vertex(p[0])
			last = now
	var made := tool.commit()
	print(made.get_aabb(), " ", error_string(ResourceSaver.save(made, to)))
