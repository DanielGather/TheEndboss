extends SceneTree
## Misst, wie lange ein Schritt der Gegner-Domain (`EnemyHorde.update`) mit vielen Gegnern dauert
## (PRD_Dungeon_Skalierung, Akzeptanzkriterium 27: 150 gleichzeitige Gegner inklusive Elites und
## Affixen). Ohne Szene, Ansichten und Fenster; es misst die Rechnung, nicht das Zeichnen.
##
##   godot --headless --path . -s res://tools/benchmark_horde.gd --
##       [Anzahl] [Elite-Anteil] [Schritte] [nocollide]
##
##   Anzahl        Gegner im Spiel (Standard 150).
##   Elite-Anteil  Anteil Elites mit allen Affixen, 0 bis 1 (Standard 0.3).
##   Schritte      Wie viele Schritte gemessen werden (Standard 300).
##   nocollide     Das Wort: Gegner schieben sich nicht auseinander (zeigt, was das Auseinander-
##                 schieben kostet).
##
## Ausgabe: mittlere und größte Dauer eines Schritts in Millisekunden. Ein ganzes Bild darf bei 60
## Bildern je Sekunde nicht über 16,7 ms liegen (gesamt, mit allem anderen); als Richtwert gilt hier
## ein Bruchteil davon.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const DEFAULT_COUNT: int = 150
const DEFAULT_ELITE_SHARE: float = 0.3
const DEFAULT_STEPS: int = 300
const STEP_MS: float = 16.0
const MICROSECONDS_PER_MS: float = 1000.0
const SEED: int = 12345
const DEATHS_PER_STEP_SHARE: float = 0.02


func _init() -> void:
	var arguments := OS.get_cmdline_user_args()
	var count := int(arguments[0]) if arguments.size() > 0 else DEFAULT_COUNT
	var elite_share := float(arguments[1]) if arguments.size() > 1 else DEFAULT_ELITE_SHARE
	var steps := int(arguments[2]) if arguments.size() > 2 else DEFAULT_STEPS

	var content := load(CONTENT_PATH) as DungeonContent
	var config := content.dungeon_config
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var horde := _build_horde(content, config, count, elite_share, rng)
	config.enemies_collide_with_each_other = arguments.size() < 4 or arguments[3] != "nocollide"
	var player := CircleHitbox.create(config.player_start, config.player_hitbox_radius_px)

	var total_us := 0
	var worst_us := 0
	for step in steps:
		var started := Time.get_ticks_usec()
		horde.update(STEP_MS, player, config, rng)
		var elapsed := Time.get_ticks_usec() - started
		total_us += elapsed
		worst_us = maxi(worst_us, elapsed)
		_kill_some(horde, rng)
		_refill(horde, content, count, elite_share, rng, config)
	print(
		(
			"Gegner %d, Elite-Anteil %.2f, %d Schritte: mittel %.3f ms, größter %.3f ms (lebend am Ende: %d)"
			% [
				count,
				elite_share,
				steps,
				total_us / float(steps) / MICROSECONDS_PER_MS,
				worst_us / MICROSECONDS_PER_MS,
				horde.get_alive_count(),
			]
		)
	)
	quit()


func _build_horde(
	content: DungeonContent,
	config: DungeonConfig,
	count: int,
	elite_share: float,
	rng: RandomNumberGenerator
) -> EnemyHorde:
	var horde := EnemyHorde.new()
	_refill(horde, content, count, elite_share, rng, config)
	return horde


## Füllt die Horde auf `count` Gegner auf (gestorbene werden ersetzt): normale Gegner und Elites mit
## allen Affixen, verteilt über die Welt.
func _refill(
	horde: EnemyHorde,
	content: DungeonContent,
	count: int,
	elite_share: float,
	rng: RandomNumberGenerator,
	config: DungeonConfig
) -> void:
	if horde.get_alive_count() >= count:
		return
	var dungeon := content.get_first_dungeon()
	var run_scaling := RunEnemyScaling.create(
		content.create_resolver(), dungeon, content.enemies, dungeon.min_tier
	)
	while horde.get_alive_count() < count:
		var enemy_id := content.enemies[rng.randi() % content.enemies.size()].id
		var is_elite := rng.randf() < elite_share
		var prepared := PreparedEnemy.build(
			run_scaling, content, dungeon.min_tier, enemy_id, is_elite, 0.0, rng
		)
		var spawn_point := Vector2(
			rng.randf() * config.world_size.x, rng.randf() * config.world_size.y
		)
		var enemy := horde.spawn(prepared.enemy_def, spawn_point, rng, prepared.elite)
		enemy.has_entered_world = true


## Lässt einen kleinen Teil der Gegner sterben, damit auch Tod, Explosion und Teilung laufen.
func _kill_some(horde: EnemyHorde, rng: RandomNumberGenerator) -> void:
	for enemy in horde.get_enemies():
		if rng.randf() < DEATHS_PER_STEP_SHARE:
			enemy.hp = 0.0
