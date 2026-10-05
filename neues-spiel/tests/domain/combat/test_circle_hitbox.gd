extends GutTest

# Portiert aus dem Rückgabetyp `{ x, y, radius }` von `getHitbox` (WizardSprite.ts, TheIdle) und der
# Kollisionskreise der Bosse und Geschosse; die Referenz hat dazu keinen Test. Ein Kreis aus Daten,
# kein Node: Treffer entscheidet die Domain (Regel 10).


func test_a_hitbox_keeps_its_center_and_radius() -> void:
	var hitbox := CircleHitbox.create(Vector2(10.0, 20.0), 18.0)

	assert_eq(hitbox.center, Vector2(10.0, 20.0))
	assert_eq(hitbox.radius, 18.0)


func test_two_hitboxes_are_independent() -> void:
	var first := CircleHitbox.create(Vector2(1.0, 2.0), 3.0)
	var second := CircleHitbox.create(Vector2(4.0, 5.0), 6.0)

	assert_eq(first.center, Vector2(1.0, 2.0))
	assert_eq(second.center, Vector2(4.0, 5.0))
	assert_eq(first.radius, 3.0)
	assert_eq(second.radius, 6.0)
