class_name Soulburn
extends RefCounted
## Die gebremste Heilung im Kampf gegen den Seelenhirten (PRD Boss3_Seelenhirte, Abschnitt 4.3):
## Seelenkälte lässt Regeneration und Lebensraub dauerhaft nur mit `healing_multiplier` wirken;
## nach jedem Treffer einer Mechanik halbiert Seelenbrand sie `soulburn_s` lang zusätzlich. Ein
## neuer Treffer setzt die Dauer zurück, stapelt aber nicht. Ist die Skalierung abgeschaltet, wirkt
## die Heilung voll. Zustand eines Echtzeit-Laufs.

var _config: SoulShepherdScalingConfig
var _remaining_ms: float = 0.0


static func create(config: SoulShepherdScalingConfig) -> Soulburn:
	var soulburn := Soulburn.new()
	soulburn._config = config
	return soulburn


## Eine Mechanik hat die Figur getroffen: Seelenbrand beginnt (oder beginnt von vorn).
func register_hit() -> void:
	if not _config.enabled:
		return
	_remaining_ms = _config.soulburn_s * 1000.0


## Lässt Zeit vergehen (Millisekunden).
func tick(delta_ms: float) -> void:
	_remaining_ms = maxf(0.0, _remaining_ms - delta_ms)


## Läuft Seelenbrand gerade?
func is_burning() -> bool:
	return _remaining_ms > 0.0


## Wie lange Seelenbrand noch läuft, in Millisekunden.
func get_remaining_ms() -> float:
	return _remaining_ms


## Der Faktor auf Regeneration und Lebensraub der Figur in diesem Augenblick.
func get_healing_multiplier() -> float:
	if not _config.enabled:
		return 1.0
	if is_burning():
		return _config.healing_multiplier * _config.soulburn_healing_multiplier
	return _config.healing_multiplier
