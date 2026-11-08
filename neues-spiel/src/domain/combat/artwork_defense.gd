class_name ArtworkDefense
extends RefCounted
## Die Kunstwerk-Effekte, die die Spielfigur schützen (PRD Crafting-Qualität 5.2 und 5.3):
## Funkenschild (Ladungen, die Treffer statt Schaden aufnehmen) und Phönixfeder (einmal pro Lauf
## überlebt die Figur den Tod). Reine Entscheidung (Regel 5): Der Zustand (Ladungen, Fenster,
## verbrauchte Feder) gehört zu einem Lauf, Dungeon und Boss-Arena rufen `absorb_hit` vor dem
## Schaden und `try_revive` nach dem Tod und führen aus, was sie melden. Alle Zahlen stehen in den
## Effekt-Configs.

var _shield: SparkShieldEffectDef = null
var _feather: PhoenixFeatherEffectDef = null
var _charges: int = 0
var _is_feather_used: bool = false
var _shield_invulnerability_ms: float = 0.0
var _recharge_elapsed_ms: float = 0.0


## Die Schutz-Effekte dieses Sets; ohne einen von beiden bleibt der Teil leer. Das Funkenschild
## startet mit allen Ladungen.
static func create(effect_set: ArtworkEffectSet) -> ArtworkDefense:
	var defense := ArtworkDefense.new()
	for effect in effect_set.get_effects():
		if effect is SparkShieldEffectDef:
			defense._shield = effect
			defense._charges = defense._shield.charges
		elif effect is PhoenixFeatherEffectDef:
			defense._feather = effect
	return defense


func has_shield() -> bool:
	return _shield != null


func has_feather() -> bool:
	return _feather != null


## Die Ladungen, die das Funkenschild noch hat (0 ohne Funkenschild).
func get_charges() -> int:
	return _charges


## Die Ladungen zu Beginn des Laufs (0 ohne Funkenschild).
func get_max_charges() -> int:
	return _shield.charges if _shield != null else 0


## Ist die Phönixfeder da und noch nicht verbraucht?
func is_feather_ready() -> bool:
	return _feather != null and not _is_feather_used


func is_feather_used() -> bool:
	return _is_feather_used


## Lässt Zeit vergehen: Das Fenster nach dem Absorbieren läuft ab, und mit `recharge_interval_s`
## lädt alle so viele Sekunden eine Ladung nach (nie über die Anfangsladungen).
func tick(delta_ms: float) -> void:
	_shield_invulnerability_ms = maxf(0.0, _shield_invulnerability_ms - delta_ms)
	if _shield == null or _shield.recharge_interval_s <= 0.0 or _charges >= _shield.charges:
		return
	_recharge_elapsed_ms += delta_ms
	var interval_ms := _shield.recharge_interval_s * 1000.0
	while _recharge_elapsed_ms >= interval_ms and _charges < _shield.charges:
		_recharge_elapsed_ms -= interval_ms
		_charges += 1


## Ein Treffer, der Schaden machen würde: Nimmt das Funkenschild ihn auf? Mit einer Ladung ja (sie
## wird verbraucht, danach ist die Figur kurz unverwundbar); im Fenster danach ebenfalls, ohne
## weitere Ladung. Ohne Funkenschild oder ohne Ladung nein, der Schaden gilt.
func absorb_hit() -> bool:
	if _shield == null:
		return false
	if _shield_invulnerability_ms > 0.0:
		return true
	if _charges <= 0:
		return false
	_charges -= 1
	_recharge_elapsed_ms = 0.0
	_shield_invulnerability_ms = float(_shield.invulnerability_after_absorb_ms)
	return true


## Greift die Phönixfeder jetzt? Wenn sie da, nicht verbraucht und die Figur tot ist. Gibt dann die
## Wiederbelebung zurück (Leben, Unverwundbarkeit sind schon gesetzt) und merkt die Feder als
## verbraucht, sonst `null`. `attack_damage` ist der Angriffsschaden der Figur pro Treffer.
func try_revive(vitals: PlayerVitals, attack_damage: float) -> PhoenixFeatherRevive:
	if not is_feather_ready() or vitals.is_alive():
		return null
	_is_feather_used = true
	vitals.revive(_feather.revive_hp_fraction)
	vitals.grant_invulnerability(float(_feather.invulnerability_ms))
	return PhoenixFeatherRevive.create_feather(
		_feather.explosion_radius,
		attack_damage * _feather.explosion_damage_factor,
		_feather.lifesteal_coefficient
	)
