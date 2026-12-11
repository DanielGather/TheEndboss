class_name EnemyChill
extends RefCounted
## Unterkühlung und Einfrieren eines Gegners (PRD Elemente und Zustände 6.3): Frost-Treffer füllen
## die Kälte (0 bis `MAX_CHILL`) im Verhältnis zu seinem Leben
## (`StatusParams.chill_buildup_factor`), viele schwache Treffer also so viel wie ein gleich großer.
## Kälte macht anteilig langsamer; nach einer Pause ohne Frost-Treffer sinkt sie. Bei voller Kälte
## ist er eingefroren (steht, greift nicht an), danach ist die Kälte 0 und er nimmt eine Zeit lang
## keine an. Elite sind kürzer eingefroren. Zustand eines Laufs.

## Volle Kälte: Hier friert der Gegner ein (die Skala aus PRD 6.3, kein Spielwert).
const MAX_CHILL: float = 100.0
## Permafrost: so viel Einfrieren (ms) bleibt mindestens stehen (kein Spielwert, nur > 0).
const PERMANENT_REST_MS: float = 1.0

## Die Kälte, 0 bis `MAX_CHILL`.
var chill: float = 0.0
## Wie lange er noch eingefroren ist (ms); 0 = nicht eingefroren.
var freeze_remaining_ms: float = 0.0
## Wie lange er nach dem Auftauen noch keine Kälte annimmt (ms).
var immunity_remaining_ms: float = 0.0
## Wie oft er schon zersplittert ist (die Ansicht zeigt jedes neue Zersplittern, Etappe 5).
var shatter_count: int = 0
## Wie oft er schon eingefroren wurde (Talente der Frostlanze erkennen daran ein neues Einfrieren).
var freeze_count: int = 0
## Permafrost: Diese Einfrierung endet erst mit dem Tod oder einem Zersplittern.
var is_permanent: bool = false
## Ewiges Eis (Frostlanze): Schutz nach dem Auftauen dieser Einfrierung (ms); 0 = aus den Regeln.
## Jedes Einfrieren setzt ihn zurück.
var immunity_override_ms: float = 0.0
## Ist er seit dem letzten `take_thaw` aufgetaut oder zersplittert (Scherbenregen des Frostwebers)?
var _has_thawed: bool = false
## Faktor auf das Verfallen der Kälte aus dem letzten Frost-Treffer (Frostweber; 1 = unverändert).
var _decay_factor: float = 1.0

## Die Regeln des letzten Frost-Treffers (Verlangsamung, Abklingen, Einfrieren, Farbtöne).
var _rules: StatusEffectConfig = null
var _since_frost_hit_ms: float = 0.0
## Wie lange er beim Einfrieren eingefroren wurde (ms), für die Ansicht des wachsenden Eisblocks.
var _freeze_full_ms: float = 0.0


## Ist er unterkühlt (Kälte über 0, nicht eingefroren)?
func is_chilled() -> bool:
	return chill > 0.0 and not is_frozen()


func is_frozen() -> bool:
	return freeze_remaining_ms > 0.0


## Wie lange er schon eingefroren ist (ms); 0, wenn nicht.
func get_frozen_elapsed_ms() -> float:
	return _freeze_full_ms - freeze_remaining_ms if is_frozen() else 0.0


## Ein Frost-Treffer mit dem angerichteten Schaden `hit_damage` (nach allen Faktoren) an einem
## Gegner mit `max_hp` Leben. Eingefroren oder kurz nach dem Auftauen nimmt er keine Kälte an.
func add(status: StatusParams, hit_damage: float, max_hp: float, is_elite: bool) -> void:
	if is_frozen() or immunity_remaining_ms > 0.0:
		return
	_rules = status.rules
	_decay_factor = status.chill_decay_factor
	_since_frost_hit_ms = 0.0
	chill = minf(
		MAX_CHILL, chill + hit_damage / max_hp * status.chill_buildup_factor + status.chill_flat
	)
	if chill < MAX_CHILL:
		return
	_freeze(status, is_elite)


## Friert ihn sofort ein, ohne Kälte zu füllen (Talente der Frostlanze: Schockfrost), mit den Regeln
## und Zuschlägen aus `status`. Eingefroren oder kurz nach dem Auftauen nicht. Gibt zurück, ob er
## jetzt eingefroren ist.
func freeze_now(status: StatusParams, is_elite: bool) -> bool:
	if is_frozen() or immunity_remaining_ms > 0.0:
		return false
	_rules = status.rules
	_decay_factor = status.chill_decay_factor
	chill = MAX_CHILL
	_freeze(status, is_elite)
	return true


## Das Einfrieren mit den Regeln aus `status` (Elite kürzer).
func _freeze(status: StatusParams, is_elite: bool) -> void:
	var elite_factor := _rules.freeze_elite_duration_factor if is_elite else 1.0
	freeze_remaining_ms = (
		_rules.freeze_duration_ms * elite_factor * status.duration_factor + status.freeze_bonus_ms
	)
	_freeze_full_ms = freeze_remaining_ms
	is_permanent = status.is_permafrost and not is_elite
	freeze_count += 1
	immunity_override_ms = 0.0


## Zersplittern (Frostlanze, PRD Zauber, Auslöser, Runenwörter 4.1): Das Einfrieren endet sofort,
## wie beim Auftauen (Kälte 0, danach nimmt er eine Zeit lang keine an). Nicht eingefroren nichts.
func shatter() -> void:
	if not is_frozen():
		return
	freeze_remaining_ms = 0.0
	is_permanent = false
	chill = 0.0
	immunity_remaining_ms = _get_immunity_ms()
	shatter_count += 1
	_has_thawed = true


## Der Schutz nach dem Auftauen (ms): aus den Regeln oder (Ewiges Eis) kürzer.
func _get_immunity_ms() -> float:
	return immunity_override_ms if immunity_override_ms > 0.0 else _rules.freeze_immunity_ms


## Ist er seit dem letzten Aufruf aufgetaut oder zersplittert? Danach wieder nein.
func take_thaw() -> bool:
	var has_thawed := _has_thawed
	_has_thawed = false
	return has_thawed


## Faktor auf sein Tempo: eingefroren 0, sonst anteilig zur Kälte langsamer.
func get_speed_factor() -> float:
	if is_frozen():
		return 0.0
	if _rules == null:
		return 1.0
	return 1.0 - chill / MAX_CHILL * _rules.chill_max_slow_percent / 100.0


## Farbton: eingefroren oder unterkühlt aus den Regeln, sonst Weiß.
func get_tint() -> Color:
	if is_frozen():
		return _rules.freeze_tint
	if is_chilled():
		return _rules.chill_tint
	return Color.WHITE


## Lässt Einfrieren, Sperre und Abklingen laufen (das gedeckelte Delta in Millisekunden); ein langes
## Bild taut auf und zählt den Rest schon für die Sperre.
func advance(delta_ms: float) -> void:
	var remaining_ms := delta_ms
	if is_frozen() and is_permanent:
		# Der Eisblock wächst zu Ende und bleibt dann stehen.
		freeze_remaining_ms = maxf(freeze_remaining_ms - remaining_ms, PERMANENT_REST_MS)
		return
	if is_frozen():
		freeze_remaining_ms -= remaining_ms
		if freeze_remaining_ms > 0.0:
			return
		remaining_ms = -freeze_remaining_ms
		freeze_remaining_ms = 0.0
		chill = 0.0
		immunity_remaining_ms = _get_immunity_ms()
		_has_thawed = true
	immunity_remaining_ms = maxf(0.0, immunity_remaining_ms - remaining_ms)
	if chill <= 0.0:
		return
	_since_frost_hit_ms += remaining_ms
	var decaying_ms := clampf(_since_frost_hit_ms - _rules.chill_decay_delay_ms, 0.0, remaining_ms)
	chill = maxf(0.0, chill - _rules.chill_decay_per_s * _decay_factor * decaying_ms / 1000.0)
