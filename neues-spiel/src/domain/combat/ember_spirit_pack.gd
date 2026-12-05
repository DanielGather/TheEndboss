class_name EmberSpiritPack
extends RefCounted
## Die Zeit der Glutgeister (PRD Zauber, Auslöser, Runenwörter 4.3 und 4.5), im Dungeon
## (`EmberSpiritsStartSpell`) und im Boss-Kampf (`EmberSpiritsArenaSpell`) gleich. Reine Zeit:
## Wen die Geister treffen und wie hart, entscheidet der Zauber; hier steht, welche Geister leben,
## wann sie gemeinsam angreifen und wann einer erlischt. Zustand eines Laufs bzw. Kampfs.
##
## - Jeder Geist lebt seine Lebensdauer, erlischt dann und bildet sich nach der Zeit der Neubildung
##   neu. Beim ersten Bild sind die Lebenszeiten versetzt (Geist i von n hat i/n seiner Zeit schon
##   hinter sich), damit nicht alle zugleich erlöschen und die Figur ohne Schaden dasteht.
## - Ein Angriffstakt aller lebenden Geister zusammen ist ein Wurf: einer je Takt, solange es ein
##   Ziel gibt und ein Geist lebt. Ohne Ziel bleibt der Takt bereit, der nächste Gegner wird sofort
##   angegriffen.

## Lebt Geist i? Sonst bildet er sich gerade neu.
var _is_alive: Array[bool] = []
## Restzeit je Geist: bis zum Erlöschen (lebt) bzw. bis zur Neubildung.
var _remaining_ms: PackedFloat32Array = PackedFloat32Array()
var _since_attack_ms: float = INF
## Der Angriffstakt des letzten Bilds (für die Anzeige: Anlauf vor dem Angriff).
var _attack_interval_ms: float = 0.0
## Zeit seit dem ersten Bild (Umlauf der Geister in der Anzeige).
var _elapsed_ms: float = 0.0


## Ein Bild mit `spirit_count` Geistern, ihrer Lebensdauer, der Zeit der Neubildung, dem
## Angriffstakt und ob es ein Ziel gibt. Gibt zurück, was in diesem Bild geschieht.
func advance(
	delta_ms: float,
	spirit_count: int,
	lifetime_ms: float,
	reform_ms: float,
	attack_interval_ms: float,
	has_target: bool
) -> Step:
	var step := Step.new()
	_resize(spirit_count, lifetime_ms)
	_elapsed_ms += delta_ms
	for index in _remaining_ms.size():
		_remaining_ms[index] -= delta_ms
		if _remaining_ms[index] > 0.0:
			continue
		if _is_alive[index]:
			_is_alive[index] = false
			_remaining_ms[index] += reform_ms
			step.burned_out.append(index)
			if _remaining_ms[index] > 0.0:
				continue
		_is_alive[index] = true
		_remaining_ms[index] = maxf(1.0, _remaining_ms[index] + lifetime_ms)
	var interval := maxf(1.0, attack_interval_ms)
	_attack_interval_ms = interval
	# Bereit (wartete auf ein Ziel): kein Rest. Sonst bleibt der Rest, damit der Takt bei
	# 16-ms-Bildern genau bleibt.
	var was_ready := _since_attack_ms >= interval
	_since_attack_ms += delta_ms
	var alive := get_alive_indices()
	if not has_target or alive.is_empty() or _since_attack_ms < interval:
		_since_attack_ms = minf(_since_attack_ms, interval)
		return step
	_since_attack_ms = 0.0 if was_ready else _since_attack_ms - interval
	step.striking = alive
	return step


## Die Geister, die gerade leben.
func get_alive_indices() -> Array[int]:
	var alive: Array[int] = []
	for index in _is_alive.size():
		if _is_alive[index]:
			alive.append(index)
	return alive


## So viele Millisekunden bis zum nächsten Angriffstakt (für die Anzeige: der Anlauf). 0, wenn der
## Takt bereit ist und auf ein Ziel wartet, und vor dem ersten Bild.
func get_ms_until_attack() -> float:
	if _since_attack_ms == INF:
		return 0.0
	return maxf(0.0, _attack_interval_ms - _since_attack_ms)


## Lebt Geist `index`? (Für die Anzeige.)
func is_alive(index: int) -> bool:
	return index < _is_alive.size() and _is_alive[index]


## Wie viele Geister es gibt (lebend oder in Neubildung).
func get_count() -> int:
	return _is_alive.size()


## Zeit seit dem ersten Bild in Millisekunden (Umlauf in der Anzeige).
func get_elapsed_ms() -> float:
	return _elapsed_ms


## Neue Geister kommen lebend dazu, beim ersten Bild versetzt; überzählige fallen weg.
func _resize(spirit_count: int, lifetime_ms: float) -> void:
	var old_count := _is_alive.size()
	if old_count == spirit_count:
		return
	_is_alive.resize(spirit_count)
	_remaining_ms.resize(spirit_count)
	for index in range(old_count, spirit_count):
		_is_alive[index] = true
		var head_start := float(index) / spirit_count if old_count == 0 else 0.0
		_remaining_ms[index] = lifetime_ms * (1.0 - head_start)


## Was ein Bild bringt.
class Step:
	extends RefCounted
	## Die Geister, die in diesem Bild zustoßen (leer: kein Angriffstakt). Ein Angriffstakt ist ein
	## Wurf.
	var striking: Array[int] = []
	## Die Geister, die in diesem Bild erlöschen.
	var burned_out: Array[int] = []

	## Beginnt in diesem Bild ein Wurf (ein Angriffstakt)?
	func is_attack() -> bool:
		return not striking.is_empty()
