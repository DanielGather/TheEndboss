@abstract class_name InstantArenaSpell
extends ArenaSpell
## Ein Start-Zauber ohne Flug im Boss-Kampf ("Wurf ohne Flug", PRD Kettenblitz/Pulsschlag 4.3): Den
## Wurf, den die Cast-Animation freigibt, wertet der `PlayerSpellcaster` im nächsten Frame mit
## dessen Zielen aus (`strike`); er verlässt die Arena nie (kein Fehlschuss, der Warlock heilt sich
## nicht an ihm). Kettenblitz und Pulsschlag sind solche Zauber; der Feuerball fliegt.
##
## Abklingzeit, Schussrhythmus (Salve), Blinkfeuer und Seelenernte (je Treffer ein Stapel) hält die
## Klasse selbst; die Features der Schlüsselknoten und Runen (`BossFireballBoost`: Schaden,
## Abklingzeit, Salve, Blinkfeuer, Seelenernte, Element) gelten wie beim Feuerball. Zustand eines
## Kampfs.

var _boost: BossFireballBoost
var _cooldown: AbilityCooldown = AbilityCooldown.new()
## Der Schussrhythmus (gleichmäßig oder die Salve eines Stabs).
var _pattern: CastPattern = CastPattern.new()
var _blink_crits: BlinkCritShots = BlinkCritShots.create(0)
var _soul_harvest: SoulHarvestStacks = SoulHarvestStacks.create(null)

## Ein Wurf von `origin` (siehe `get_origin`) zum Zielpunkt `aim_point` mit den Werten aus den
## Endwerten (`stats`, Regel 9). Gibt die Einschläge zurück (`target_index` zeigt in `targets`);
## leer, wenn nichts getroffen wird.
@abstract func strike(
	origin: Vector2,
	aim_point: Vector2,
	targets: Array[CombatTarget],
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[SpellImpact]


## Von wo der Wurf ausgeht: von der Stabspitze `muzzle` (im Käfig höchstens auf dessen Rand) oder
## von der Mitte der Figur `body_center`. Ohne Eigenes die Stabspitze.
func get_origin(muzzle: Vector2, _body_center: Vector2) -> Vector2:
	return muzzle


func can_cast() -> bool:
	return _cooldown.is_ready()


func start_cooldown(cooldown_reduction: float) -> void:
	_cooldown.start_ms(
		_pattern.next_cooldown_ms(
			get_cooldown_duration_ms(cooldown_reduction),
			_boost.volley_shots,
			_boost.volley_interval_ms
		)
	)


func get_cooldown() -> AbilityCooldown:
	return _cooldown


func get_cooldown_duration_ms(cooldown_reduction: float) -> float:
	return (
		Cooldown.calculate_cooldown_ms(get_base_cooldown_s(), cooldown_reduction)
		* _boost.cooldown_multiplier
	)


func get_boost() -> BossFireballBoost:
	return _boost


func on_blink() -> void:
	_blink_crits.on_blink()


func advance(delta_ms: float) -> void:
	_cooldown.tick(delta_ms)
	_soul_harvest.advance(delta_ms)


## Ein Frame des liegenden Bodens (Rune Verweilen): die fälligen Takte an `targets` (Ziel und
## Schaden; die Stelle setzt die Arena). Ohne Boden leer.
func advance_ground(
	_delta_ms: float, _targets: Array[CombatTarget]
) -> Array[BossConditions.BurnTick]:
	return [] as Array[BossConditions.BurnTick]


## Der Boden, der gerade brennt (für die Ansicht); ohne leer.
func get_ground() -> Array[EmberPuddle]:
	return [] as Array[EmberPuddle]


## Setzt die Features der Schlüsselknoten und Runen (beim Erzeugen der Unterklasse).
func _use_boost(boost: BossFireballBoost) -> void:
	_boost = boost
	_blink_crits = BlinkCritShots.create(boost.crit_shots_after_blink)
	_soul_harvest = SoulHarvestStacks.create(boost.soul_harvest)


## Die Werte eines Wurfs: mit den Features (`BossFireballBoost`), Blinkfeuer (verbraucht einen
## Wurf: Krit-Chance 100 %) und dem Faktor der Seelenernte auf den Schaden.
func _take_strike_stats(stats: SpellCombatStats) -> SpellCombatStats:
	var boosted := _boost.apply_to_stats(stats, _blink_crits.take_shot())
	return SpellCombatStats.create(
		boosted.damage * _soul_harvest.get_damage_factor(),
		boosted.crit_chance,
		boosted.crit_damage,
		boosted.cooldown_reduction
	)


## Seelenernte im Boss-Kampf: jeder Treffer ein Stapel.
func _harvest(hit_count: int) -> void:
	_soul_harvest.add(hit_count)
