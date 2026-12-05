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
## - Für die Talente im Dungeon (PRD Talentbäume der Zauber 7.3; im Boss-Kampf ungenutzt): Geister
##   auf Zeit (`add_temporary`, Geisterschwarm) kreisen und stoßen mit, bilden sich aber nicht neu;
##   ein neuer Geist ist frisch, bis er zum ersten Mal zustößt (`take_fresh`, Feuertaufe); ein
##   Stoß kann Lebenszeit kosten (`shorten`, Brandopfer); der Takt kann früher kommen
##   (`bring_forward`, `ready_now`).

## Lebt Geist i? Sonst bildet er sich gerade neu.
var _is_alive: Array[bool] = []
## Restzeit je Geist: bis zum Erlöschen (lebt) bzw. bis zur Neubildung.
var _remaining_ms: PackedFloat32Array = PackedFloat32Array()
## Ist Geist i frisch (hat seit dem Bilden noch nicht zugestoßen)?
var _is_fresh: Array[bool] = []
## Geister auf Zeit: Restzeit und frisch, nach den gewöhnlichen gezählt.
var _temp_remaining_ms: PackedFloat32Array = PackedFloat32Array()
var _temp_fresh: Array[bool] = []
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
		_is_fresh[index] = true
		_remaining_ms[index] = maxf(1.0, _remaining_ms[index] + lifetime_ms)
	_advance_temporary(delta_ms, step)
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


## Die Geister, die gerade leben (die auf Zeit zuletzt).
func get_alive_indices() -> Array[int]:
	var alive: Array[int] = []
	for index in _is_alive.size():
		if _is_alive[index]:
			alive.append(index)
	for offset in _temp_remaining_ms.size():
		alive.append(_is_alive.size() + offset)
	return alive


## Ein Geist auf Zeit kommt dazu (Geisterschwarm): Er lebt `lifetime_ms`, stößt mit und erlischt
## dann ohne Neubildung.
func add_temporary(lifetime_ms: float) -> void:
	_temp_remaining_ms.append(lifetime_ms)
	_temp_fresh.append(true)


## Wie viele Geister auf Zeit gerade leben.
func get_temporary_count() -> int:
	return _temp_remaining_ms.size()


## Ist Geist `index` frisch? Danach ist er es nicht mehr (Feuertaufe: der erste Stoß).
func take_fresh(index: int) -> bool:
	var regular := _is_alive.size()
	var was_fresh := false
	if index < regular:
		was_fresh = _is_fresh[index]
		_is_fresh[index] = false
	elif index - regular < _temp_fresh.size():
		was_fresh = _temp_fresh[index - regular]
		_temp_fresh[index - regular] = false
	return was_fresh


## Geist `index` verliert so viele Millisekunden Lebenszeit (Brandopfer); er erlischt im nächsten
## Bild, wenn nichts übrig bleibt.
func shorten(index: int, lost_ms: float) -> void:
	var regular := _is_alive.size()
	if index < regular:
		if _is_alive[index]:
			_remaining_ms[index] -= lost_ms
	elif index - regular < _temp_remaining_ms.size():
		_temp_remaining_ms[index - regular] -= lost_ms


## Der nächste Angriffstakt kommt um diesen Anteil des Takts früher (Jagdfieber).
func bring_forward(share: float) -> void:
	if _since_attack_ms == INF:
		return
	_since_attack_ms += _attack_interval_ms * share


## Der nächste Angriffstakt ist sofort bereit (Geistersprung).
func ready_now() -> void:
	if _since_attack_ms == INF:
		return
	_since_attack_ms = maxf(_since_attack_ms, _attack_interval_ms)


## So viele Millisekunden bis zum nächsten Angriffstakt (für die Anzeige: der Anlauf). 0, wenn der
## Takt bereit ist und auf ein Ziel wartet, und vor dem ersten Bild.
func get_ms_until_attack() -> float:
	if _since_attack_ms == INF:
		return 0.0
	return maxf(0.0, _attack_interval_ms - _since_attack_ms)


## Lebt Geist `index`? (Für die Anzeige; Geister auf Zeit leben, solange es sie gibt.)
func is_alive(index: int) -> bool:
	if index < _is_alive.size():
		return _is_alive[index]
	return index < get_count()


## Wie viele Geister es gibt (lebend oder in Neubildung, dazu die auf Zeit).
func get_count() -> int:
	return _is_alive.size() + _temp_remaining_ms.size()


## Zeit seit dem ersten Bild in Millisekunden (Umlauf in der Anzeige).
func get_elapsed_ms() -> float:
	return _elapsed_ms


## Neue Geister kommen lebend dazu, beim ersten Bild versetzt; überzählige fallen weg.
func _resize(spirit_count: int, lifetime_ms: float) -> void:
	var old_count := _is_alive.size()
	if old_count == spirit_count:
		return
	_is_alive.resize(spirit_count)
	_is_fresh.resize(spirit_count)
	_remaining_ms.resize(spirit_count)
	for index in range(old_count, spirit_count):
		_is_alive[index] = true
		_is_fresh[index] = true
		var head_start := float(index) / spirit_count if old_count == 0 else 0.0
		_remaining_ms[index] = lifetime_ms * (1.0 - head_start)


## Die Geister auf Zeit altern; wer abläuft, erlischt (ohne Neubildung).
func _advance_temporary(delta_ms: float, step: Step) -> void:
	var regular := _is_alive.size()
	var kept_ms := PackedFloat32Array()
	var kept_fresh: Array[bool] = []
	for offset in _temp_remaining_ms.size():
		var left := _temp_remaining_ms[offset] - delta_ms
		if left <= 0.0:
			step.burned_out.append(regular + offset)
			continue
		kept_ms.append(left)
		kept_fresh.append(_temp_fresh[offset])
	_temp_remaining_ms = kept_ms
	_temp_fresh = kept_fresh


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
