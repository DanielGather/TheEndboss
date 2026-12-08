# gdlint: disable=max-public-methods
# Eine describe_*-Funktion je Effektart; mehr als 20 sind hier gewollt (ein Text-Katalog).
class_name UpgradeStrengthTexts
extends Resource
## Die Stärke eines Upgrades als Text für das Level-up-Overlay ("+5 % Schaden", "+2 Feuerbälle"),
## neu gegenüber der Referenz (`LevelUpOverlay.tsx` zeigt nur Name und Beschreibung). Die Zahlen
## kommen aus dem Effekt der Option (`AbilityUpgradeEffect.describe_strength` ruft die passende
## Funktion hier), nie aus einem zweiten Wert: Ändert jemand den Effekt in der Config, ändert sich
## die Anzeige mit. Die Vorlagen haben benannte Platzhalter in geschweiften Klammern (`{percent}`),
## weil viele ein Prozentzeichen enthalten; `validate()` prüft, dass jeder Platzhalter da ist.

@export_group("Feuerball")
## Zusätzliche Projektile; Platzhalter `{count}` (Anzahl) und `{angle}` (Versatz in Grad).
@export var additional_projectiles_format: String = "+{count} Feuerbälle (±{angle}°)"
## Dasselbe für genau einen.
@export var additional_projectiles_one_format: String = "+{count} Feuerball (±{angle}°)"
## Kürzere Abklingzeit; Platzhalter `{percent}`.
@export var cooldown_reduction_format: String = "−{percent} % Abklingzeit"
## Längere Abklingzeit (der Preis einer Rune); Platzhalter `{percent}`.
@export var cooldown_cost_format: String = "+{percent} % Abklingzeit"
## Mehr Schaden in Prozent; Platzhalter `{percent}`.
@export var damage_bonus_format: String = "+{percent} % erhöhter Schaden"
## Weniger Schaden in Prozent (der Preis einer Rune oder eines Knotens); Platzhalter `{percent}`.
@export var damage_penalty_format: String = "−{percent} % Schaden"
## Die Texte der Karten aus dem PRD Karten, Builds und Entwicklungen (eigene Resource).
@export var card_texts: CardStrengthTexts = CardStrengthTexts.new()
## Mehr Grundschaden; Platzhalter `{amount}`.
@export var flat_damage_bonus_format: String = "+{amount} Grundschaden"
## Schnellere Projektile; Platzhalter `{percent}`.
@export var projectile_speed_bonus_format: String = "+{percent} % Geschosstempo"
## Feuerring; Platzhalter `{tiers}` (Zahl der Stufen).
@export var directional_ring_format: String = "+1 Ringstufe (von {tiers})"
## Durchschlag; Platzhalter `{hits}` (weitere Gegner).
@export var piercing_format: String = "+{hits} Gegner durchschlagen"
## Kritische Schüsse nach dem Blink; Platzhalter `{shots}`.
@export var crit_shots_after_blink_format: String = "Nach dem Blink: {shots} kritische Schüsse"
## Explosion beim Einschlag; Platzhalter `{radius}` und `{damage}` (Schaden in Prozent des
## Treffers).
@export var explosion_format: String = "Explosionsradius {radius}, {damage} % Schaden"

@export_group("Allgemein")
## Größerer AOE-Radius von Flächen und Auren; Platzhalter `{percent}`.
@export var area_bonus_format: String = "+{percent} % AOE-Radius"
## Kleinerer AOE-Radius (Preis einer Rune, z. B. Sammellinse); Platzhalter `{percent}` (ohne
## Vorzeichen).
@export var area_penalty_format: String = "−{percent} % AOE-Radius"
## Größerer Aufsammelradius der EXP-Orbs; Platzhalter `{percent}`.
@export var pickup_radius_format: String = "+{percent} % Aufsammelradius"
## Bewegungsgeschwindigkeit; Platzhalter `{percent}`.
@export var move_speed_format: String = "+{percent} % Bewegungsgeschwindigkeit"
## Krit-Chance; Platzhalter `{percent}` (Prozentpunkte).
@export var crit_chance_format: String = "+{percent} % Krit-Chance"
## Krit-Schaden; Platzhalter `{percent}` (Prozentpunkte).
@export var crit_damage_format: String = "+{percent} % Krit-Schaden"
## Mehr Regeneration; Platzhalter `{amount}` (Leben pro Sekunde).
@export var regen_bonus_format: String = "+{amount} Leben/s"
## Funkenseelen; Platzhalter `{count}` (Funken je Orb).
@export var spark_souls_format: String = "{count} Funken je EXP-Orb"
## Zusatz, sobald Funken durchschlagen (nicht bei 0); Platzhalter `{pierce}` (Zahl der Gegner).
@export var spark_souls_pierce_suffix_format: String = ", durchschlagen {pierce} Gegner"
## Phönixasche; Platzhalter `{percent}` (Leben nach der Wiederbelebung in Prozent des Maximums).
@export
var phoenix_ash_format: String = "Einmal wiederbeleben mit {percent} % Leben, dazu eine Explosion"
## Zusatz bei Regeneration mit Sofortheilung; Platzhalter `{percent}` (Anteil des fehlenden Lebens).
@export var regen_instant_heal_suffix_format: String = " · heilt {percent} % des fehlenden Lebens"
## Sofortheilung (Ersatzkarte); Platzhalter `{percent}` (Anteil des fehlenden Lebens).
@export var instant_heal_format: String = "Heilt {percent} % des fehlenden Lebens"
## Sofort-EXP (Ersatzkarte); Platzhalter `{amount}`.
@export var instant_xp_format: String = "+{amount} EXP"
## Gegner im Flammenmantel nehmen mehr Schaden; Platzhalter `{percent}`.
@export var cloak_vulnerability_format: String = "Gegner im Mantel: +{percent} % Schaden"
## Zweiter Puls der Feuerwelle; Platzhalter `{seconds}` (Abstand in Sekunden).
@export var second_wave_format: String = "Zweite Welle nach {seconds} s"

@export_group("Weitere Fähigkeiten")
## Eine Fähigkeit freischalten (ohne Platzhalter).
@export var unlock_text: String = "Neue Fähigkeit"
## Größerer AOE-Radius (Flammenmantel, Meteorschauer); Platzhalter `{percent}`.
@export var radius_boost_format: String = "+{percent} % AOE-Radius"
## Mehr Meteore; Platzhalter `{count}`.
@export var meteor_extra_strikes_format: String = "+{count} Meteore je Schauer"
## Dasselbe für genau einen.
@export var meteor_extra_strikes_one_format: String = "+{count} Meteor je Schauer"
## Mehr Schaden der Meteore; Platzhalter `{percent}`.
@export var meteor_damage_boost_format: String = "+{percent} % Schaden"
## Preis des Weltenbrechers; Platzhalter `{interval}` (mehr Abklingzeit in Prozent) und `{warning}`
## (Faktor der Vorwarnzeit).
@export var worldbreaker_format: String = "Preis: +{interval} % Abklingzeit, ×{warning} Vorwarnzeit"
## Preis des Sternenregens; Platzhalter `{damage}` (weniger Schaden in Prozent) und `{interval}`
## (Faktor der Abklingzeit).
@export var starfall_format: String = "Preis: −{damage} % Schaden, ×{interval} Abklingzeit"
## Preis des Glutkraters; Platzhalter `{damage}` (weniger Einschlagschaden in Prozent).
@export var ember_crater_format: String = "Preis: −{damage} % Einschlagschaden"
## Preis „weniger Schaden“ (Druckwelle, Mantel-Wandlungen); Platzhalter `{damage}` (in Prozent).
@export var damage_price_format: String = "Preis: −{damage} % Schaden"
## Preis „längere Abklingzeit“ (Nachhall); Platzhalter `{interval}` (mehr in Prozent).
@export var cooldown_price_format: String = "Preis: +{interval} % Abklingzeit"
## Preis des Herzschlags; Platzhalter `{radius}` und `{damage}` (weniger in Prozent).
@export var heartbeat_format: String = "Preis: −{radius} % Radius, −{damage} % Schaden je Puls"
## Preis „kleinerer Radius“ (Glutpanzer); Platzhalter `{radius}` (weniger in Prozent).
@export var radius_price_format: String = "Preis: −{radius} % Radius"
## Ewige Glut; Platzhalter `{seconds}` (Ladezeit).
@export var eternal_ember_format: String = "Phönixasche lädt sich nach {seconds} s wieder auf"
## Trennt die Teile einer Stufe mit mehreren Effekten (`CombinedUpgradeEffect`). Beispiel: ", ".
@export var combined_separator: String = ", "

@export_group("Elemente")
## Wechsel-Rune; Platzhalter `{element}` (Name aus `element_names`).
@export var element_conversion_format: String = "{element}schaden statt des eigenen Elements"
## Zuschlag auf die Zustandsstärke nur dieser Fertigkeit; Platzhalter `{percent}`.
@export var status_power_bonus_format: String = "+{percent} % Zustandsstärke"
## Name je Element in `element_conversion_format`.
@export var element_names: Dictionary[Element.Kind, String] = {
	Element.Kind.FIRE: "Feuer",
	Element.Kind.FROST: "Frost",
	Element.Kind.LIGHTNING: "Blitz",
}

@export_group("Runen der Zauber")
## Verzweigung; Platzhalter `{count}` (weitere Sprünge).
@export var extra_jumps_format: String = "+{count} Sprünge"
## Dasselbe für genau einen.
@export var extra_jumps_one_format: String = "+{count} Sprung"
## Gabelblitz; Platzhalter `{count}` (weitere Gegner am ersten Einschlag).
@export var fork_strike_format: String = "Erster Einschlag trifft {count} Gegner daneben mit"
## Überspannung; Platzhalter `{growth}` (stärker je Sprung) und `{price}` (weniger beim ersten).
@export
var jump_growth_format: String = "Sprünge je +{growth} % stärker, erster Treffer −{price} % Schaden"
## Abpraller; Platzhalter `{count}` (Abpraller) und `{percent}` (weniger je Abprall).
@export
var ricochet_format: String = "Prallt {count}-mal vom Rand ab, je Abprall −{percent} % Schaden"
## Bündelung; Platzhalter `{percent}` (schneller aufheizen) und `{price}` (weniger Reichweite).
@export var beam_focus_format: String = "Heizt {percent} % schneller auf, −{price} % Reichweite"
## Streulicht; Platzhalter `{count}` (weitere Ziele) und `{percent}` (Anteil am Takt).
@export
var split_beam_format: String = "Spaltet sich auf {count} weitere Ziele mit {percent} % Schaden"
## Dasselbe für genau eins.
@export
var split_beam_one_format: String = "Spaltet sich auf {count} weiteres Ziel mit {percent} % Schaden"
## Rudel; Platzhalter `{count}` (weitere Geister).
@export var pack_format: String = "+{count} Glutgeister"
## Dasselbe für genau einen.
@export var pack_one_format: String = "+{count} Glutgeist"
## Seelenrufer; Platzhalter `{speed}` (Prozent schnellerer Angriff), `{range}` (Prozent mehr
## Reichweite) und `{seconds}` (schnellere Neubildung).
@export var companion_boost_format: String = (
	"Begleiter: +{speed} % Angriffstempo, +{range} % Reichweite, "
	+ "{seconds} s schnellere Neubildung"
)
## Erbe (ohne Platzhalter).
@export var companion_inherit_text: String = "Begleiter erben die Geschoss- und Flächen-Runen"
## Wiederkehr; Platzhalter `{percent}` (Anteil eines Treffers) und `{radius}` (Umkreis).
@export var companion_return_format: String = (
	"Erlöschende Geister explodieren mit {percent} % eines Treffers im Umkreis {radius} und "
	+ "kehren sofort zurück"
)
## Opferglut; Platzhalter `{seconds}` (Lebensdauer), `{percent}` (Anteil eines Treffers) und
## `{radius}` (Umkreis der Explosion).
@export var burnout_format: String = (
	"Geister erlöschen nach {seconds} s und explodieren mit {percent} % eines Treffers "
	+ "im Umkreis {radius}"
)
## Kettenzündung; Platzhalter `{radius}` (Umkreis) und `{percent}` (Zuschlag der so gezündeten).
@export
var chain_fuse_format: String = "Zündet Minen im Umkreis {radius}, diese +{percent} % Schaden"
## Widerhall; Platzhalter `{percent}` (Anteil des Krit-Treffers) und `{count}` (je Sekunde).
@export var reverb_format: String = (
	"Krits treffen dasselbe Ziel noch einmal mit {percent} % " + "(höchstens {count}× je Sekunde)"
)
## Todesfunke; Platzhalter `{percent}` (Anteil eines Treffers), `{radius}` und `{count}`.
@export var death_spark_format: String = (
	"Kills lösen eine Nova aus: {percent} % eines Treffers im Umkreis {radius} "
	+ "(höchstens {count}× je Sekunde)"
)
## Überladung; Platzhalter `{count}` (jeder wievielte Wurf), `{percent}` (Schaden) und `{size}`
## (Faktor auf die Flächen).
@export var overcharge_format: String = (
	"Jeder {count}. Wurf macht {percent} % Schaden " + "und ist {size}-mal so groß"
)
## Sog; Platzhalter `{radius}` (Umkreis) und `{percent}` (weniger Tempo).
@export
var projectile_pull_format: String = "Zieht Gegner im Umkreis {radius} heran, −{percent} % Tempo"
## Zeitzünder; Platzhalter `{seconds}` (Verzögerung), `{percent}` (Schaden) und `{radius}`
## (Umkreis der Explosion).
@export
var delayed_blast_format: String = "Explodiert nach {seconds} s: {percent} %, Umkreis {radius}"
## Zielsuche; Platzhalter `{degrees}` (Lenkung je Sekunde) und `{percent}` (weniger Tempo).
@export var seeking_format: String = "Lenkt {degrees}° je s zum Ziel, −{percent} % Geschosstempo"
## Verweilen; Platzhalter `{seconds}` (wie lange der Boden brennt) und `{percent}` (Anteil des
## Treffers je Sekunde).
@export var lingering_format: String = "Boden brennt {seconds} s, {percent} % des Treffers je s"
## Strudel; Platzhalter `{distance}` (Zug zur Mitte in Einheiten).
@export var pull_format: String = "Zieht Gegner {distance} px zur Mitte"
## Blutmagie; Platzhalter `{percent}` (Anteil des Lebens) und `{price}` (weniger aus dem
## Angriffsschaden).
@export
var life_damage_format: String = "+{percent} % Leben als Schaden, " + "−{price} % Angriffsschaden"
## Sturmschritt; Platzhalter `{percent}` (mehr Schaden je Schritt), `{step}` (Tempo je Schritt
## über dem Grundwert) und `{price}` (weniger Schaden im Stillstand).
@export
var speed_damage_format: String = "+{percent} % je {step} Tempo über Basis, im Stand −{price} %"
## Kalte Präzision; Platzhalter `{percent}` (mehr Schaden).
@export var no_crit_format: String = "+{percent} % Schaden, keine Krits"
## Alles auf Krit; Platzhalter `{percent}` (mehr Krit-Schaden) und `{price}` (weniger ohne Krit).
@export var crit_only_format: String = "+{percent} % Krit-Schaden, ohne Krit −{price} % Schaden"
## Lebensquell; Platzhalter `{percent}` (Anteil der Regeneration je s) und `{heal}` (Anteil der
## Heilung).
@export
var regen_damage_format: String = "+{percent} % Regeneration als Schaden, " + "heilt nur {heal} %"

@export_group("Talente")
## Versengen; Platzhalter `{seconds}` (Dauer) und `{percent}` (mehr Schaden).
@export var scorch_format: String = "Getroffene Gegner nehmen {seconds} s lang +{percent} % Schaden"
## Weitschuss; Platzhalter `{percent}` (je Stufe), `{step}` (Strecke je Stufe) und `{max}`.
@export var long_shot_format: String = "+{percent} % Schaden je {step} px Flug, höchstens +{max} %"
## Rückstoß; Platzhalter `{distance}`.
@export var knockback_format: String = "Stößt Gegner {distance} px zurück"
## Zunder; Platzhalter `{stacks}`, `{percent}` (je Stapel) und `{seconds}` (Abstand).
@export var tinder_format: String = "Versengen stapelt {stacks}× (+{percent} %), alle {seconds} s"
## Ruhige Hand; Platzhalter `{percent}` und `{seconds}` (Stehzeit).
@export var steady_hand_format: String = "+{percent} % Schaden nach {seconds} s Stehen"
## Aufprall; Platzhalter `{percent}` (des Treffers) und `{seconds}` (Sperre je Gegner).
@export var impact_format: String = "Aufprall: {percent} % für beide Gegner, je alle {seconds} s"
## Stärke von "Ascheschleier"; Platzhalter `{percent}`.
@export var ash_veil_format: String = "Versengte Gegner: −{percent} % Schaden"
## Stärke von "Gegenwind"; Platzhalter `{percent}`, `{seconds}`.
@export var headwind_format: String = "Gestoßene: {percent} % langsamer für {seconds} s"
## Stärke von "Lauffeuer"; Platzhalter `{count}`.
@export var spreading_fire_format: String = "Brand springt beim Tod auf {count} Nachbarn"
## Stärke von "Brennpunkt"; Platzhalter `{percent}`, `{max}`.
@export var focus_format: String = "+{percent} % je Treffer auf dasselbe Ziel, höchstens +{max} %"
## Stärke von "Rückenwind"; Platzhalter `{speed}`, `{damage}`.
@export var tailwind_format: String = "Rückweg: +{speed} % Tempo, bis +{damage} % Schaden"
## Stärke von "Sonnenwende"; Platzhalter `{size}`, `{damage}`.
@export var solstice_format: String = "Im Flug: bis +{size} % Größe und +{damage} % Schaden"
## Stärke von "Suchsplitter"; Platzhalter `{radius}`.
@export var seeking_shards_format: String = "Splitter suchen Gegner im Umkreis von {radius} px"
## Stärke von "Nachglut"; Platzhalter `{percent}`.
@export var afterglow_format: String = "Pfützen explodieren am Ende: {percent} % Schaden"
## Stärke von "Letzte Glut"; Platzhalter `{hp}`, `{damage}`, `{lifesteal}`.
@export
var last_ember_format: String = "Unter {hp} % Leben: +{damage} % Schaden, +{lifesteal} % Lebensraub"
## Stärke von "Feuertanz"; Platzhalter `{percent}`.
@export var fire_dance_format: String = "In Bewegung: −{percent} % Abklingzeit"
## Brand (Zuschlag auf den Brand der Feuerbälle); Platzhalter `{percent}` (Zuschlag je Sekunde).
@export var burn_format: String = "Brand der Feuerbälle +{percent} % des Treffers pro s"
## Bumerang; Platzhalter `{percent}` (Schaden auf dem Rückweg).
@export var boomerang_format: String = "Kehrt um und trifft auf dem Rückweg mit {percent} % Schaden"
## Sonnenfeuer; Platzhalter `{size}` (Faktor Größe), `{speed}` (weniger Tempo in Prozent) und
## `{cooldown}` (Faktor Abklingzeit).
@export
var sunfire_format: String = "×{size} Größe, durchdringt, −{speed} % Tempo, ×{cooldown} Abklingzeit"
## Splitterglut; Platzhalter `{count}` und `{percent}` (Schaden je Splitter).
@export
var shatter_format: String = "Zerfällt beim Treffer in {count} Splitter mit je {percent} % Schaden"
## Korona; Platzhalter `{seconds}` (Dauer einer Pfütze), `{percent}` und `{tick}`.
@export var korona_format: String = "Flammenschweif {seconds} s, {percent} % je {tick} s"
## Splitterregen; Platzhalter `{count}`.
@export var shard_rain_format: String = "Splitter zerfallen noch einmal in {count}"
## Flächenbrand; Platzhalter `{percent}` (größerer Radius).
@export var wildfire_format: String = "+{percent} % Pfützenradius"
## Zusatz bei Flächenbrand mit Verschmelzen; Platzhalter `{seconds}` (länger).
@export var wildfire_merge_suffix_format: String = ", Pfützen verschmelzen (+{seconds} s)"
## Glutsamen; Platzhalter `{seconds}`, `{radius}`, `{percent}` und `{tick}` (Takt in Sekunden).
@export
var ember_seed_format: String = "Pfütze {seconds} s, Radius {radius}, {percent} % je {tick} s"
## Die Texte der Kettenblitz-Talente (eigene Resource, damit dieser Katalog nicht weiter wächst).
@export var chain_lightning_talents: ChainLightningTalentTexts = ChainLightningTalentTexts.new()
## Die Texte der Pulsschlag-Talente (eigene Resource wie die des Kettenblitzes).
@export var pulse_talents: PulseTalentTexts = PulseTalentTexts.new()
## Die Texte der Frostlanzen-Talente (eigene Resource wie die des Kettenblitzes).
@export var frost_lance_talents: FrostLanceTalentTexts = FrostLanceTalentTexts.new()
## Die Texte der Glutstrahl-Talente (eigene Resource wie die des Kettenblitzes).
@export var ember_beam_talents: EmberBeamTalentTexts = EmberBeamTalentTexts.new()
## Die Texte der Glutgeister-Talente (eigene Resource wie die des Kettenblitzes).
@export var ember_spirits_talents: EmberSpiritsTalentTexts = EmberSpiritsTalentTexts.new()
## Die Texte der Runenminen-Talente (eigene Resource wie die des Kettenblitzes).
@export var rune_mine_talents: RuneMineTalentTexts = RuneMineTalentTexts.new()


## Eine Zahl für die Anzeige: höchstens zwei Nachkommastellen, Komma statt Punkt ("0,5", "5").
static func format_number(value: float) -> String:
	return Stats.format_stat_value(Stats.StatFormat.NUMBER, value).replace(".", ",")


func describe_additional_projectiles(count: int, angle_offset_deg: float) -> String:
	var template := CountText.pick(
		count, additional_projectiles_one_format, additional_projectiles_format
	)
	return template.format({"count": str(count), "angle": format_number(angle_offset_deg)})


func describe_cooldown_reduction(percent: float) -> String:
	return cooldown_reduction_format.format({"percent": format_number(percent)})


func describe_cooldown_cost(percent: float) -> String:
	return cooldown_cost_format.format({"percent": format_number(percent)})


func describe_damage_bonus(percent: float) -> String:
	if percent < 0.0:
		return damage_penalty_format.format({"percent": format_number(-percent)})
	return damage_bonus_format.format({"percent": format_number(percent)})


func describe_projectile_speed_bonus(percent: float) -> String:
	return projectile_speed_bonus_format.format({"percent": format_number(percent)})


func describe_flat_damage_bonus(amount: float) -> String:
	return flat_damage_bonus_format.format({"amount": format_number(amount)})


func describe_directional_ring(tier_count: int) -> String:
	return directional_ring_format.format({"tiers": str(tier_count)})


func describe_crit_shots_after_blink(shots: int) -> String:
	return crit_shots_after_blink_format.format({"shots": str(shots)})


func describe_element_conversion(element: Element.Kind) -> String:
	return element_conversion_format.format({"element": element_names.get(element, "")})


func describe_status_power_bonus(percent: float) -> String:
	return status_power_bonus_format.format({"percent": format_number(percent)})


func describe_piercing(additional_hits: int) -> String:
	return piercing_format.format({"hits": str(additional_hits)})


func describe_explosion(radius_px: float, damage_multiplier: float) -> String:
	return explosion_format.format(
		{"radius": format_number(radius_px), "damage": format_number(damage_multiplier * 100.0)}
	)


func describe_area_bonus(percent: float) -> String:
	if percent < 0.0:
		return area_penalty_format.format({"percent": format_number(-percent)})
	return area_bonus_format.format({"percent": format_number(percent)})


func describe_move_speed(percent: float) -> String:
	return move_speed_format.format({"percent": format_number(percent)})


func describe_crit_chance(percent: float) -> String:
	return crit_chance_format.format({"percent": format_number(percent)})


func describe_crit_damage(percent: float) -> String:
	return crit_damage_format.format({"percent": format_number(percent)})


func describe_pickup_radius(percent: float) -> String:
	return pickup_radius_format.format({"percent": format_number(percent)})


func describe_regen_bonus(amount_per_s: float, instant_heal_fraction: float = 0.0) -> String:
	var text := regen_bonus_format.format({"amount": format_number(amount_per_s)})
	if instant_heal_fraction > 0.0:
		text += regen_instant_heal_suffix_format.format(
			{"percent": format_number(instant_heal_fraction * 100.0)}
		)
	return text


func describe_spark_souls(sparks_per_orb: int, pierce: int) -> String:
	var text := spark_souls_format.format({"count": str(sparks_per_orb)})
	if pierce > 0:
		text += spark_souls_pierce_suffix_format.format({"pierce": str(pierce)})
	return text


func describe_phoenix_ash(revive_hp_ratio: float) -> String:
	return phoenix_ash_format.format({"percent": format_number(revive_hp_ratio * 100.0)})


func describe_instant_heal(missing_fraction: float) -> String:
	return instant_heal_format.format({"percent": format_number(missing_fraction * 100.0)})


func describe_instant_xp(amount: int) -> String:
	return instant_xp_format.format({"amount": str(amount)})


func describe_cloak_vulnerability(percent: float) -> String:
	return cloak_vulnerability_format.format({"percent": format_number(percent)})


func describe_second_wave(delay_ms: float) -> String:
	return second_wave_format.format({"seconds": format_number(delay_ms / 1000.0)})


func describe_unlock() -> String:
	return unlock_text


func describe_radius_boost(percent: float) -> String:
	return radius_boost_format.format({"percent": format_number(percent)})


func describe_meteor_extra_strikes(count: int) -> String:
	var template := CountText.pick(
		count, meteor_extra_strikes_one_format, meteor_extra_strikes_format
	)
	return template.format({"count": str(count)})


func describe_worldbreaker(interval_multiplier: float, warning_multiplier: float) -> String:
	return (
		worldbreaker_format
		. format(
			{
				"interval": format_number((interval_multiplier - 1.0) * 100.0),
				"warning": format_number(warning_multiplier),
			}
		)
	)


func describe_starfall(damage_multiplier: float, interval_multiplier: float) -> String:
	return (
		starfall_format
		. format(
			{
				"damage": format_number((1.0 - damage_multiplier) * 100.0),
				"interval": format_number(interval_multiplier),
			}
		)
	)


func describe_ember_crater(impact_damage_multiplier: float) -> String:
	return ember_crater_format.format(
		{"damage": format_number((1.0 - impact_damage_multiplier) * 100.0)}
	)


func describe_damage_price(damage_multiplier: float) -> String:
	return damage_price_format.format({"damage": format_number((1.0 - damage_multiplier) * 100.0)})


func describe_cooldown_price(interval_multiplier: float) -> String:
	return cooldown_price_format.format(
		{"interval": format_number((interval_multiplier - 1.0) * 100.0)}
	)


func describe_heartbeat(radius_multiplier: float, damage_multiplier: float) -> String:
	return (
		heartbeat_format
		. format(
			{
				"radius": format_number((1.0 - radius_multiplier) * 100.0),
				"damage": format_number((1.0 - damage_multiplier) * 100.0),
			}
		)
	)


func describe_radius_price(radius_multiplier: float) -> String:
	return radius_price_format.format({"radius": format_number((1.0 - radius_multiplier) * 100.0)})


func describe_eternal_ember(recharge_sec: float) -> String:
	return eternal_ember_format.format({"seconds": format_number(recharge_sec)})


func describe_meteor_damage_boost(percent: float) -> String:
	return meteor_damage_boost_format.format({"percent": format_number(percent)})


func describe_scorch(duration_ms: float, damage_taken_percent: float) -> String:
	return scorch_format.format(
		{
			"seconds": format_number(duration_ms / 1000.0),
			"percent": format_number(damage_taken_percent)
		}
	)


func describe_long_shot(step_px: float, percent_per_step: float, max_percent: float) -> String:
	return long_shot_format.format(
		{
			"percent": format_number(percent_per_step),
			"step": format_number(step_px),
			"max": format_number(max_percent)
		}
	)


func describe_knockback(distance_px: float) -> String:
	return knockback_format.format({"distance": format_number(distance_px)})


func describe_tinder(max_stacks: int, percent_per_stack: float, interval_ms: float) -> String:
	return tinder_format.format(
		{
			"stacks": max_stacks,
			"percent": format_number(percent_per_stack),
			"seconds": format_number(interval_ms / 1000.0)
		}
	)


func describe_steady_hand(still_ms: float, damage_percent: float) -> String:
	return steady_hand_format.format(
		{"percent": format_number(damage_percent), "seconds": format_number(still_ms / 1000.0)}
	)


func describe_impact(damage_percent: float, cooldown_ms: float) -> String:
	return impact_format.format(
		{"percent": format_number(damage_percent), "seconds": format_number(cooldown_ms / 1000.0)}
	)


func describe_ash_veil(damage_reduction_percent: float) -> String:
	return (
		ash_veil_format
		. format(
			{
				"percent": format_number(damage_reduction_percent),
			}
		)
	)


func describe_headwind(slow_percent: float, duration_ms: float) -> String:
	return (
		headwind_format
		. format(
			{
				"percent": format_number(slow_percent),
				"seconds": format_number(duration_ms / 1000.0),
			}
		)
	)


func describe_spreading_fire(target_count: int) -> String:
	return (
		spreading_fire_format
		. format(
			{
				"count": str(target_count),
			}
		)
	)


func describe_focus(percent_per_hit: float, max_percent: float) -> String:
	return (
		focus_format
		. format(
			{
				"percent": format_number(percent_per_hit),
				"max": format_number(max_percent),
			}
		)
	)


func describe_tailwind(speed_percent: float, max_damage_percent: float) -> String:
	return (
		tailwind_format
		. format(
			{
				"speed": format_number(speed_percent),
				"damage": format_number(max_damage_percent),
			}
		)
	)


func describe_solstice(max_size_percent: float, max_damage_percent: float) -> String:
	return (
		solstice_format
		. format(
			{
				"size": format_number(max_size_percent),
				"damage": format_number(max_damage_percent),
			}
		)
	)


func describe_seeking_shards(radius_px: float) -> String:
	return (
		seeking_shards_format
		. format(
			{
				"radius": format_number(radius_px),
			}
		)
	)


func describe_afterglow(damage_percent: float) -> String:
	return (
		afterglow_format
		. format(
			{
				"percent": format_number(damage_percent),
			}
		)
	)


func describe_last_ember(
	hp_percent: float, damage_percent: float, lifesteal_percent: float
) -> String:
	return (
		last_ember_format
		. format(
			{
				"hp": format_number(hp_percent),
				"damage": format_number(damage_percent),
				"lifesteal": format_number(lifesteal_percent),
			}
		)
	)


func describe_fire_dance(cooldown_percent: float) -> String:
	return (
		fire_dance_format
		. format(
			{
				"percent": format_number(cooldown_percent),
			}
		)
	)


func describe_burn(bonus_damage_per_s_percent: float) -> String:
	return burn_format.format({"percent": format_number(bonus_damage_per_s_percent)})


func describe_boomerang(return_damage_percent: float) -> String:
	return boomerang_format.format({"percent": format_number(return_damage_percent)})


func describe_sunfire(
	size_multiplier: float, speed_multiplier: float, cooldown_multiplier: float
) -> String:
	return sunfire_format.format(
		{
			"size": format_number(size_multiplier),
			"speed": format_number((1.0 - speed_multiplier) * 100.0),
			"cooldown": format_number(cooldown_multiplier)
		}
	)


func describe_shatter(count: int, damage_percent: float) -> String:
	return shatter_format.format({"count": str(count), "percent": format_number(damage_percent)})


func describe_korona(duration_ms: float, damage_percent: float, tick_ms: float) -> String:
	return korona_format.format(
		{
			"seconds": format_number(duration_ms / 1000.0),
			"percent": format_number(damage_percent),
			"tick": format_number(tick_ms / 1000.0)
		}
	)


func describe_shard_rain(count: int) -> String:
	return shard_rain_format.format({"count": str(count)})


func describe_wildfire(radius_bonus_percent: float, merges: bool, merge_extra_ms: float) -> String:
	var text := wildfire_format.format({"percent": format_number(radius_bonus_percent)})
	if merges:
		text += wildfire_merge_suffix_format.format(
			{"seconds": format_number(merge_extra_ms / 1000.0)}
		)
	return text


func describe_ember_seed(
	duration_ms: float, radius_px: float, damage_percent: float, tick_ms: float
) -> String:
	return ember_seed_format.format(
		{
			"seconds": format_number(duration_ms / 1000.0),
			"radius": format_number(radius_px),
			"percent": format_number(damage_percent),
			"tick": format_number(tick_ms / 1000.0)
		}
	)


func describe_extra_jumps(count: int) -> String:
	var template := CountText.pick(count, extra_jumps_one_format, extra_jumps_format)
	return template.format({"count": str(count)})


func describe_fork_strike(count: int) -> String:
	return fork_strike_format.format({"count": str(count)})


func describe_jump_growth(growth_percent: float, price_percent: float) -> String:
	return jump_growth_format.format(
		{"growth": format_number(growth_percent), "price": format_number(price_percent)}
	)


func describe_ricochet(bounces: int, loss_percent: float) -> String:
	return ricochet_format.format({"count": str(bounces), "percent": format_number(loss_percent)})


func describe_lingering(seconds: float, percent_per_s: float) -> String:
	return lingering_format.format(
		{"seconds": format_number(seconds), "percent": format_number(percent_per_s)}
	)


func describe_pull(distance_px: float) -> String:
	return pull_format.format({"distance": format_number(distance_px)})


func describe_beam_focus(heat_speed_percent: float, range_price_percent: float) -> String:
	return beam_focus_format.format(
		{"percent": format_number(heat_speed_percent), "price": format_number(range_price_percent)}
	)


func describe_split_beam(extra_targets: int, damage_percent: float) -> String:
	var template := CountText.pick(extra_targets, split_beam_one_format, split_beam_format)
	return template.format({"count": str(extra_targets), "percent": format_number(damage_percent)})


func describe_chain_fuse(radius_px: float, bonus_percent: float) -> String:
	return chain_fuse_format.format(
		{"radius": format_number(radius_px), "percent": format_number(bonus_percent)}
	)


func describe_reverb(damage_percent: float, max_per_second: int) -> String:
	return reverb_format.format(
		{"percent": format_number(damage_percent), "count": str(max_per_second)}
	)


func describe_death_spark(damage_percent: float, radius_px: float, max_per_second: int) -> String:
	return (
		death_spark_format
		. format(
			{
				"percent": format_number(damage_percent),
				"radius": format_number(radius_px),
				"count": str(max_per_second),
			}
		)
	)


func describe_overcharge(every_nth_cast: int, damage_percent: float, size_factor: float) -> String:
	return (
		overcharge_format
		. format(
			{
				"count": str(every_nth_cast),
				"percent": format_number(damage_percent),
				"size": format_number(size_factor),
			}
		)
	)


func describe_projectile_pull(radius_px: float, speed_price_percent: float) -> String:
	return projectile_pull_format.format(
		{"radius": format_number(radius_px), "percent": format_number(speed_price_percent)}
	)


func describe_delayed_blast(delay_ms: float, damage_percent: float, radius_px: float) -> String:
	return (
		delayed_blast_format
		. format(
			{
				"seconds": format_number(delay_ms / 1000.0),
				"percent": format_number(damage_percent),
				"radius": format_number(radius_px),
			}
		)
	)


func describe_pack(extra_spirits: int) -> String:
	var template := CountText.pick(extra_spirits, pack_one_format, pack_format)
	return template.format({"count": str(extra_spirits)})


func describe_companion_boost(
	speed_percent: float, range_percent: float, faster_ms: float
) -> String:
	return (
		companion_boost_format
		. format(
			{
				"speed": format_number(speed_percent),
				"range": format_number(range_percent),
				"seconds": format_number(faster_ms / 1000.0),
			}
		)
	)


func describe_companion_return(explosion_percent: float, radius_px: float) -> String:
	return companion_return_format.format(
		{"percent": format_number(explosion_percent), "radius": format_number(radius_px)}
	)


func describe_burnout(lifetime_ms: float, explosion_percent: float, radius_px: float) -> String:
	return (
		burnout_format
		. format(
			{
				"seconds": format_number(lifetime_ms / 1000.0),
				"percent": format_number(explosion_percent),
				"radius": format_number(radius_px),
			}
		)
	)


func describe_seeking(turn_deg_per_s: float, speed_price_percent: float) -> String:
	return seeking_format.format(
		{"degrees": format_number(turn_deg_per_s), "percent": format_number(speed_price_percent)}
	)


func describe_life_damage(life_percent: float, price_percent: float) -> String:
	return life_damage_format.format(
		{"percent": format_number(life_percent), "price": format_number(price_percent)}
	)


func describe_speed_damage(percent_per_step: float, step: float, price_percent: float) -> String:
	return (
		speed_damage_format
		. format(
			{
				"percent": format_number(percent_per_step),
				"step": format_number(step),
				"price": format_number(price_percent),
			}
		)
	)


func describe_no_crit(damage_percent: float) -> String:
	return no_crit_format.format({"percent": format_number(damage_percent)})


func describe_crit_only(crit_damage_percent: float, price_percent: float) -> String:
	return crit_only_format.format(
		{"percent": format_number(crit_damage_percent), "price": format_number(price_percent)}
	)


func describe_regen_damage(regen_percent: float, heal_factor: float) -> String:
	return regen_damage_format.format(
		{"percent": format_number(regen_percent), "heal": format_number(heal_factor * 100.0)}
	)


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jede Vorlage ist gesetzt und hat ihre
## Platzhalter.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var required_placeholders: Dictionary[String, PackedStringArray] = {
		"additional_projectiles_format": PackedStringArray(["count", "angle"]),
		"additional_projectiles_one_format": PackedStringArray(["count", "angle"]),
		"cooldown_reduction_format": PackedStringArray(["percent"]),
		"damage_bonus_format": PackedStringArray(["percent"]),
		"flat_damage_bonus_format": PackedStringArray(["amount"]),
		"projectile_speed_bonus_format": PackedStringArray(["percent"]),
		"directional_ring_format": PackedStringArray(["tiers"]),
		"piercing_format": PackedStringArray(["hits"]),
		"crit_shots_after_blink_format": PackedStringArray(["shots"]),
		"explosion_format": PackedStringArray(["radius", "damage"]),
		"area_bonus_format": PackedStringArray(["percent"]),
		"area_penalty_format": PackedStringArray(["percent"]),
		"pickup_radius_format": PackedStringArray(["percent"]),
		"move_speed_format": PackedStringArray(["percent"]),
		"crit_chance_format": PackedStringArray(["percent"]),
		"crit_damage_format": PackedStringArray(["percent"]),
		"regen_bonus_format": PackedStringArray(["amount"]),
		"regen_instant_heal_suffix_format": PackedStringArray(["percent"]),
		"spark_souls_format": PackedStringArray(["count"]),
		"spark_souls_pierce_suffix_format": PackedStringArray(["pierce"]),
		"phoenix_ash_format": PackedStringArray(["percent"]),
		"instant_heal_format": PackedStringArray(["percent"]),
		"instant_xp_format": PackedStringArray(["amount"]),
		"cloak_vulnerability_format": PackedStringArray(["percent"]),
		"second_wave_format": PackedStringArray(["seconds"]),
		"unlock_text": PackedStringArray(),
		"radius_boost_format": PackedStringArray(["percent"]),
		"meteor_extra_strikes_format": PackedStringArray(["count"]),
		"meteor_extra_strikes_one_format": PackedStringArray(["count"]),
		"meteor_damage_boost_format": PackedStringArray(["percent"]),
		"worldbreaker_format": PackedStringArray(["interval", "warning"]),
		"starfall_format": PackedStringArray(["damage", "interval"]),
		"ember_crater_format": PackedStringArray(["damage"]),
		"damage_price_format": PackedStringArray(["damage"]),
		"cooldown_price_format": PackedStringArray(["interval"]),
		"heartbeat_format": PackedStringArray(["radius", "damage"]),
		"radius_price_format": PackedStringArray(["radius"]),
		"eternal_ember_format": PackedStringArray(["seconds"]),
		"scorch_format": PackedStringArray(["seconds", "percent"]),
		"long_shot_format": PackedStringArray(["percent", "step", "max"]),
		"knockback_format": PackedStringArray(["distance"]),
		"tinder_format": PackedStringArray(["stacks", "percent", "seconds"]),
		"steady_hand_format": PackedStringArray(["percent", "seconds"]),
		"impact_format": PackedStringArray(["percent", "seconds"]),
		"ash_veil_format": PackedStringArray(["percent"]),
		"headwind_format": PackedStringArray(["percent", "seconds"]),
		"spreading_fire_format": PackedStringArray(["count"]),
		"focus_format": PackedStringArray(["percent", "max"]),
		"tailwind_format": PackedStringArray(["speed", "damage"]),
		"solstice_format": PackedStringArray(["size", "damage"]),
		"seeking_shards_format": PackedStringArray(["radius"]),
		"afterglow_format": PackedStringArray(["percent"]),
		"last_ember_format": PackedStringArray(["hp", "damage", "lifesteal"]),
		"fire_dance_format": PackedStringArray(["percent"]),
		"burn_format": PackedStringArray(["percent"]),
		"boomerang_format": PackedStringArray(["percent"]),
		"sunfire_format": PackedStringArray(["size", "speed", "cooldown"]),
		"shatter_format": PackedStringArray(["count", "percent"]),
		"ember_seed_format": PackedStringArray(["seconds", "radius", "percent", "tick"]),
		"korona_format": PackedStringArray(["seconds", "percent", "tick"]),
		"shard_rain_format": PackedStringArray(["count"]),
		"wildfire_format": PackedStringArray(["percent"]),
		"wildfire_merge_suffix_format": PackedStringArray(["seconds"]),
		"element_conversion_format": PackedStringArray(["element"]),
		"status_power_bonus_format": PackedStringArray(["percent"]),
		"extra_jumps_format": PackedStringArray(["count"]),
		"extra_jumps_one_format": PackedStringArray(["count"]),
		"fork_strike_format": PackedStringArray(["count"]),
		"jump_growth_format": PackedStringArray(["growth", "price"]),
		"ricochet_format": PackedStringArray(["count", "percent"]),
		"seeking_format": PackedStringArray(["degrees", "percent"]),
		"beam_focus_format": PackedStringArray(["percent", "price"]),
		"split_beam_format": PackedStringArray(["count", "percent"]),
		"split_beam_one_format": PackedStringArray(["count", "percent"]),
		"pack_format": PackedStringArray(["count"]),
		"pack_one_format": PackedStringArray(["count"]),
		"companion_boost_format": PackedStringArray(["speed", "range", "seconds"]),
		"companion_return_format": PackedStringArray(["percent", "radius"]),
		"chain_fuse_format": PackedStringArray(["radius", "percent"]),
		"reverb_format": PackedStringArray(["percent", "count"]),
		"death_spark_format": PackedStringArray(["percent", "radius", "count"]),
		"overcharge_format": PackedStringArray(["count", "percent", "size"]),
		"projectile_pull_format": PackedStringArray(["radius", "percent"]),
		"delayed_blast_format": PackedStringArray(["seconds", "percent", "radius"]),
		"burnout_format": PackedStringArray(["seconds", "percent", "radius"]),
		"lingering_format": PackedStringArray(["seconds", "percent"]),
		"pull_format": PackedStringArray(["distance"]),
		"life_damage_format": PackedStringArray(["percent", "price"]),
		"speed_damage_format": PackedStringArray(["percent", "step", "price"]),
		"no_crit_format": PackedStringArray(["percent"]),
		"crit_only_format": PackedStringArray(["percent", "price"]),
		"regen_damage_format": PackedStringArray(["percent", "heal"]),
	}
	for kind: Element.Kind in [Element.Kind.FIRE, Element.Kind.FROST, Element.Kind.LIGHTNING]:
		if str(element_names.get(kind, "")).strip_edges().is_empty():
			problems.append("element_names: Name für %s fehlt." % Element.Kind.keys()[kind])
	for property_name in required_placeholders:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), required_placeholders[property_name]
			)
		)
	for talent_problem in chain_lightning_talents.validate():
		problems.append("chain_lightning_talents: %s" % talent_problem)
	for talent_problem in pulse_talents.validate():
		problems.append("pulse_talents: %s" % talent_problem)
	for talent_problem in frost_lance_talents.validate():
		problems.append("frost_lance_talents: %s" % talent_problem)
	for talent_problem in ember_beam_talents.validate():
		problems.append("ember_beam_talents: %s" % talent_problem)
	for talent_problem in ember_spirits_talents.validate():
		problems.append("ember_spirits_talents: %s" % talent_problem)
	for talent_problem in rune_mine_talents.validate():
		problems.append("rune_mine_talents: %s" % talent_problem)
	problems.append_array(card_texts.validate())
	return problems
