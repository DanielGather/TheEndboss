class_name TreasureGoblinDef
extends EnemyDef
## Der Schatz-Goblin (PRD_Beute_Fortschrittskette 7): ein seltener, goldener Goblin, der nicht
## angreift, sondern vor der Figur flieht und nach `lifetime_s` entkommt. Kein Teil eines
## Gegner-Pools; er erscheint nur über `TreasureGoblinConfig`. Leben und EXP setzt das Erscheinen
## aus dem Gegner `hp_reference_enemy_id` derselben Stufe (`hp` und `xp_reward` der Basis sind dafür
## nur Platzhalter). Eigene Art `TREASURE`, die kein Elite-Affix erlaubt.

@export_group("Auftritt")
## So lange steht er beim Erscheinen und spottet (Sekunden, Clip `idle`), schon treffbar.
@export var taunt_s: float = 0.8
## Nach so vielen Sekunden ab dem Erscheinen entkommt er.
@export var lifetime_s: float = 15.0
## So lange dauert das Entkommen (Sekunden): nicht mehr treffbar, er verblasst.
@export var escape_duration_s: float = 1.0

@export_group("Flucht")
## Alle so viele Sekunden sucht er ein neues Fluchtziel.
@export var retarget_interval_s: float = 1.2
## Mindestabstand des Fluchtziels zum Arenarand in Pixeln, damit er nicht in Ecken festsitzt.
@export var edge_margin_px: float = 80.0
## Zufällige Abweichung des Fluchtziels je Achse in Pixeln, damit er nicht vorhersehbar läuft.
@export var target_jitter_px: float = 120.0

@export_group("Stärke")
## Von diesem Gegner derselben Stufe nimmt er Leben und EXP (Beispiel: "skeleton_melee").
@export var hp_reference_enemy_id: String = "skeleton_melee"
## Leben = Leben des Referenzgegners derselben Stufe × Faktor. Beispiel: 10 (PRD: 25, Daniel fand
## das am 20.11.2026 zu viel).
@export var hp_factor: float = 10.0
## EXP = EXP des Referenzgegners als Elite × Faktor. Beispiel: 3.
@export var xp_factor: float = 3.0

@export_group("Beute-Spritzer")
## Bei jedem Verlust dieses Anteils seines Lebens fällt ein Spritzer (0,2 = je 20 %).
@export_range(0.01, 1.0, 0.01) var spill_every_hp_fraction: float = 0.2

@export_group("Sprites")
## Flucht, Tod und Spotten.
@export var sprite: TreasureGoblinSpriteDef


func get_archetype() -> Archetype:
	return Archetype.TREASURE


func get_hit_damage() -> float:
	return 0.0


func get_sprite() -> EnemySpriteDef:
	return sprite


func spawn_enemy(enemy_id: int, position: Vector2, walk_start_ms: float) -> DungeonEnemy:
	return TreasureGoblinDungeonEnemy.create(enemy_id, self, position, walk_start_ms)


func validate() -> Array[String]:
	var problems := super.validate()
	problems.append_array(ConfigChecks.find_non_negative_problems("taunt_s", taunt_s))
	problems.append_array(ConfigChecks.find_positive_problems("lifetime_s", lifetime_s))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("escape_duration_s", escape_duration_s)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("retarget_interval_s", retarget_interval_s)
	)
	problems.append_array(ConfigChecks.find_non_negative_problems("edge_margin_px", edge_margin_px))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("target_jitter_px", target_jitter_px)
	)
	if hp_reference_enemy_id.is_empty():
		problems.append("hp_reference_enemy_id fehlt.")
	problems.append_array(ConfigChecks.find_positive_problems("hp_factor", hp_factor))
	problems.append_array(ConfigChecks.find_non_negative_problems("xp_factor", xp_factor))
	problems.append_array(
		ConfigChecks.find_range_problems(
			"spill_every_hp_fraction", spill_every_hp_fraction, 0.01, 1.0
		)
	)
	return problems
