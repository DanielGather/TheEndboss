class_name CardMechanicEffect
extends AbilityUpgradeEffect
## Eine Mechanik-Karte (PRD Karten, Builds und Entwicklungen 7), die keine fertige Mechanik einer
## Rune oder eines Talents wiederverwendet: Abprallen, Lenken, Sog und Echo der Fläche, Sprungweite
## und Rückkopplung der Kette, die drei Aura-Karten. Gibt es eine Rune mit derselben Mechanik
## (Abpraller, Zielsuche, Strudel), wirkt die Karte doppelt, wenn die Rune im Stab steckt
## (`CardMechanics.resolve_into`). Die Karte gilt nur für Fähigkeiten mit `affected_tags`.

## Was die Karte tut.
enum Mechanic {
	## Geschosse prallen `amount`-mal vom Rand ab (Prellschuss).
	BOUNCE,
	## Geschosse lenken mit `amount` Grad je Sekunde zum nächsten Gegner (Spürsinn).
	SEEK,
	## Flächentreffer ziehen Gegner `amount` Einheiten zur Mitte (Wirbelsog).
	AREA_PULL,
	## Flächentreffer wiederholen sich nach `delay_ms` mit `share_percent` % (Bebenecho).
	AREA_ECHO,
	## Sprungweite der Kette +`amount` % (Fernsprung).
	JUMP_RANGE,
	## Die Kette springt zurück und heilt `amount` % des Lebens je getroffenem Gegner (Rückkopplung).
	FEEDBACK,
	## Ein zweiter Ring bis `radius_factor` mal Aura-Radius mit `share_percent` % (Zweite Schicht).
	SECOND_LAYER,
	## Trifft dich ein Gegner, tickt die Aura sofort, höchstens alle `delay_ms` (Vergeltung).
	RETALIATION,
	## Gegner in der Aura `amount` % langsamer (Zähe Luft).
	AURA_SLOW,
}

@export_group("Mechanik")
## Was die Karte tut.
@export var mechanic: Mechanic = Mechanic.BOUNCE
## Die Stärke: Anzahl, Grad je Sekunde, Einheiten oder Prozent je nach Mechanik (bei Echo, zweitem
## Ring und Vergeltung ohne Bedeutung). Referenzwerte im PRD 7.
@export var amount: float = 1.0
## Echo und zweiter Ring: Schaden in Prozent des Treffers bzw. Takts (über 0 bis 100).
@export var share_percent: float = 30.0
## Echo: Verzögerung; Vergeltung: kleinster Abstand zweier Entladungen (Millisekunden).
@export var delay_ms: float = 500.0
## Zweiter Ring: äußerer Radius als Vielfaches des Aura-Radius (über 1 bis 3).
@export var radius_factor: float = 1.5
## Für welche Fähigkeiten die Karte gilt (`AbilityTag`-Bitfeld, mindestens ein Tag passt).
@export_flags(
	"Projektil:1",
	"Fläche:2",
	"Feuer:4",
	"Aura:8",
	"Bewegung:16",
	"Frost:32",
	"Blitz:64",
	"Kette:128",
	"Kanal:256",
	"Begleiter:512",
	"Falle:1024"
)
var affected_tags: int = 0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var mechanics := tally.card_mechanics
	match mechanic:
		Mechanic.BOUNCE:
			mechanics.bounces += roundi(amount)
		Mechanic.SEEK:
			mechanics.seek_turn_deg_per_s += amount
		Mechanic.AREA_PULL:
			mechanics.area_pull_px += amount
		Mechanic.AREA_ECHO:
			mechanics.area_echo_percent = maxf(mechanics.area_echo_percent, share_percent)
			mechanics.area_echo_delay_ms = delay_ms
		Mechanic.JUMP_RANGE:
			tally.chain_shape.jump_range_bonus_percent += amount
		Mechanic.FEEDBACK:
			tally.chain_shape.feedback_heal_percent += amount
		Mechanic.SECOND_LAYER:
			mechanics.second_layer_percent = maxf(mechanics.second_layer_percent, share_percent)
			mechanics.second_layer_radius_factor = radius_factor
		Mechanic.RETALIATION:
			mechanics.retaliation_cooldown_ms = delay_ms
		Mechanic.AURA_SLOW:
			mechanics.aura_slow_percent = minf(90.0, mechanics.aura_slow_percent + amount)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_mechanic(self)


func applies_to_tags(ability_tags: int) -> bool:
	return affected_tags == 0 or (ability_tags & affected_tags) != 0


func get_needed_tags() -> int:
	return affected_tags


func validate() -> Array[String]:
	var problems: Array[String] = []
	var uses_amount := not [Mechanic.AREA_ECHO, Mechanic.SECOND_LAYER, Mechanic.RETALIATION].has(
		mechanic
	)
	if uses_amount and not (amount > 0.0 and amount <= 360.0):
		problems.append("amount muss über 0 und höchstens 360 sein (ist %s)." % amount)
	if not (share_percent > 0.0 and share_percent <= 100.0):
		problems.append(
			"share_percent muss über 0 und höchstens 100 sein (ist %s)." % share_percent
		)
	if not (delay_ms > 0.0 and delay_ms <= 10000.0):
		problems.append("delay_ms muss über 0 und höchstens 10000 sein (ist %s)." % delay_ms)
	if not (radius_factor > 1.0 and radius_factor <= 3.0):
		problems.append("radius_factor muss über 1 und höchstens 3 sein (ist %s)." % radius_factor)
	if affected_tags == 0:
		problems.append("affected_tags fehlt (die Karte gilt für eine Art von Fähigkeit).")
	return problems
