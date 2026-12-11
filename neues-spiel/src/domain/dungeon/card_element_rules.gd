class_name CardElementRules
extends RefCounted
## Was die Element-Karten (PRD Karten, Builds und Entwicklungen 8.1) an Brand und Schock ändern,
## aufsummiert aus den gewählten `CardElementEffect`. Sie gelten für jede Quelle ihres Elements im
## Lauf; angewandt werden sie am Treffer und am Tod eines Gegners (`CardElementEffects`).

## Langer Brand: so viele Millisekunden brennt ein Brand länger.
var burn_extra_ms: float = 0.0
## Ausdauer: Jeder Zustand hält so viel Prozent länger.
var status_duration_percent: float = 0.0
## Klirrende Kälte: so viel Prozent mehr Kälteaufbau.
var chill_power_percent: float = 0.0
## Tiefschlaf: so viele Millisekunden länger eingefroren.
var freeze_extra_ms: float = 0.0
## Splittertod: so viele Ziele, Anteil des tödlichen Treffers in Prozent, Umkreis.
var shatter_death_targets: int = 0
var shatter_death_percent: float = 0.0
var shatter_death_radius_px: float = 0.0
## Permafrost: Eingefrorene (außer Elite) bleiben bis zum Tod eingefroren.
var permafrost: bool = false
## Thermoschock: Anteil des Feuertreffers in Prozent (0 = ohne) und Umkreis der Fläche.
var thermal_shock_percent: float = 0.0
var thermal_shock_radius_px: float = 0.0
## Flugfeuer: auf so viele Gegner springt der Brand eines brennend Gestorbenen über; 0 = nie.
var flying_fire_targets: int = 0
## Flugfeuer: Umkreis um den Toten.
var flying_fire_radius_px: float = 0.0
## Aschenexplosion: Umkreis der Explosion eines am Brand Gestorbenen; 0 = keine.
var ash_radius_px: float = 0.0
## Aschenexplosion: Schaden in Prozent des Brand-Takts mal `ash_tick_count`.
var ash_percent: float = 0.0
## Aschenexplosion: so viele Brand-Takte zählt die Explosion.
var ash_tick_count: int = 10
## Starkstrom: Schockstärke in Prozent mehr.
var shock_power_percent: float = 0.0
## Kurzschluss: auf so viele Gegner entlädt ein geschockt Gestorbener einen Blitz; 0 = nie.
var short_circuit_targets: int = 0
## Kurzschluss: Schaden in Prozent des tödlichen Treffers.
var short_circuit_percent: float = 0.0
## Kurzschluss: Umkreis, in dem er Ziele sucht.
var short_circuit_radius_px: float = 0.0
## Stromfluss: auf so viele Gegner springt ein frischer Schock über; 0 = nie.
var current_flow_targets: int = 0
## Stromfluss: Umkreis um den Geschockten.
var current_flow_radius_px: float = 0.0
## Stromfluss: Stärke des übergesprungenen Schocks als Anteil (0,5 = halb).
var current_flow_share: float = 0.0
## Pfad Glutseele (PRD 10.2): der Brand so viel Prozent stärker (Schaden je Sekunde).
var burn_power_percent: float = 0.0
## Plasma: Umkreis, in dem ein brennender Geschockter andere anzündet; 0 = keine Reaktion.
var plasma_radius_px: float = 0.0
## Plasma: so oft wird geprüft, wer einen brennenden Geschockten berührt (Millisekunden).
var plasma_check_ms: float = 250.0
## Wandelkarte (PRD 8.3): Treffer des Start-Zaubers mit diesem Element tragen auch das zweite;
## `NONE` = keine Wandelkarte.
var shift_from_element: Element.Kind = Element.Kind.NONE
var shift_to_element: Element.Kind = Element.Kind.NONE
## Wandelkarte: Anteil des Schadens, der gegen die Resistenz des zweiten Elements zählt (0,4).
var shift_share: float = 0.0
## Wandelkarte: Stärke des zweiten Zustands als Anteil (0,4).
var shift_status_share: float = 0.0


## Gibt es überhaupt eine Element-Karte?
func is_empty() -> bool:
	return (
		burn_extra_ms == 0.0
		and burn_power_percent == 0.0
		and flying_fire_targets == 0
		and ash_radius_px == 0.0
		and shock_power_percent == 0.0
		and short_circuit_targets == 0
		and current_flow_targets == 0
		and plasma_radius_px == 0.0
		and status_duration_percent == 0.0
		and chill_power_percent == 0.0
		and freeze_extra_ms == 0.0
		and shatter_death_targets == 0
		and thermal_shock_percent == 0.0
		and not permafrost
		and shift_to_element == Element.Kind.NONE
	)
