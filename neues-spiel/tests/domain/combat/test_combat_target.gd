extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Seelenhirte, Abschnitt 6): ein Ziel des Feuerballs für einen
# Frame (Nummer, Kreis, Art).


func test_a_target_keeps_its_id_hitbox_and_kind() -> void:
	var hitbox := CircleHitbox.create(Vector2(100.0, 200.0), 30.0)

	var target := CombatTarget.create(7, hitbox, CombatTarget.Kind.ADD)

	assert_eq(target.target_id, 7)
	assert_same(target.hitbox, hitbox)
	assert_eq(target.kind, CombatTarget.Kind.ADD)
