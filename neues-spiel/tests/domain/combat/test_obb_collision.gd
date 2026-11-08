extends GutTest

# Portiert aus warlockHitbox.test.ts (TheIdle), circleIntersectsObb 3 Tests, dazu Zusätze
# (Drehrichtung der Box, beide Achsen, Radius des Kreises). Die Tests standen vorher in
# test_warlock_hitbox.gd; die Funktion ist unverändert von `WarlockHitbox` nach `ObbCollision`
# gezogen. Erwartete Werte von Hand gerechnet (siehe je Test).

const BOX_CENTER: Vector2 = Vector2(100.0, 100.0)


func _box(rotation_rad: float) -> ObbShape:
	return ObbShape.create(BOX_CENTER, rotation_rad, 5.0, 25.0)


func _circle(x: float, y: float, radius: float) -> CircleHitbox:
	return CircleHitbox.create(Vector2(x, y), radius)


func test_obb_hits_when_the_circle_center_is_inside_the_box() -> void:
	assert_true(ObbCollision.circle_intersects_obb(_circle(100.0, 100.0, 1.0), _box(0.0)))


func test_obb_misses_when_the_circle_is_well_outside_the_box_even_rotated() -> void:
	var rotated := _box(PI / 4.0)

	assert_false(ObbCollision.circle_intersects_obb(_circle(200.0, 200.0, 5.0), rotated))


func test_obb_hits_when_the_circle_just_touches_a_rotated_boxs_edge() -> void:
	# Box um 90° gedreht: Die Dickenachse zeigt nun entlang der Welt-Y-Achse, ein Punkt gerade über
	# der Mitte bei (halbe Dicke + Radius) berührt gerade.
	var rotated := _box(PI / 2.0)

	assert_true(ObbCollision.circle_intersects_obb(_circle(100.0, 100.0 - 5.0 - 3.0, 3.0), rotated))
	assert_false(
		ObbCollision.circle_intersects_obb(_circle(100.0, 100.0 - 5.0 - 3.1, 3.0), rotated)
	)


func test_a_box_turned_by_90_degrees_is_long_along_the_world_x_axis() -> void:
	# Die Längsachse (lokal y) zeigt dann nach -x: Das Rechteck reicht 25 nach links und rechts und
	# nur 5 nach oben und unten.
	var turned := _box(PI / 2.0)

	assert_true(ObbCollision.circle_intersects_obb(_circle(100.0 + 25.0 + 3.0, 100.0, 3.5), turned))
	assert_false(
		ObbCollision.circle_intersects_obb(_circle(100.0 + 25.0 + 3.0, 100.0, 2.5), turned)
	)
	assert_false(ObbCollision.circle_intersects_obb(_circle(100.0, 100.0 - 20.0, 1.0), turned))


func test_a_box_turned_by_30_degrees_hits_along_its_length_axis_and_not_mirrored() -> void:
	# Längsachse bei +30° ist (-sin 30°, cos 30°) = (-0,5; 0,866): Der Punkt 20 entlang dieser Achse
	# liegt bei (90; 117,3205) und in der Mitte der Box; sein Spiegelbild (110; 117,3205) hat die
	# lokalen Koordinaten (17,32; 10) und liegt 12,32 jenseits der halben Dicke 5.
	var turned := _box(deg_to_rad(30.0))

	assert_true(ObbCollision.circle_intersects_obb(_circle(90.0, 117.3205, 1.0), turned))
	assert_false(ObbCollision.circle_intersects_obb(_circle(110.0, 117.3205, 1.0), turned))


func test_the_end_of_a_turned_box_lies_25_along_its_length_axis() -> void:
	# Auf der Längsachse (-0,5; 0,866) bei +30° endet die Box nach 25: Der Punkt 28 entlang
	# (86; 124,2487) ist 3 vom Ende entfernt und trifft mit Radius 1 nicht, der Punkt 26 entlang
	# (87; 122,5167) ist 1 entfernt und trifft mit Radius 2.
	var turned := _box(deg_to_rad(30.0))

	assert_false(ObbCollision.circle_intersects_obb(_circle(86.0, 124.2487, 1.0), turned))
	assert_true(ObbCollision.circle_intersects_obb(_circle(87.0, 122.5167, 2.0), turned))


func test_the_thickness_axis_of_a_turned_box_follows_the_rotation() -> void:
	# 8 entlang der Dickenachse (cos 30°, sin 30°) = (106,9282; 104): lokal (8; 0), 3 jenseits der
	# halben Dicke 5. Ein Kreis mit Radius 3,5 erreicht die Kante, einer mit Radius 2,5 nicht.
	var turned := _box(deg_to_rad(30.0))

	assert_true(ObbCollision.circle_intersects_obb(_circle(106.9282, 104.0, 3.5), turned))
	assert_false(ObbCollision.circle_intersects_obb(_circle(106.9282, 104.0, 2.5), turned))
