class_name FrostNovaAbility
extends RefCounted
## Die Frostnova des Deathknight als Entscheidung (PRD Boss2_Deathknight 3.4): Ist sie fällig, steht
## der Boss, und ein Kreis um ihn füllt sich `warning_s` lang. Dann friert die Fläche: Berührt die
## Figur den Kreis, nimmt sie `damage`. Der Kreis bleibt, wo er beim Beginn stand. Danach beginnt
## die Pause. Zustand eines Echtzeit-Laufs; reine Mathematik, kein Node (Regel 5).

var _config: FrostNovaConfig
## Bis zur nächsten Warnung, in Millisekunden; negativ, solange die Nova in keiner Phase verfügbar
## war (dann beginnt die Uhr mit `first_cast_s`).
var _ms_until_next: float = -1.0
var _warning_ms: float = 0.0
var _center: Vector2


static func create(config: FrostNovaConfig) -> FrostNovaAbility:
	var nova := FrostNovaAbility.new()
	nova._config = config
	return nova


## Warnt der Kreis gerade? Dann steht der Boss.
func is_busy() -> bool:
	return _warning_ms > 0.0


## Die Mitte des Kreises (der Boss beim Beginn der Warnung).
func get_center() -> Vector2:
	return _center


## Wie weit die Warnung ist (0 bis 1); ohne Warnung 0.
func get_warning_progress() -> float:
	if not is_busy():
		return 0.0
	return clampf(1.0 - _warning_ms / (_config.warning_s * 1000.0), 0.0, 1.0)


## Ein Schritt mit der Position des Bosses, der Figur und der Phase. `may_start` ist falsch, solange
## eine andere Fähigkeit läuft: Eine fällige Nova wartet. Gibt den Schaden an der Figur zurück.
func advance(
	delta_ms: float,
	boss_position: Vector2,
	player: CircleHitbox,
	phase: BossPhase.Phase,
	may_start: bool
) -> float:
	if is_busy():
		_warning_ms -= delta_ms
		if _warning_ms > 0.0:
			return 0.0
		_warning_ms = 0.0
		_ms_until_next = _config.cooldown_s * 1000.0
		if _center.distance_to(player.center) > _config.radius + player.radius:
			return 0.0
		return _config.damage
	if not _config.is_available_in(phase):
		return 0.0
	if _ms_until_next < 0.0:
		_ms_until_next = _config.first_cast_s * 1000.0
	_ms_until_next = maxf(0.0, _ms_until_next - delta_ms)
	if _ms_until_next <= 0.0 and may_start:
		_center = boss_position
		_warning_ms = _config.warning_s * 1000.0
	return 0.0
