class_name ConditionStrengths
extends RefCounted
## Wie stark jeder Zustand gerade zu sehen ist, je 0 bis 1 (PRD Elemente und Zustände 6.5): die
## Werte, die der Shader der Zustände am Gegner und am Boss bekommt. Liest nur die Zustände
## (`EnemyConditions`, `BossConditions.TargetConditions`); die Ansicht setzt sie um (Regel 5).

## Brand: 1, solange er brennt.
var burn: float = 0.0
## Kälte, 0 bis 1 (volle Kälte = 1); eingefroren 1. Am Boss die Füllung der Frostleiste.
var chill: float = 0.0
## Eingefroren (nur im Dungeon): 1, sonst 0.
var frozen: float = 0.0
## Schock: 1, solange er wirkt.
var shock: float = 0.0
## Spröde (nur am Boss): 1, sonst 0.
var brittle: float = 0.0
## Wie weit die Zeit von Spröde gelaufen ist, 0 (eben spröde geworden) bis 1 (gleich vorbei); die
## Risse im Eis wachsen damit.
var brittle_progress: float = 0.0


## Die Zustände eines Gegners im Dungeon. `freeze_grow_ms`: In so vielen Millisekunden wächst der
## Eisblock nach dem Einfrieren zu (0 = sofort ganz).
static func of_enemy(
	conditions: EnemyConditions, freeze_grow_ms: float = 0.0
) -> ConditionStrengths:
	return from_conditions_vector(vector_of_enemy(conditions, freeze_grow_ms))


## Brand, Kälte, eingefroren und Schock aus einem Vektor wie `get_conditions_vector`.
static func from_conditions_vector(shown: Vector4) -> ConditionStrengths:
	var strengths := ConditionStrengths.new()
	strengths.burn = shown.x
	strengths.chill = shown.y
	strengths.frozen = shown.z
	strengths.shock = shown.w
	return strengths


## Wie `of_enemy`, gleich als Vektor wie `get_conditions_vector` und ohne neues Objekt: Die Ansicht
## fragt das je Gegner und Bild (Leistung, Nachbesserung 7b).
static func vector_of_enemy(conditions: EnemyConditions, freeze_grow_ms: float = 0.0) -> Vector4:
	var burn_shown := 1.0 if conditions.burn.is_burning() else 0.0
	var shock_shown := 1.0 if conditions.shock.is_shocked() else 0.0
	if not conditions.chill.is_frozen():
		var chill_shown := clampf(conditions.chill.chill / EnemyChill.MAX_CHILL, 0.0, 1.0)
		return Vector4(burn_shown, chill_shown, 0.0, shock_shown)
	var frozen_shown := 1.0
	if freeze_grow_ms > 0.0:
		frozen_shown = clampf(conditions.chill.get_frozen_elapsed_ms() / freeze_grow_ms, 0.0, 1.0)
	return Vector4(burn_shown, 1.0, frozen_shown, shock_shown)


## Die Zustände eines Ziels im Boss-Kampf (`null` = keine): Frost zeigt die Füllung der Leiste als
## Reif, spröde das Eis statt des Reifs.
static func of_boss_target(target: BossConditions.TargetConditions) -> ConditionStrengths:
	var strengths := ConditionStrengths.new()
	if target == null:
		return strengths
	strengths.burn = 1.0 if target.burn.is_burning() else 0.0
	strengths.shock = 1.0 if target.shock.is_shocked() else 0.0
	if target.frost.is_brittle():
		strengths.brittle = 1.0
		strengths.brittle_progress = clampf(1.0 - target.frost.get_shown_fraction(), 0.0, 1.0)
		return strengths
	strengths.chill = clampf(target.frost.frost / BossFrostGauge.MAX_FROST, 0.0, 1.0)
	return strengths


## Ist nichts zu sehen?
func is_empty() -> bool:
	return burn <= 0.0 and chill <= 0.0 and frozen <= 0.0 and shock <= 0.0 and brittle <= 0.0


## Brand, Kälte, eingefroren und Schock in einem Vektor (so bekommt sie der Shader).
func get_conditions_vector() -> Vector4:
	return Vector4(burn, chill, frozen, shock)
