class_name SpellFusionEffect
extends AbilityUpgradeEffect
## Eine Verschmelzung des Start-Zaubers mit einer Zusatz-Fähigkeit (PRD Karten, Builds und
## Entwicklungen 9.5), angeboten ab Zauberrang 10. Die Zusatz-Fähigkeit wirkt weiter wie auf
## Stufe 5 (Daniel, 08.12.2026) und löst bei jedem Takt Würfe des Start-Zaubers mit voller Gestalt
## der Talente aus; sie belegt danach keinen Platz mehr.
## - Glutring (Welle): Jede Welle wirft rundum `count` Feuerbälle mit `damage_percent`.
## - Gewitterkrone (Mantel): Jeder Takt des Mantels, der jemanden trifft, löst `count` Kettenblitze
##   mit `damage_percent` aus, von dir aus auf einen Getroffenen.
## - Schockfront (Pulsschlag + Welle): Jeder eigene Puls schickt `count` Pulse in Laufrichtung, je
##   `spacing_px` weiter.
## - Dornenmantel (Frostlanze + Mantel): Jeder Takt schießt `count` Lanzen auf den kältesten Gegner.
## - Sonnenkorona (Glutstrahl + Mantel): Jeder Takt trifft jeden Getroffenen mit einem Strahlentakt.
## - Feuerdrachen (Glutgeister + Schauer): Jeder Einschlag des Schauers ist ein Geisterstoß auf
##   alle Gegner im Umkreis des Schauers.
## - Minenwelle (Runenmine + Welle): Jede Welle legt auf `count` Strahlen alle `spacing_px` eine
##   Mine, so weit sie reicht.

enum Trigger {
	## Jede Welle der Welle (Glutring).
	WAVE_PULSE,
	## Jeder Takt des Mantels (Gewitterkrone, Dornenmantel, Sonnenkorona).
	CLOAK_TICK,
	## Jeder eigene Puls des Pulsschlags (Schockfront).
	OWN_PULSE,
	## Jeder Einschlag des Meteorschauers (Feuerdrachen).
	METEOR_IMPACT,
}

## Wann die Verschmelzung wirft.
@export var trigger: Trigger = Trigger.WAVE_PULSE
## So viele Würfe je Auslösung, mindestens 1. Beispiel: 8 (Glutring), 1 (Gewitterkrone).
@export var count: int = 1
## Schaden eines Wurfs in Prozent des eigenen Wurfs, größer als 0. Beispiel: 60.
@export var damage_percent: float = 100.0
## Abstand in Pixeln, mindestens 0: Schockfront (Puls zu Puls), Minenwelle (Mine zu Mine).
## Beispiel: 120.
@export var spacing_px: float = 0.0
## Text der Stärke auf der Karte; leer = der Text der Auslösung. Platzhalter `{count}`,
## `{amount}` und `{spacing}`.
@export var strength_format: String = ""
## Optik der Sonnenkorona und der Feuerdrachen; leer = die Vorgaben von `SpellFusionLook`.
@export var look: SpellFusionLook = null


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.spell_fusion = self


## Der Anteil eines Wurfs als Faktor (0,6 = 60 %).
func get_damage_factor() -> float:
	return damage_percent / 100.0


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_spell_fusion(self)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if count < 1:
		problems.append("count muss mindestens 1 sein (ist %d)." % count)
	if not is_finite(damage_percent) or damage_percent <= 0.0:
		problems.append("damage_percent muss größer als 0 sein (ist %s)." % damage_percent)
	if not is_finite(spacing_px) or spacing_px < 0.0:
		problems.append("spacing_px darf nicht negativ sein (ist %s)." % spacing_px)
	var needs_spacing := trigger == Trigger.OWN_PULSE
	if needs_spacing and spacing_px <= 0.0:
		problems.append("Schockfront braucht spacing_px größer als 0.")
	if look != null:
		problems.append_array(look.validate())
	return problems


## Die Optik dieser Verschmelzung; ohne eigene die Vorgaben.
func get_look() -> SpellFusionLook:
	return look if look != null else SpellFusionLook.new()
