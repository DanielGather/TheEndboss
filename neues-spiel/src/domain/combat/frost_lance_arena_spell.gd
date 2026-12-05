class_name FrostLanceArenaSpell
extends ArenaSpell
## Die Frostlanze als Start-Zauber im Boss-Kampf (PRD Zauber, Auslöser, Runenwörter 4.1). Sie fliegt
## mit der Waffe des Feuerballs (`BossFireballVolley`, die die `FireballWeapon` zeigt), also mit
## allen Projektil-Runen, Kunstwerken der Geschosse und Fehlschüssen: Verlässt eine Lanze die Arena,
## ohne zu treffen, heilt sie Warlock und Deathknight wie ein Feuerball. Eigen sind ihr Tempo und
## Basis-Abklingzeit (eine eigene Salve mit den Werten der Config), Schaden, Durchschlag, Element
## Frost, doppelte Frostleiste und Zersplittern (`apply_lance`); was sie am Ziel anrichten, wendet
## `BossArenaConditions` an. Wie `FireballArenaSpell` liest sie alles bei jedem Aufruf aus ihrer
## Salve.

var _volley: BossFireballVolley


static func create(volley: BossFireballVolley) -> FrostLanceArenaSpell:
	var spell := FrostLanceArenaSpell.new()
	spell._volley = volley
	return spell


## Die Salve der Lanze nach dem Vorbild der Salve des Feuerballs (`fireball_volley`: Trefferradius
## und Rand der Arena, Kunstwerke, Meisterschaften): Tempo und Basis-Abklingzeit aus `config`, die
## Features `boost` (Runen und Schlüsselknoten, Element Frost) mit den Werten der Lanze.
static func build_volley(
	fireball_volley: BossFireballVolley, config: FrostLanceConfig, boost: BossFireballBoost
) -> BossFireballVolley:
	var flight_config := fireball_volley.config.duplicate() as FireballConfig
	flight_config.projectile_speed = config.projectile_speed_px
	flight_config.base_cooldown_s = config.base_cooldown_ms / 1000.0
	var volley := BossFireballVolley.create(flight_config)
	volley.effects = fireball_volley.effects
	volley.specialization = fireball_volley.specialization
	apply_lance(boost, config)
	volley.boost = boost
	volley.blink_crits = BlinkCritShots.create(boost.crit_shots_after_blink)
	return volley


## Die Werte der Lanze in den Features: Schaden mal `base_damage_factor`, Durchschlag dazu, Faktor
## auf die Frostleiste und Zersplittern.
static func apply_lance(boost: BossFireballBoost, config: FrostLanceConfig) -> void:
	boost.damage_factor *= config.base_damage_factor
	boost.pierce_hits += config.pierce_count
	boost.chill_factor = config.chill_factor
	boost.shatter_share = config.shatter_damage_percent / 100.0
	boost.shatter_radius_px = config.shatter_radius_px
	boost.is_lance = true


func can_cast() -> bool:
	return _volley.can_throw()


func start_cooldown(cooldown_reduction: float) -> void:
	_volley.start_cooldown(cooldown_reduction)


func get_cooldown() -> AbilityCooldown:
	return _volley.get_cooldown()


func get_cooldown_duration_ms(cooldown_reduction: float) -> float:
	return _volley.get_cooldown_duration_ms(cooldown_reduction)


func get_base_cooldown_s() -> float:
	return _volley.config.base_cooldown_s


func get_boost() -> BossFireballBoost:
	return _volley.boost


func on_blink() -> void:
	_volley.blink_crits.on_blink()


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.FROST_LANCE
