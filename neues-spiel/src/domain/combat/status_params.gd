class_name StatusParams
extends RefCounted
## Die fertigen Zahlen des Zustands, den ein Treffer auflegt (PRD Elemente und Zustände 6.1): die
## Grundwerte aus der `StatusEffectConfig`, dazu die Zuschläge der Quelle (Feuerball-Talente
## "Brand" und "Lauffeuer"). So hängt der Zustand am Gegner nicht an den Talenten. Bisher nur der
## Brand (Feuer). Nach `create_burn` nie verändert.

## Das Element des Zustands (FIRE = Brand).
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


## Der Zustand, den dieser Treffer auflegt, oder `null`, wenn er keinen auflegt: Nur Feuer legt
## bisher etwas auf (den Brand); Takte (`is_burn`: Brand, Feuerpfützen, Aschefelder) legen nichts
## auf. Die Feuerball-Talente des Treffers verstärken den Brand (Zuschlag) und lassen ihn springen.
static func for_hit(config: StatusEffectConfig, hit: AbilityHit) -> StatusParams:
	if hit.is_burn or hit.element != Element.Kind.FIRE:
		return null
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
		percent,
		config.burn_tick_ms,
		config.burn_lifesteal_coefficient,
		config.burn_tint,
		spread_count,
		spread_radius_px
	)
