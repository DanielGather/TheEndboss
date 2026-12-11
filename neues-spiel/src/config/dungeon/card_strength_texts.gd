class_name CardStrengthTexts
extends Resource
## Die Stärke-Texte der Karten aus dem PRD Karten, Builds und Entwicklungen (Mehr-Topf, Preise,
## Bedingungs-Karten). Ein eigener Teil der `UpgradeStrengthTexts`, damit deren Datei nicht weiter
## wächst. Platzhalter wie dort: `{percent}`, `{amount}`, `{count}`, `{threshold}`.

@export_group("Mehr-Topf und Preise")
## Topf „mehr Schaden“ (multiplikativ, PRD 4.7); Platzhalter `{percent}`.
@export var more_damage_format: String = "{percent} % mehr Schaden"
## Pakt Lebenspakt: weniger Heilung; Platzhalter `{percent}` (der Abzug).
@export var healing_factor_format: String = "Heilung −{percent} %"
## Schlüsselstein Gewitterherz; Platzhalter `{percent}` (Verlust je Sprung).
@export var storm_heart_format: String = "Ketten springen unbegrenzt, −{percent} % je Sprung"
## Schlüsselstein Kritischer Fokus; Platzhalter `{points}`.
@export
var crit_focus_format: String = "Keine Krits; je Punkt Krit-Chance {points} Punkte mehr Schaden"
## Pfad Hüter; Platzhalter `{factor}`.
@export var standing_aura_format: String = "Im Stand ×{factor} Aura-Radius"
## Zusatz, wenn der Bonus nur mit einem einzigen Element gilt (Reinheit).
@export var single_element_suffix: String = ", solange alle Fähigkeiten ein Element haben"
## Preis: ein Geschoss, ein Begleiter und eine Falle weniger (Einzahl); Platzhalter `{count}`.
@export var fewer_projectile_format: String = "−{count} Geschoss, Begleiter, Falle (nie unter 1)"
## Preis: mehrere Geschosse, Begleiter und Fallen weniger (Mehrzahl); Platzhalter `{count}`.
@export var fewer_projectiles_format: String = "−{count} Geschosse, Begleiter, Fallen (nie unter 1)"
## Preis: weniger maximales Leben; Platzhalter `{percent}`.
@export var max_life_price_format: String = "−{percent} % maximales Leben"

@export_group("Bedingungen am Treffer")
## Schwelbrand; Platzhalter `{amount}`.
@export var damage_vs_burning_format: String = "+{amount} % erhöhter Schaden gegen Brennende"
## Hinrichtung; Platzhalter `{amount}` und `{threshold}`.
@export var low_life_format: String = "+{amount} % erhöhter Schaden unter {threshold} % Leben"
## Spannungsspitze; Platzhalter `{amount}`.
@export var crit_vs_shocked_format: String = "+{amount} Punkte Krit-Chance gegen Geschockte"
## Frostbiss; Platzhalter `{amount}`.
@export var damage_vs_frozen_format: String = "+{amount} % erhöhter Schaden gegen Eingefrorene"
## Sprödbruch; Platzhalter `{amount}`.
@export var crit_vs_frozen_format: String = "+{amount} Punkte Krit-Schaden gegen Eingefrorene"
## Auftakt.
@export var first_hit_crit_text: String = "Der erste Treffer auf jeden Gegner ist kritisch"
## Funkenzünder; Platzhalter `{amount}` (Faktor).
@export var crit_status_format: String = "Krits legen Zustände {amount}-mal so stark auf"
## Lebensfunke; Platzhalter `{amount}` (Faktor).
@export var crit_lifesteal_format: String = "Lebensraub bei Krits {amount}-mal so hoch"

@export_group("Zauberkarten")
## Die Werte der `SpellCardStatEffect` in der Reihenfolge ihrer `Stat` (Zustandsstärke, Aufheizen,
## Zeit bis scharf, Angriffstempo); Platzhalter `{percent}` (ohne Vorzeichen).
@export var spell_card_formats: Array[String] = [
	"+{percent} % Zustandsstärke",
	"Heizt {percent} % schneller auf",
	"Minen {percent} % schneller scharf",
	"Geister greifen {percent} % schneller an",
]

@export_group("Mechanik-Karten")
## Mehrfachschuss, ein Geschoss; Platzhalter `{count}`.
@export var extra_projectile_format: String = "+{count} Geschoss je Wurf"
## Mehrfachschuss, mehrere Geschosse; Platzhalter `{count}`.
@export var extra_projectiles_format: String = "+{count} Geschosse je Wurf"
## Gabelung; Platzhalter `{count}` (Zahl der Äste mehr).
@export var fork_format: String = "Der erste Sprung teilt sich (+{count} Ast)"
## Kettenwucht; Platzhalter `{percent}`.
@export var jump_growth_format: String = "Jeder Sprung +{percent} % stärker als der davor"
## Prellschuss; Platzhalter `{count}` (Einzahl).
@export var bounce_format: String = "Geschosse prallen {count}-mal ab (mit Abpraller doppelt)"
## Spürsinn; Platzhalter `{amount}` (Grad je Sekunde).
@export var seek_format: String = "Geschosse lenken {amount}° je s (mit Zielsuche doppelt)"
## Wirbelsog; Platzhalter `{amount}`.
@export var area_pull_format: String = "Flächen ziehen {amount} px zur Mitte (mit Strudel doppelt)"
## Bebenecho; Platzhalter `{percent}` und `{seconds}`.
@export var area_echo_format: String = "Flächen wiederholen sich nach {seconds} s mit {percent} %"
## Fernsprung; Platzhalter `{amount}`.
@export var jump_range_format: String = "+{amount} % Sprungweite"
## Rückkopplung; Platzhalter `{amount}`.
@export var feedback_format: String = "Heilt {amount} % Leben je getroffenem Gegner"
## Zweite Schicht; Platzhalter `{percent}`.
@export var second_layer_format: String = "Zweiter Ring außen mit {percent} % Schaden"
## Vergeltung; Platzhalter `{seconds}`.
@export
var retaliation_format: String = "Nahkampftreffer: sofort ein Takt (höchstens alle {seconds} s)"
## Zähe Luft; Platzhalter `{amount}`.
@export var aura_slow_format: String = "Gegner in der Aura {amount} % langsamer"
## Hitzeschub; Platzhalter `{amount}`, `{seconds}` und `{percent}` (Grenze).
@export var buildup_format: String = "+{amount} % je {seconds} s am Ziel, höchstens {percent} %"
## Breiter Strahl; Platzhalter `{amount}` (Breite) und `{percent}`.
@export var beam_width_format: String = "Strahl {amount} px breit, Linie {percent} %"
## Strahlteilung; Platzhalter `{count}` und `{seconds}`.
@export var beam_split_format: String = "Zieltod: {seconds} s lang {count} Strahl mehr"
## Verstärkung; Platzhalter `{count}`.
@export var companion_extra_format: String = "+{count} Begleiter"
## Elementerbe; Platzhalter `{amount}`.
@export var companion_status_format: String = "Zustand der Begleiter +{amount} %"
## Glutzerfall; Platzhalter `{percent}` und `{amount}` (Umkreis).
@export var companion_burst_format: String = "Erlöschen: Explosion {percent} % ({amount} px)"
## Fallenvorrat; Platzhalter `{count}`.
@export var trap_extra_format: String = "+{count} Falle gleichzeitig"
## Funkenstrecke; Platzhalter `{amount}` (Umkreis).
@export var trap_chain_format: String = "Fallen zünden mit (Umkreis {amount})"
## Minenleger.
@export var blink_trap_format: String = "Blink legt eine Falle"

@export_group("Element-Karten")
## Langer Brand; Platzhalter `{seconds}`.
@export var burn_duration_format: String = "Brand +{seconds} s"
## Flugfeuer; Platzhalter `{count}` und `{radius}`.
@export var flying_fire_format: String = "Brandtod: Brand springt auf {count} Gegner ({radius} px)"
## Aschenexplosion; Platzhalter `{factor}` und `{radius}`.
@export var ash_explosion_format: String = "Brandtod: Explosion mit {factor}× Takt ({radius} px)"
## Starkstrom; Platzhalter `{amount}`.
@export var shock_power_format: String = "Schock +{amount} % stärker"
## Kurzschluss; Platzhalter `{count}` und `{amount}`.
@export var short_circuit_format: String = "Schocktod: Blitz auf {count} Gegner mit {amount} %"
## Stromfluss; Platzhalter `{count}` und `{amount}`.
@export var current_flow_format: String = "Schock springt auf {count} Gegner ({amount} % Stärke)"
## Plasma (Reaktion); Platzhalter `{radius}`.
@export var plasma_format: String = "Brennende Geschockte zünden alles im Umkreis {radius} an"
## Pfad Glutseele: Brand stärker; Platzhalter `{amount}`.
@export var burn_power_format: String = "Brand +{amount} % stärker"
## Ausdauer; Platzhalter `{amount}`.
@export var status_duration_format: String = "Zustände {amount} % länger"
## Klirrende Kälte; Platzhalter `{amount}`.
@export var chill_power_format: String = "Kälte +{amount} % stärker"
## Tiefschlaf; Platzhalter `{seconds}`.
@export var freeze_duration_format: String = "Einfrieren +{seconds} s"
## Thermoschock; Platzhalter `{amount}` und `{radius}`.
@export var thermal_shock_format: String = "Feuer auf Eingefrorene: {amount} % im Umkreis {radius}"
## Permafrost.
@export var permafrost_text: String = "Eingefrorene bleiben bis zum Tod eingefroren"
## Supraleiter.
@export var superconductor_text: String = "Ketten springen frei zwischen Eingefrorenen"
## Splittertod; Platzhalter `{count}` und `{amount}`.
@export var shatter_death_format: String = "Frosttod: Scherben auf {count} Gegner mit {amount} %"
## Wandelkarte; Platzhalter `{share}`, `{status}` (Prozent) und `{element}` (das zweite Element).
@export var element_shift_format: String = "{share} % Schaden als {element}, Zustand {status} %"

@export_group("Zauberkarten und Entwicklungen")
## Hitzekern; Platzhalter `{amount}`.
@export var fireball_area_format: String = "+{amount} % Fläche des Feuerballs"
## Zweig mit einem weiteren Startziel; Platzhalter `{count}`.
@export var start_target_format: String = "+{count} Startziel"
## Zweig mit mehreren weiteren Startzielen; Platzhalter `{count}`.
@export var start_targets_format: String = "+{count} Startziele"
## Feuerkranz; Platzhalter `{count}` und `{amount}`.
@export var fire_ring_format: String = "{count} Glutkugeln, je {amount} % Schaden"
## Salvenfeuer; Platzhalter `{count}` und `{more}` (Prozent mehr Würfe).
@export var salvo_format: String = "{count} Würfe je Salve, {more} % mehr Würfe"
## Trommelfeuer; Platzhalter `{count}`, `{more}` und `{ramp}`.
@export var salvo_ramp_format: String = "{count} Würfe je Salve, {more} % mehr Würfe, je +{ramp} %"
## Himmelsfeuer mit jedem n-ten Wurf; Platzhalter `{nth}` und `{amount}`.
@export var sky_fire_format: String = "Jeder {nth}. Wurf auch von oben, {amount} %"
## Feuerregen (jeder Wurf); Platzhalter `{amount}`.
@export var sky_fire_every_format: String = "Jeder Wurf auch von oben, {amount} %"
## Eine Blitzkugel; Platzhalter `{amount}`.
@export var ball_lightning_format: String = "1 Blitzkugel, {amount} % Schaden"
## Mehrere Blitzkugeln; Platzhalter `{count}` und `{amount}`.
@export var ball_lightnings_format: String = "{count} Blitzkugeln, je {amount} % Schaden"
## Dauerentladung; Platzhalter `{rate}` und `{amount}`.
@export var discharge_format: String = "{rate}-mal so oft, je {amount} % Schaden"
## Sturmgewitter; Platzhalter `{rate}` und `{amount}`.
@export var discharge_spread_format: String = "{rate}-mal so oft, je {amount} %, wechselnde Ziele"
## Leiterbahn; Platzhalter `{amount}` und `{max}`.
@export var conductor_format: String = "Tod nach Treffer: Kette mit {amount} % (höchstens {max}/s)"
## Kaskade; Platzhalter `{amount}` und `{max}`.
@export var cascade_format: String = "Ketten lösen Ketten aus, {amount} % (höchstens {max}/s)"
## Die Träger aus Phase B je Schlüssel (`SpellEvolutionEffect.get_text_key`); Platzhalter
## `{count}`, `{amount}`, `{nth}`, `{max}`, `{rate}`, `{interval}` (Sekunden), `{inside}`
## (Prozent im Steinkreis), `{step}` (Einheiten je Schrittpuls) und `{window}` (Sekunden).
@export var evolution_formats: Dictionary[String, String] = {
	"ice_mirror": "1 Eisspiegel, {amount} % Schaden",
	"ice_mirrors": "{count} Eisspiegel, je {amount} % Schaden",
	"cold_store": "Bis {count} Lanzen alle {interval} s, je {amount} %",
	"ice_rain": "Jede {nth}. Lanze auch von oben, {amount} %",
	"ice_rain_every": "Jede Lanze auch von oben, {amount} %",
	"pulse_stone": "Bis {count} Pulssteine, je {amount} %",
	"pulse_stone_circle": "Bis {count} Pulssteine, je {amount} %, im Kreis {inside} %",
	"step_pulse": "Puls je {step} px gelaufen, sonst halb so oft",
	"march_beat": "Puls je {step} px gelaufen, Blink löst {count} Pulse aus",
	"far_pulse": "Jeder {nth}. Puls an der größten Gruppe",
	"pulse_rain": "Jeder Puls auch an der größten Gruppe, {amount} %",
	"rune_golem": "1 Runenträger legt jede {nth}. Mine",
	"rune_golems": "{count} Runenträger legen jede Mine",
	"mine_carpet": "{count} Minen auf einmal in einer Linie, je {amount} %",
	"mine_belt": "Zwei Linien aus je {count} Minen, je {amount} %",
	"corpse_rune": "Minen-Kill legt eine Mine mit {amount} % (höchstens {max}/s)",
	"chain_field": "Minen-Kill legt eine Mine mit {amount} %, auch Folgeminen ({max}/s)",
	"glow_tower": "Bis {count} Gluttürme, je {amount} %",
	"tower_chain": "Bis {count} Gluttürme, je {amount} %, Linien {inside} %",
	"heat_bursts": "Stöße von {window} s mit voller Hitze",
	"lasting_glow": "Stöße von {window} s, die Hitze bleibt",
	"glow_pillar": "Alle {interval} s eine Glutsäule, {amount} %",
	"pillar_field": "Alle {interval} s {count} Glutsäulen, je {amount} %",
	"spirit_hort": "Ein Geisterhort ruft bis {max} Geister, je {amount} %",
	"spirit_castle": "{count} Geisterhorte rufen bis {max} Geister, je {amount} %",
	"spirit_charge": "Alle Geister stoßen gemeinsam, je {amount} %",
	"storm_charge": "Alle Geister stoßen gemeinsam, je {amount} %, jeder {nth}. doppelt",
	"soul_bond": "1 Seelenbindung stößt doppelt so oft, {amount} %",
	"spirit_chains": "{count} Seelenbindungen stoßen doppelt so oft, je {amount} %",
}
## Stärke des Glutrings (Verschmelzung des Start-Zaubers); Platzhalter `{count}` und `{amount}`.
@export var wave_fusion_format: String = "Jede Welle: {count} Feuerbälle, je {amount} % Schaden"
## Stärke der Gewitterkrone; Platzhalter `{count}` und `{amount}`.
@export var cloak_fusion_format: String = "Jeder Takt: Kettenblitz mit {amount} % Schaden"


func describe_more_damage(percent: float, single_element: bool) -> String:
	var text := more_damage_format.format({"percent": UpgradeStrengthTexts.format_number(percent)})
	return text + single_element_suffix if single_element else text


func describe_healing_factor(factor: float) -> String:
	var percent := UpgradeStrengthTexts.format_number((1.0 - factor) * 100.0)
	return healing_factor_format.format({"percent": percent})


func describe_storm_heart(loss_percent: float) -> String:
	return storm_heart_format.format({"percent": UpgradeStrengthTexts.format_number(loss_percent)})


func describe_crit_focus(points: float) -> String:
	return crit_focus_format.format({"points": UpgradeStrengthTexts.format_number(points)})


func describe_standing_aura(factor: float) -> String:
	return standing_aura_format.format({"factor": UpgradeStrengthTexts.format_number(factor)})


func describe_fewer_projectiles(count: int) -> String:
	var template := fewer_projectile_format if count == 1 else fewer_projectiles_format
	return template.format({"count": str(count)})


func describe_max_life_price(percent: float) -> String:
	return max_life_price_format.format({"percent": UpgradeStrengthTexts.format_number(percent)})


func describe_hit_rule(
	rule: CardHitRuleEffect.Rule, amount: float, threshold_percent: float
) -> String:
	var values := {
		"amount": UpgradeStrengthTexts.format_number(amount),
		"threshold": UpgradeStrengthTexts.format_number(threshold_percent),
	}
	var formats: Dictionary[CardHitRuleEffect.Rule, String] = {
		CardHitRuleEffect.Rule.DAMAGE_VS_BURNING: damage_vs_burning_format,
		CardHitRuleEffect.Rule.DAMAGE_VS_LOW_LIFE: low_life_format,
		CardHitRuleEffect.Rule.CRIT_CHANCE_VS_SHOCKED: crit_vs_shocked_format,
		CardHitRuleEffect.Rule.FIRST_HIT_CRIT: first_hit_crit_text,
		CardHitRuleEffect.Rule.CRIT_STATUS_FACTOR: crit_status_format,
		CardHitRuleEffect.Rule.CRIT_LIFESTEAL_FACTOR: crit_lifesteal_format,
		CardHitRuleEffect.Rule.DAMAGE_VS_FROZEN: damage_vs_frozen_format,
		CardHitRuleEffect.Rule.CRIT_DAMAGE_VS_FROZEN: crit_vs_frozen_format,
	}
	return formats[rule].format(values)


func describe_extra_projectiles(count: int) -> String:
	var template := extra_projectile_format if count == 1 else extra_projectiles_format
	return template.format({"count": str(count)})


func describe_fork(count: int) -> String:
	return fork_format.format({"count": str(count)})


func describe_jump_growth(percent: float) -> String:
	return jump_growth_format.format({"percent": UpgradeStrengthTexts.format_number(percent)})


func describe_mechanic(card: CardMechanicEffect) -> String:
	var values := {
		"amount": UpgradeStrengthTexts.format_number(card.amount),
		"count": str(roundi(card.amount)),
		"percent": UpgradeStrengthTexts.format_number(card.share_percent),
		"seconds": UpgradeStrengthTexts.format_number(card.delay_ms / 1000.0),
	}
	var formats: Dictionary[CardMechanicEffect.Mechanic, String] = {
		CardMechanicEffect.Mechanic.BOUNCE: bounce_format,
		CardMechanicEffect.Mechanic.SEEK: seek_format,
		CardMechanicEffect.Mechanic.AREA_PULL: area_pull_format,
		CardMechanicEffect.Mechanic.AREA_ECHO: area_echo_format,
		CardMechanicEffect.Mechanic.JUMP_RANGE: jump_range_format,
		CardMechanicEffect.Mechanic.FEEDBACK: feedback_format,
		CardMechanicEffect.Mechanic.SECOND_LAYER: second_layer_format,
		CardMechanicEffect.Mechanic.RETALIATION: retaliation_format,
		CardMechanicEffect.Mechanic.AURA_SLOW: aura_slow_format,
		CardMechanicEffect.Mechanic.CHANNEL_BUILDUP: buildup_format,
		CardMechanicEffect.Mechanic.CHANNEL_WIDTH: beam_width_format,
		CardMechanicEffect.Mechanic.CHANNEL_SPLIT: beam_split_format,
		CardMechanicEffect.Mechanic.COMPANION_EXTRA: companion_extra_format,
		CardMechanicEffect.Mechanic.COMPANION_STATUS: companion_status_format,
		CardMechanicEffect.Mechanic.COMPANION_BURST: companion_burst_format,
		CardMechanicEffect.Mechanic.TRAP_EXTRA: trap_extra_format,
		CardMechanicEffect.Mechanic.TRAP_CHAIN: trap_chain_format,
		CardMechanicEffect.Mechanic.BLINK_TRAP: blink_trap_format,
	}
	return formats[card.mechanic].format(values)


func describe_element_rule(card: CardElementEffect) -> String:
	var values := {
		"amount": UpgradeStrengthTexts.format_number(card.amount),
		"count": str(card.count),
		"radius": UpgradeStrengthTexts.format_number(card.radius_px),
		"seconds": UpgradeStrengthTexts.format_number(card.amount / 1000.0),
		"factor": UpgradeStrengthTexts.format_number(card.amount / 100.0 * card.count),
	}
	var formats: Dictionary[CardElementEffect.Rule, String] = {
		CardElementEffect.Rule.BURN_DURATION: burn_duration_format,
		CardElementEffect.Rule.FLYING_FIRE: flying_fire_format,
		CardElementEffect.Rule.ASH_EXPLOSION: ash_explosion_format,
		CardElementEffect.Rule.SHOCK_POWER: shock_power_format,
		CardElementEffect.Rule.SHORT_CIRCUIT: short_circuit_format,
		CardElementEffect.Rule.CURRENT_FLOW: current_flow_format,
		CardElementEffect.Rule.PLASMA: plasma_format,
		CardElementEffect.Rule.BURN_POWER: burn_power_format,
		CardElementEffect.Rule.STATUS_DURATION: status_duration_format,
		CardElementEffect.Rule.CHILL_POWER: chill_power_format,
		CardElementEffect.Rule.FREEZE_DURATION: freeze_duration_format,
		CardElementEffect.Rule.SHATTER_DEATH: shatter_death_format,
		CardElementEffect.Rule.THERMAL_SHOCK: thermal_shock_format,
		CardElementEffect.Rule.SUPERCONDUCTOR: superconductor_text,
		CardElementEffect.Rule.PERMAFROST: permafrost_text,
	}
	return formats[card.rule].format(values)


func describe_fireball_area(percent: float) -> String:
	return fireball_area_format.format({"amount": UpgradeStrengthTexts.format_number(percent)})


func describe_start_targets(count: int) -> String:
	var template := start_target_format if count == 1 else start_targets_format
	return template.format({"count": str(count)})


func describe_spell_card_stat(card: SpellCardStatEffect) -> String:
	var template: String = spell_card_formats[card.stat]
	return template.format({"percent": UpgradeStrengthTexts.format_number(absf(card.percent))})


func describe_evolution(evolution: SpellEvolutionEffect) -> String:
	var values := {
		"count": str(evolution.count),
		"amount": UpgradeStrengthTexts.format_number(evolution.damage_percent),
		"more": UpgradeStrengthTexts.format_number((evolution.rate_factor - 1.0) * 100.0),
		"rate": UpgradeStrengthTexts.format_number(evolution.rate_factor),
		"ramp": UpgradeStrengthTexts.format_number(evolution.ramp_percent),
		"nth": str(evolution.every_nth),
		"max": str(maxi(evolution.max_per_second, evolution.max_spirits)),
		"interval": UpgradeStrengthTexts.format_number(evolution.interval_ms / 1000.0),
		"inside": UpgradeStrengthTexts.format_number(evolution.inside_damage_percent),
		"step": UpgradeStrengthTexts.format_number(evolution.step_px),
		"window": UpgradeStrengthTexts.format_number(evolution.window_ms / 1000.0),
	}
	var key := evolution.get_text_key()
	if not key.is_empty():
		return evolution_formats.get(key, "").format(values)
	return _evolution_format(evolution).format(values)


## Die Stärke einer Wandelkarte (PRD Karten 8.3); `element_names` nennen das zweite Element.
func describe_element_shift(
	shift: ElementShiftEffect, element_names: Dictionary[Element.Kind, String]
) -> String:
	return (
		element_shift_format
		. format(
			{
				"share": UpgradeStrengthTexts.format_number(shift.share_percent),
				"status": UpgradeStrengthTexts.format_number(shift.status_percent),
				"element": element_names.get(shift.to_element, ""),
			}
		)
	)


## Die Stärke einer Verschmelzung des Start-Zaubers (PRD Karten 9.5).
func describe_spell_fusion(fusion: SpellFusionEffect) -> String:
	var values := {
		"count": str(fusion.count),
		"amount": UpgradeStrengthTexts.format_number(fusion.damage_percent),
		"spacing": UpgradeStrengthTexts.format_number(fusion.spacing_px),
	}
	if not fusion.strength_format.is_empty():
		return fusion.strength_format.format(values)
	var format := (
		wave_fusion_format
		if fusion.trigger == SpellFusionEffect.Trigger.WAVE_PULSE
		else cloak_fusion_format
	)
	return format.format(values)


func _evolution_format(evolution: SpellEvolutionEffect) -> String:
	match evolution.carrier:
		SpellEvolutionEffect.Carrier.FIRE_RING:
			return fire_ring_format
		SpellEvolutionEffect.Carrier.SALVO:
			return salvo_ramp_format if evolution.ramp_percent > 0.0 else salvo_format
		SpellEvolutionEffect.Carrier.SKY_FIRE:
			return sky_fire_every_format if evolution.every_nth == 1 else sky_fire_format
		SpellEvolutionEffect.Carrier.BALL_LIGHTNING:
			return ball_lightning_format if evolution.count == 1 else ball_lightnings_format
		SpellEvolutionEffect.Carrier.STEADY_DISCHARGE:
			return discharge_spread_format if evolution.spreads_targets else discharge_format
	return cascade_format if evolution.cascades else conductor_format


func validate() -> Array[String]:
	var problems: Array[String] = []
	for property: Dictionary in get_property_list():
		var property_name: String = property.name
		if not property_name.ends_with("_format") and not property_name.ends_with("_text"):
			continue
		if str(get(property_name)).is_empty():
			problems.append("%s fehlt." % property_name)
	for key: String in evolution_formats:
		if evolution_formats[key].is_empty():
			problems.append("evolution_formats[%s] fehlt." % key)
	if spell_card_formats.size() != SpellCardStatEffect.Stat.size():
		problems.append("spell_card_formats braucht einen Text je Wert der Zauberkarten.")
	return problems
