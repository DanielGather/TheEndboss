extends GutTest

# PRD_Beute_Fortschrittskette 7.2 bis 7.4, Optik: Der Goblin zeigt beim Spotten `idle`, auf der
# Flucht `walk`, hat eine goldene Spur und einen Glanz, blitzt beim Entkommen auf und verblasst;
# seine Leiche bringt einmal einen Funkenstoß. Werte aus `TreasureGoblinSpriteDef`.

const GoblinScene = preload("res://src/features/dungeon/enemies/treasure_goblin.tscn")
const WORLD: Vector2 = Vector2(3000.0, 1688.0)
const PLAYER: Vector2 = Vector2(400.0, 400.0)

var _look: TreasureGoblinSpriteDef
var _goblin: TreasureGoblinDungeonEnemy


func before_each() -> void:
	var content := SaveFixture.load_content()
	var def := content.dungeon.treasure_goblin.goblin.duplicate() as TreasureGoblinDef
	def.hp = 100.0
	_look = def.sprite
	_goblin = def.spawn_enemy(1, Vector2(1500.0, 800.0), 0.0) as TreasureGoblinDungeonEnemy
	_goblin.prepare(WORLD, 3)


func _build_view() -> TreasureGoblinView:
	var view := GoblinScene.instantiate() as TreasureGoblinView
	view.setup(_goblin, DungeonConfigFixture.build_config())
	add_child_autofree(view)
	return view


func _run_ms(duration_ms: float, view: TreasureGoblinView) -> void:
	for frame in ceili(duration_ms / 16.0):
		_goblin.move(16.0, PLAYER, WORLD, 0.0)
	view.sync()


func test_it_taunts_with_idle_then_flees_with_walk() -> void:
	var view := _build_view()
	assert_eq(view.get_sprite().texture, _look.idle.sheet)

	_run_ms(1000.0, view)

	assert_eq(view.get_sprite().texture, _look.walk.sheet)


func test_it_has_a_golden_trail_and_a_glow() -> void:
	var view := _build_view()
	var trail := view.get_node("%Trail") as CPUParticles2D

	assert_eq(trail.color, _look.trail_color)
	assert_eq(trail.amount, _look.trail_amount)
	assert_true(trail.emitting)
	assert_not_null((view.get_node("%Glow") as Sprite2D).texture)


func test_escaping_it_flashes_and_fades_and_the_trail_stops() -> void:
	var view := _build_view()

	_run_ms(15500.0, view)

	assert_lt(view.modulate.a, 1.0, "verblasst")
	assert_false((view.get_node("%Trail") as CPUParticles2D).emitting)


func test_its_corpse_brings_one_golden_burst() -> void:
	_goblin.take_damage(1000.0)
	var corpse_view := EnemyCorpseView.new()
	corpse_view.setup(EnemyCorpse.create(2, _goblin))
	add_child_autofree(corpse_view)

	var burst := corpse_view.get_node("Burst") as CPUParticles2D

	assert_eq(burst.amount, _look.burst_amount)
	assert_true(burst.one_shot)
	assert_eq(burst.position, _goblin.position)
