class_name StatusParams
extends RefCounted
## Die fertigen Zahlen des Zustands, den ein Treffer auflegt (PRD Elemente und Zustände 6.1): die
## Grundwerte aus der `StatusEffectConfig`, dazu die Zuschläge der Quelle (Feuerball-Talente
## "Brand" und "Lauffeuer"). So hängt der Zustand am Gegner nicht an den Talenten. Feuer legt den
## Brand auf, Frost Kälte, Blitz den Schock. Nach `create_*` nie verändert.

## Das Element des Zustands (FIRE = Brand, FROST = Kälte, LIGHTNING = Schock).
var element: Element.Kind = Element.Kind.NONE
## Brand: wie lange der Gegner brennt (ms).
var duration_ms: float = 0.0
## Brand: Schaden je Sekunde in Prozent des entzündenden Treffers.
var damage_per_s_percent: float = 0.0
## Brand: Abstand der Schadenstakte (ms).
var tick_ms: float = 0.0
## Brand: wie stark der Brandschaden Lebensraub auslöst (1 = voll).
var lifesteal_coefficient: float = 0.0
## Brand: Farbton des brennenden Gegners.
var tint: Color = Color.WHITE
## Lauffeuer: auf so viele Nachbarn in `spread_radius_px` springt der Brand beim Tod; 0 = gar nicht.
var spread_count: int = 0
var spread_radius_px: float = 0.0
## Kälte: Kälte je Treffer = Schaden / maximales Leben des Gegners × dieser Wert.
var chill_buildup_factor: float = 0.0
## Schock: so viel Prozent mehr Schaden machen Krits auf den geschockten Gegner.
var shock_crit_damage_bonus_percent: float = 0.0
## Kälte und Schock: die übrigen Regeln aus der Config (Verlangsamung, Abklingen, Einfrieren, Dauer,
## Farbtöne), die keine Quelle verändert.
var rules: StatusEffectConfig = null


static func create_burn(
	burn_duration_ms: float,
	burn_damage_per_s_percent: float,
	burn_tick_ms: float,
	burn_lifesteal_coefficient: float,
	burn_tint: Color,
	burn_spread_count: int = 0,
	burn_spread_radius_px: float = 0.0
) -> StatusParams:
	var params := StatusParams.new()
	params.element = Element.Kind.FIRE
	params.duration_ms = burn_duration_ms
	params.damage_per_s_percent = burn_damage_per_s_percent
	params.tick_ms = burn_tick_ms
	params.lifesteal_coefficient = burn_lifesteal_coefficient
	params.tint = burn_tint
	params.spread_count = burn_spread_count
	params.spread_radius_px = burn_spread_radius_px
	return params


## Kälte (Frost) mit diesem Faktor und den Regeln aus `config`.
static func create_chill(config: StatusEffectConfig, buildup_factor: float) -> StatusParams:
	var params := StatusParams.new()
	params.element = Element.Kind.FROST
	params.chill_buildup_factor = buildup_factor
	params.rules = config
	return params


## Schock (Blitz) mit diesem Krit-Zuschlag und den Regeln aus `config`.
static func create_shock(
	config: StatusEffectConfig, crit_damage_bonus_percent: float
) -> StatusParams:
	var params := StatusParams.new()
	params.element = Element.Kind.LIGHTNING
	params.shock_crit_damage_bonus_percent = crit_damage_bonus_percent
	params.rules = config
	return params


## Der Zustand, den dieser Treffer auflegt, oder `null`, wenn er keinen auflegt: Feuer den Brand,
## Frost Kälte, Blitz den Schock; Treffer ohne Element und Takte (`is_burn`: Brand, Feuerpfützen,
## Aschefelder) nichts. Die Feuerball-Talente des Treffers verstärken den Brand (Zuschlag) und
## lassen ihn springen. `status_power` ist die Zustandsstärke dieses Treffers (0,5 = +50 %, PRD
## 8.2): Sie vervielfacht den Brand-Schaden (Grundwert und Zuschlag), die Kälte je Treffer und den
## Krit-Zuschlag des Schocks, im Moment des Auflegens.
static func for_hit(
	config: StatusEffectConfig, hit: AbilityHit, status_power: float = 0.0
) -> StatusParams:
	if hit.is_burn:
		return null
	var power_factor := 1.0 + status_power
	match hit.element:
		Element.Kind.FROST:
			return create_chill(config, config.chill_buildup_factor * power_factor)
		Element.Kind.LIGHTNING:
			return create_shock(config, config.shock_crit_damage_bonus_percent * power_factor)
		Element.Kind.FIRE:
			return _burn_for_hit(config, hit, power_factor)
	return null


## Der Brand eines Feuer-Treffers: Grundwert plus Zuschlag und Lauffeuer der Feuerball-Talente, mal
## `power_factor` (Zustandsstärke).
static func _burn_for_hit(
	config: StatusEffectConfig, hit: AbilityHit, power_factor: float
) -> StatusParams:
	var percent := config.burn_base_damage_per_s_percent
	var spread_count := 0
	var spread_radius_px := 0.0
	if hit.talents != null:
		percent += hit.talents.burn_bonus_damage_per_s_percent
		if hit.talents.spreading_fire != null:
			spread_count = hit.talents.spreading_fire.target_count
			spread_radius_px = hit.talents.spreading_fire.radius_px
	return create_burn(
		config.burn_duration_ms,
		percent * power_factor,
		config.burn_tick_ms,
		config.burn_lifesteal_coefficient,
		config.burn_tint,
		spread_count,
		spread_radius_px
	)
