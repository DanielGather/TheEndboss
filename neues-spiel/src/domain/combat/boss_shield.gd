class_name BossShield
extends RefCounted
## Das Schild eines Boss als Entscheidung (neu, ohne Vorbild in TheIdle): Es nimmt Schaden vor dem
## Leben auf (`absorb`), und je nach `regen_mode` der `BossShieldConfig` kommt es wieder: nach
## fester Zeit seit der Zerstörung (`tick`) oder wenn das Leben des Boss unter einen Anteil fällt
## (`on_life_changed`). Zustand eines Echtzeit-Laufs: Er gehört nie in den Spielstand. Die Zeit
## (`delta_ms`, schon auf `max_frame_delta_ms` gedeckelt) und das Leben kommen als Parameter (Regel
## 5); der Boss entscheidet, was der durchgelassene Schaden am Leben anrichtet.

var _config: BossShieldConfig
var _value: float
## Wie lange das Schild schon zerstört ist (Millisekunden); zählt nur bei `AFTER_TIME`.
var _broken_ms: float = 0.0
## Die Schwellen, die in diesem Kampf schon gewirkt haben.
var _used_thresholds: Array[float] = []
## Wie oft das Schild in diesem Kampf zerstört wurde (auch wenn es im selben Schlag wiederkam).
var _break_count: int = 0
## Wie viel Schaden das Schild in diesem Kampf insgesamt geschluckt hat (Damage-Meter).
var _absorbed_total: float = 0.0


## Ein Schild mit dem Anfangswert der Config.
static func create(config: BossShieldConfig) -> BossShield:
	var shield := BossShield.new()
	shield._config = config
	shield._value = config.start_shield
	return shield


## Das Schild jetzt (0 bis `get_max_value`).
func get_value() -> float:
	return _value


func get_max_value() -> float:
	return _config.max_shield


## Das Schild als Bruchteil des größten (0 bis 1); ohne Schild 0.
func get_fraction() -> float:
	if not _config.has_shield():
		return 0.0
	return _value / _config.max_shield


## Hat der Boss ein Schild (ein größtes Schild über 0)?
func has_shield() -> bool:
	return _config.has_shield()


## Wie oft das Schild in diesem Kampf zerstört wurde. Es zählt auch, wenn die Erneuerung im selben
## Schlag kam (das Leben fiel mit dem brechenden Treffer auf eine Schwelle): Der Zauber, der am
## Schild hängt, muss auch dann unterbrochen werden.
func get_break_count() -> int:
	return _break_count


## Wie viel Schaden das Schild in diesem Kampf insgesamt geschluckt hat; wächst nur. Das
## Damage-Meter zählt den Unterschied vor und nach einem Treffer als effektiv (E12), auch wenn das
## Schild im selben Schlag wiederkam.
func get_absorbed_total() -> float:
	return _absorbed_total


## Hat der Boss ein Schild, das gerade zerstört ist (leer)?
func is_broken() -> bool:
	return _config.has_shield() and _value <= 0.0


## Das Schild nimmt diesen Schaden auf, so viel es hat. Gibt den Schaden zurück, der das Leben
## trifft: bei einem Treffer, der das Schild übersteigt, der Rest (`overflow_to_life`), sonst 0; ist
## das Schild schon leer, der ganze Schaden. Wird es dabei zerstört, beginnt die Zeit bis zur
## Erneuerung.
func absorb(damage: float) -> float:
	if damage <= 0.0:
		return 0.0
	if _value <= 0.0:
		return damage

	var absorbed_damage := minf(_value, damage)
	_value -= absorbed_damage
	_absorbed_total += absorbed_damage
	if _value <= 0.0:
		_broken_ms = 0.0
		_break_count += 1
	var excess_damage := damage - absorbed_damage
	return excess_damage if _config.overflow_to_life else 0.0


## Lässt Zeit vergehen. Bei `AFTER_TIME` kommt das zerstörte Schild nach `regen_delay_ms` wieder.
func tick(delta_ms: float) -> void:
	if _config.regen_mode != BossShieldConfig.RegenMode.AFTER_TIME or not is_broken():
		return
	_broken_ms += delta_ms
	if _broken_ms >= _config.regen_delay_ms:
		_restore()


## Das Leben des Boss hat sich geändert (`life_fraction`, 0 bis 1). Bei `AT_HP_PERCENT` kommt das
## Schild wieder, wenn das Leben auf oder unter eine Schwelle gefallen ist, die noch nicht gewirkt
## hat.
func on_life_changed(life_fraction: float) -> void:
	if _config.regen_mode != BossShieldConfig.RegenMode.AT_HP_PERCENT:
		return
	for threshold in _config.regen_hp_percent_thresholds:
		if _used_thresholds.has(threshold) or life_fraction * 100.0 > threshold:
			continue
		_used_thresholds.append(threshold)
		_restore()


## Gibt `regen_restore_fraction` des größten Schilds zurück, nie über das größte.
func _restore() -> void:
	_value = minf(_config.max_shield, _value + _config.regen_restore_fraction * _config.max_shield)
	_broken_ms = 0.0
