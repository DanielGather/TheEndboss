class_name WarlockBossTestCase
extends GutTest
## Gemeinsame Hilfen der Tests der Boss-Szene `WarlockBoss`: ein Boss mit den Configs der Referenz
## (`WarlockFixture`, ohne Abhängigkeit von den `.tres`), festem Seed und der Anfangsposition in der
## Mitte der Arena (900, 506), dazu kurze Namen für die Knoten und das Abspielen von Frames.
##
## Der Boss in der Szene bekommt seine Configs über die Exporte, bevor er eingehängt wird. Der
## Generator hat den Seed 1 (erster Wurf 0,3295590877533, siehe test_boss_mover_targets.gd): Er legt
## beim Anlegen das erste Geschoss-Intervall fest.

const WarlockBossScene = preload("res://src/features/boss_arena/warlock_boss.tscn")
const ARENA_SIZE: Vector2 = WarlockBossFixture.ARENA_SIZE
const START: Vector2 = WarlockBossFixture.START
const STEP_MS: float = 100.0


## Ein Boss, der gleich beginnt (`begin`). Die Configs dürfen vorher verändert werden (Kopien).
func build_boss(
	gameplay: WarlockGameplayConfig = null, visual: WarlockVisualConfig = null, seed_value: int = 1
) -> WarlockBoss:
	var boss := WarlockBossScene.instantiate() as WarlockBoss
	boss.gameplay_config = gameplay if gameplay != null else WarlockFixture.build_gameplay_config()
	boss.visual_config = visual if visual != null else WarlockFixture.build_visual_config()
	add_child_autofree(boss)
	boss.rng = BossMoverFixture.seeded(seed_value)
	boss.begin(START)
	return boss


## Ein Boss, der still steht und nicht schießt: nur Welle und Säulen, wenn die Phase sie
## freischaltet.
func build_quiet_boss() -> WarlockBoss:
	return build_boss(WarlockBossFixture.quiet_gameplay_config())


func far_player() -> CircleHitbox:
	return BossMoverFixture.far_player()


func player_at(point: Vector2, radius: float = 18.0) -> CircleHitbox:
	return CircleHitbox.create(point, radius)


## Ein Schritt zu 100 ms mit dieser Figur (Standard: weit weg). Gibt den Schaden an der Figur
## zurück.
func step(boss: WarlockBoss, player: CircleHitbox = null) -> float:
	return boss.advance(STEP_MS, player if player != null else far_player(), ARENA_SIZE)


func steps(boss: WarlockBoss, count: int, player: CircleHitbox = null) -> float:
	var damage := 0.0
	for index in count:
		damage += step(boss, player)
	return damage


func body_of(boss: WarlockBoss) -> WarlockBody:
	return boss.get_body()


func bar_of(boss: WarlockBoss) -> EntityHealthBar:
	return boss.get_node("%HealthBar") as EntityHealthBar


func bolts_of(boss: WarlockBoss) -> Node2D:
	return boss.get_node("%Bolts") as Node2D


func waves_of(boss: WarlockBoss) -> Node2D:
	return boss.get_node("%Waves") as Node2D


func pillars_of(boss: WarlockBoss) -> Node2D:
	return boss.get_node("%Pillars") as Node2D


func overlay_of(boss: WarlockBoss) -> WarlockDebugOverlay:
	return boss.get_node("%DebugOverlay") as WarlockDebugOverlay
