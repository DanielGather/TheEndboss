class_name SoulShepherdDebugLine
extends RefCounted
## Die Debug-Zeile des Seelenhirten (PRD Boss3_Seelenhirte, Abschnitt 13): Phase, Zustand,
## Seelenhunger, die Sekunden bis zur nächsten Opferseele, zum nächsten Gefängnis, Schildträger, zur
## nächsten Flut und zum Berserker („–“: abgeschaltet, in dieser Phase nicht oder er läuft schon),
## dazu die Faktoren der Skalierung und die Heilung in diesem Augenblick. Nur für Entwickler im
## Debug-Build; die Wörter stehen deshalb hier, wie die Beschriftung der Debug-Knöpfe.

const STANCE_NAMES: Dictionary[SoulShepherdState.Stance, String] = {
	SoulShepherdState.Stance.FIGHTING: "Kampf",
	SoulShepherdState.Stance.HARVESTING: "Ernte",
	SoulShepherdState.Stance.EXHAUSTED: "Erschöpft",
	SoulShepherdState.Stance.BERSERK: "Berserker",
}
const NONE: String = "–"
const SEPARATOR: String = " · "


## Die Zeile für diesen Zustand, die Grundwerte und das Profil der Figur.
static func build(
	state: SoulShepherdState, gameplay: SoulShepherdGameplayConfig, profile: PlayerCombatProfile
) -> String:
	var phase := state.get_phase()
	var cage := gameplay.bone_cage
	var bearer := gameplay.shield_bearer
	var flood := gameplay.soul_flood
	var berserk := state.get_berserk()
	var scaling := gameplay.scaling
	var hp_factor := 1.0
	var damage_factor := 1.0
	if scaling.enabled:
		hp_factor = EncounterScaling.scale_target_hp(1.0, profile, scaling.target_hp_scaling_share)
		damage_factor = EncounterScaling.scale_damage(1.0, profile, scaling.damage_scaling_share)
	var parts: Array[String] = [
		"Phase %d" % phase,
		STANCE_NAMES[state.get_stance()],
		"Hunger %d" % state.get_hunger_stacks(),
		(
			"Seele "
			+ _seconds(state.get_souls().get_ms_until_next_soul(), gameplay.sacrifice_soul.enabled)
		),
		(
			"Käfig "
			+ _seconds(
				state.get_bone_cage().get_ms_until_next_cast(),
				cage.enabled and cage.is_available_in(phase)
			)
		),
		(
			"Schildträger "
			+ _seconds(
				state.get_shield_bearers().get_ms_until_next_call(),
				bearer.enabled and bearer.is_available_in(phase)
			)
		),
		(
			"Flut "
			+ _seconds(
				state.get_soul_flood().get_ms_until_next_cast(), flood.is_available_in(phase, false)
			)
		),
		(
			"Berserker "
			+ _seconds(
				berserk.get_ms_until_start(),
				gameplay.berserk.is_active() and not berserk.is_active()
			)
		),
		"Ziele ×" + _number(hp_factor),
		"Schaden ×" + _number(damage_factor),
		"Heilung %s %%" % _number(state.get_player_healing_multiplier() * 100.0),
	]
	return SEPARATOR.join(parts)


## Ganze Sekunden, aufgerundet; „–“, wenn die Mechanik nicht kommt.
static func _seconds(ms: float, is_coming: bool) -> String:
	if not is_coming or ms < 0.0:
		return NONE
	return "%d s" % ceili(ms / 1000.0)


## Höchstens zwei Nachkommastellen, ohne überflüssige Nullen, mit Komma.
static func _number(value: float) -> String:
	var text := String.num(snappedf(value, 0.01), 2)
	if text.contains("."):
		text = text.rstrip("0").rstrip(".")
	return text.replace(".", ",")
