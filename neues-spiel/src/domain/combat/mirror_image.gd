class_name MirrorImage
extends RefCounted
## Spiegelbild im Kampf (PRD Schmiede-Kunstwerke 3, Runde 3): Ein Blink lässt an seinem Start ein
## Abbild stehen, `duration_ms` lang; ein neuer Blink versetzt es und startet die Zeit neu. Solange
## es steht, schießt es die Feuerbälle der Figur mit (`build_shot_stats`). Reine Entscheidung
## (Regel 5), Zustand eines Kampfs.

var _def: MirrorImageEffectDef
var _position: Vector2 = Vector2.ZERO
var _remaining_ms: float = 0.0


static func create(def: MirrorImageEffectDef) -> MirrorImage:
	var mirror := MirrorImage.new()
	mirror._def = def
	return mirror


## Die Figur ist von `start` weggeblinkt: Dort steht jetzt das Abbild.
func on_blink(start: Vector2) -> void:
	_position = start
	_remaining_ms = _def.duration_ms


func tick(delta_ms: float) -> void:
	_remaining_ms = maxf(0.0, _remaining_ms - delta_ms)


func is_active() -> bool:
	return _remaining_ms > 0.0


func get_position() -> Vector2:
	return _position


## Wie viel Zeit das Abbild noch hat (1 frisch, 0 vorbei), für das Bild.
func get_remaining_fraction() -> float:
	return _remaining_ms / _def.duration_ms


## Der Anteil am Schaden der Figur, mit dem das Abbild schießt (0,5 = die Hälfte).
func get_damage_factor() -> float:
	return _def.damage_percent / 100.0


## Die Werte eines Feuerballs des Abbilds: der Anteil am Schaden der Figur, Krit-Chance,
## Krit-Schaden und Abklingzeit-Verringerung wie beim Original.
func build_shot_stats(stats: FireballCombatStats) -> FireballCombatStats:
	return FireballCombatStats.create(
		stats.damage * get_damage_factor(),
		stats.crit_chance,
		stats.crit_damage,
		stats.cooldown_reduction
	)
