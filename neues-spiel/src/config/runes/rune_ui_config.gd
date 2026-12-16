class_name RuneUiConfig
extends Resource
## Wortlaute, Farben und Maße rund um Stäbe und Runen (PRD Stäbe/Runen/Passivbaum 5.7): das
## Runen-Fenster, die Infokästen von Runen und Stäben und die Zeilen im Regeln-Fenster. Eine
## Instanz in `RuneCatalog.ui`. Zahlen kommen aus den Runen, hier stehen nur die Vorlagen.

@export_group("Aussehen")
## Akzentfarbe des Runen-Fensters (Regel 14): Bernstein, deutlich anders als Warlock-Violett,
## Eisblau und Geistergrün.
@export var accent_color: Color = Color("#e8a13a")
## Kantenlänge jedes Runenplatzes in Pixeln (mindestens 44); alle Plätze sind gleich groß
## (PRD GUI-Untermenüs P1).
@export var slot_size_px: int = 64
## Höhe einer Zeile im Fenster „Rune wählen“ in Pixeln (mindestens 44; zwei Zeilen Text).
@export var list_row_height_px: int = 60
## Deckkraft einer Rune, die nicht zur Fertigkeit passt (0 bis 1).
@export var inactive_alpha: float = 0.45
## Die Namen der Tags in der Reihenfolge ihrer Bits (Projektil, Fläche, Feuer, Aura, Bewegung,
## Frost, Blitz, Kette, Kanal, Begleiter, Falle).
@export var tag_names: Array[String] = [
	"Projektil",
	"Fläche",
	"Feuer",
	"Aura",
	"Bewegung",
	"Frost",
	"Blitz",
	"Kette",
	"Kanal",
	"Begleiter",
	"Falle",
]

@export_group("Texte")
## Steht statt des Satzes, was der Stab tut, solange keine Fertigkeits-Rune in ihm steckt.
@export var no_skill_hint_text: String = (
	"In diesem Stab steckt keine Fertigkeits-Rune. " + "Ohne sie startet kein Kampf."
)
## Knopf hinter einer Rune der Liste, von der genug zum Verschmelzen da sind.
@export var merge_button_text: String = "Verschmelzen"
## Tooltip dieses Knopfs. Platzhalter: {count} = Runen je Verschmelzen, {level} = die Stufe danach,
## {cost} = Kosten.
@export var merge_tooltip_format: String = (
	"{count} gleiche Runen werden eine der Stufe {level}. " + "Kostet {cost}."
)
## Die Kosten des Verschmelzens im Text. Platzhalter: {quantity}, {item}.
@export var merge_cost_format: String = "{quantity} × {item}"
## Knopf im Charakter-Screen, der das Runen-Fenster des Stabs im aktiven Raster öffnet.
@export var open_button_text: String = "Runen im Stab"
## Zusätzliche Geschosse im Fächer.
@export var fan_format: String = "+{count} Geschosse im Fächer"
## Zusätzliche Geschosse im Ring.
@export var ring_format: String = "+{count} Geschosse im Ring"
## Durchschlag um einen Gegner.
@export var pierce_one_text: String = "durchschlägt 1 weiteren Gegner"
## Durchschlag um mehrere Gegner.
@export var pierce_many_format: String = "durchschlägt {count} weitere Gegner"
## Explosion beim Einschlag.
@export
var explosion_format: String = "Explosion beim Einschlag (Radius {radius}, {percent} % Schaden)"
## Mehr Geschosstempo.
@export var speed_format: String = "+{percent} % Geschosstempo"
## Mehr Schaden.
@export var damage_bonus_format: String = "+{percent} % Schaden"
## Weniger Schaden (Preis).
@export var damage_penalty_format: String = "−{percent} % Schaden"
## Kürzere Abklingzeit.
@export var cooldown_reduction_format: String = "−{percent} % Abklingzeit"
## Längere Abklingzeit (Preis).
@export var cooldown_cost_format: String = "+{percent} % Abklingzeit"
## Der Preis einer Rune hinter ihrer Wirkung.
@export var price_format: String = "Preis: {price}"
## Statt des Preises bei einer Rune, deren Zusatzbonus ihn erlässt (Entfesselt). Platzhalter:
## {bonus}.
@export var waived_price_format: String = "Preis: entfällt ({bonus})"
## Trenner zwischen den Teilen einer Wirkung.
@export var part_separator: String = " · "
## Trenner zwischen zwei Preisen.
@export var price_separator: String = ", "
## Eine Zeile je Stufe im Infokasten einer Rune.
@export var level_line_format: String = "Stufe {level}: {text}"
## Eine Zeile je Stufe über der Grenze des Verschmelzens auf der Runen-Seite: Stufe 4 gibt es nur
## durch Überladen beim Verderben, höher nur mit Zuschlägen (Lehrmeister, Zusatzboni; PRD
## Barriere/Schwarzglut/Verderben 6.3).
@export
var effective_level_line_format: String = "Stufe {level} (über Verderben und Zuschläge): {text}"
## Marke vor der Stufe, die die Rune selbst hat.
@export var own_level_mark: String = "▶ "
## Erste Zeile im Infokasten einer Unterstützungs-Rune mit Tag-Bedingung.
@export var support_kind_format: String = "Unterstützungs-Rune · passt zu: {tags}"
## Erste Zeile einer Unterstützungs-Rune ohne Bedingung.
@export var support_kind_any_text: String = "Unterstützungs-Rune · passt zu jeder Fertigkeit"
## Erste Zeile im Infokasten einer Fertigkeits-Rune.
@export var skill_kind_text: String = "Fertigkeits-Rune: bestimmt, was der Stab zaubert"
## Letzte Zeile im Infokasten einer Unterstützungs-Rune; {count} = Runen je Verschmelzen.
@export var item_hint_format: String = (
	"Wirkt nur in einem Stab. {count} gleiche Runen werden beim Juwelier "
	+ "eine der nächsten Stufe."
)
## Der Satz, was der Stab gerade tut.
@export var summary_format: String = "{skill}: {parts}"
## Ein Geschoss im Satz.
@export var projectiles_one_text: String = "1 Geschoss"
## Mehrere Geschosse im Satz.
@export var projectiles_many_format: String = "{count} Geschosse"
## Durchschlag im Satz.
@export var summary_pierce_format: String = "durchschlägt {count} Gegner"
## Abklingzeit im Satz.
@export var summary_cooldown_format: String = "Abklingzeit {seconds} s"
## Trenner der Teile des Satzes.
@export var summary_separator: String = ", "
## Änderung des Schadens pro Sekunde gegenüber dem leeren Stab; {sign} ist + oder −.
@export
var dps_change_format: String = "Schaden pro Sekunde: {sign}{percent} % gegenüber dem leeren Stab"
## Zeile der Fertigkeits-Rune im Infokasten eines Stabs.
@export var staff_skill_format: String = "Fertigkeit: {name}"
## Dieselbe Zeile ohne Fertigkeits-Rune.
@export var staff_no_skill_text: String = "Fertigkeit: ◇ keine (ohne sie startet kein Kampf)"
## Zeile der Unterstützungs-Plätze im Infokasten eines Stabs.
@export var staff_support_format: String = "Unterstützung: {slots}"
## Ein freier Platz in dieser Zeile.
@export var slot_free_text: String = "◇ frei"
## Ein belegter Platz in dieser Zeile.
@export var slot_filled_format: String = "◆ {name} (Stufe {level})"
## Ein belegter Platz, dessen Rune im Stab höher wirkt; {effective} = die Stufe, auf der sie wirkt.
@export var slot_boosted_format: String = "◆ {name} (Stufe {level}, wirkt als Stufe {effective})"
## Zeile im Tooltip eines Platzes, dessen Rune im Stab höher wirkt.
@export
var boosted_level_format: String = "Stufe {level}, wirkt in diesem Stab als Stufe {effective}"
## Herleitung der wirkenden Stufe im Tooltip eines Platzes (PRD Barriere/Schwarzglut/Verderben
## 6.4); {level} = Stufe der Rune, {bonuses} = die Zuschläge, {sum} = Summe ohne Deckel.
@export var level_derivation_format: String = "Stufe {level} {bonuses} = Stufe {sum}"
## Ein Zuschlag in der Herleitung; {sign} = + oder −, {amount} = Stufen, {source} = Quelle.
@export var level_bonus_format: String = "{sign} {amount} {source}"
## Zusatz, wenn die Summe über der höchsten Stufe mit Werten liegt; {max} = diese Stufe.
@export
var level_capped_format: String = "Mehr als Stufe {max} gibt es nicht: Sie wirkt als Stufe {max}."
## Hinweis an einer Leitrune im Tooltip ihres Platzes.
@export var guide_text: String = "Wirkt selbst nicht: Sie hebt die Rune im Platz rechts daneben."
## Hinweis im Tooltip eines Platzes, wenn Gebändigte Glut (Runenmeister) den Nachteil eines
## zweischneidigen Zusatzbonus aufhebt; {bonus} = Name des Bonus.
@export
var tamed_bonus_hint_format: String = "Gebändigte Glut: Der Nachteil von „{bonus}“ wirkt nicht."
## Tooltip eines Platzes, den eine gefräßige Rune links daneben mitbelegt; {name} = ihr Name.
@export var blocked_slot_tooltip_format: String = (
	"Belegt von {name} (Gefräßig: zwei Plätze). " + "Klicken: tauschen oder herausnehmen"
)
## Ein solcher Platz in der Zeile der Unterstützungs-Plätze im Infokasten eines Stabs.
@export var slot_blocked_text: String = "◆ belegt (Gefräßig)"
## Trenner zwischen den Plätzen.
@export var slot_separator: String = " · "
## Hinweis an einer Rune, die nicht zur Fertigkeit passt (Runen-Fenster, „Rune wählen“, Infokasten
## im Lager); {skill} = Name der Fertigkeit, {tags} = was die Rune braucht.
@export var inactive_format: String = "Wirkt nicht mit {skill} (braucht {tags})"
## Hinweis an Schlüsselknoten, Stabeigenschaften und Kunstwerken, die mit dem Start-Zauber nicht
## wirken (`SpellFit`, PRD Kettenblitz/Pulsschlag 4.4); {skill} = Name des Zaubers.
@export var fit_none_format: String = "Wirkt nicht mit {skill}"
## Dasselbe, wenn nur der Preis wirkt (z. B. Scharfschütze mit dem Pulsschlag).
@export var fit_price_only_format: String = "Mit {skill} wirkt nur der Preis, nicht der Bonus"
## Dasselbe, wenn nur der Bonus wirkt (z. B. Aschenmeer mit dem Pulsschlag).
@export var fit_bonus_only_format: String = "Mit {skill} wirkt nur der Bonus, nicht der Preis"
## Dasselbe, wenn nur ein Teil wirkt.
@export var fit_part_format: String = "Mit {skill} wirkt nur ein Teil davon"
## Zeile je Runenwort im Stab (Runen-Fenster, PRD Zauber, Auslöser, Runenwörter 6.4); {name} = Name
## des Worts, {level} = seine Stufe.
@export var rune_word_line_format: String = "Runenwort: {name} (Stufe {level})"
## Hinweis im Runen-Fenster, wenn ein Wort zum ersten Mal im Stab entsteht; {name} = Name(n).
@export var rune_word_discovered_format: String = "Neues Runenwort entdeckt: {name}!"
## So lange steht der Hinweis nach dem Entdecken oder Lesen, in Sekunden (danach verschwindet er).
@export var word_note_visible_s: float = 8.0
## Der Hintergrund, gegen den Text in der Farbe eines Worts lesbar sein muss: die hellste Fläche der
## Fenster im Theme (Regel 14).
@export var text_background_color: Color = Color(0.14117648, 0.21960784, 0.18431373)
## Mindestkontrast dieses Texts; reicht die Farbe des Worts nicht, wird sie aufgehellt.
@export var min_text_contrast: float = 4.5
## Breite der Linie, die die Plätze eines Worts verbindet, in Pixeln.
@export var word_link_width_px: float = 3.0
## Abstand des leuchtenden Rands um die Plätze eines Worts, in Pixeln.
@export var word_link_halo_px: float = 3.0
## Deckkraft des äußeren Scheins von Linie und Rand (0 bis 1); beim Entdecken stärker.
@export_range(0.0, 1.0, 0.01) var word_link_glow_alpha: float = 0.3
## So lange pulsiert der Schein eines neu entdeckten Worts, in Sekunden.
@export var word_discovery_pulse_s: float = 1.4
## Höchste Stärke des Pulses mit „Blitzen verringern“ (statt 1).
@export_range(0.0, 1.0, 0.01) var word_discovery_reduced_pulse: float = 0.35
## Funken des Entdeckungs-Effekts am Hinweis (ohne „Bewegung verringern“).
@export var word_burst_amount: int = 36
## Lebensdauer eines Funkens in Sekunden.
@export var word_burst_lifetime_s: float = 0.9
## Anfangstempo der Funken in Pixeln pro Sekunde (kleinstes und größtes).
@export var word_burst_speed_px: Vector2 = Vector2(40.0, 110.0)
## Ton beim Entdecken eines Worts.
@export var word_discovered_sound: SoundEvent.Id = SoundEvent.Id.RUNE_WORD_DISCOVERED
## Hinweis nach dem ersten Sieg über den Boss einer Fertigkeits-Rune; {name} = Name der Rune.
@export var skill_rune_granted_format: String = (
	"Neue Fertigkeits-Rune: {name}. Sie liegt in einer Tasche oder im Lager; setz sie im "
	+ "Runen-Fenster in einen Stab."
)
## Derselbe Hinweis, wenn kein Platz war; sie kommt beim nächsten Boss-Kampf oder Spielstart.
@export var skill_rune_waiting_format: String = (
	"Fertigkeits-Rune {name} wartet: In Taschen und Lager ist kein Platz. Mach Platz, dann kommt "
	+ "sie nach dem nächsten Boss-Kampf oder beim nächsten Spielstart."
)
## Zeile im Regeln-Fenster, woher eine Fertigkeits-Rune kommt; {name} = Rune, {boss} = Boss.
@export var skill_rune_source_format: String = (
	"{name}: sicher beim ersten Sieg im Boss-Kampf „{boss}“. Wer ihn schon besiegt hat, findet "
	+ "sie in einer Tasche oder im Lager."
)
## Dieselbe Zeile für eine Rune aus einem Dungeon; {name} = Rune, {dungeon} = Dungeon,
## {tier} = Stufe.
@export var skill_rune_dungeon_source_format: String = (
	"{name}: sicher beim ersten Abschluss von {dungeon} auf Stufe {tier}. Wer sie schon geschafft "
	+ "hat, findet sie in einer Tasche oder im Lager."
)
## Hinweis an einer Wechsel-Rune hinter einer anderen: Nur die vordere wechselt das Element.
@export
var overridden_text: String = "Wirkt nicht: Die Wechsel-Rune davor wechselt das Element schon"
## Runen-Fenster ohne Stab im aktiven Raster.
@export var no_staff_text: String = (
	"Im aktiven Raster liegt kein Stab. " + "Lege einen Stab hinein, um seine Runen zu sehen."
)
## Beschriftung unter dem Platz der Fertigkeits-Rune.
@export var skill_caption: String = "Fertigkeit"
## Beschriftung unter einem Platz für Unterstützungs-Runen; {number} zählt ab 1.
@export var support_caption_format: String = "Unterstützung {number}"
## Titel des Fensters „Rune wählen“ für den Platz der Fertigkeits-Rune.
@export var picker_skill_title: String = "Fertigkeits-Rune wählen"
## Titel desselben Fensters für einen Platz der Unterstützungs-Runen.
@export var picker_support_title: String = "Unterstützungs-Rune wählen"
## Überschrift über der Rune, die gerade im Platz steckt.
@export var picker_current_heading: String = "Steckt jetzt"
## Knopf, der die Rune aus dem Platz nimmt.
@export var picker_remove_text: String = "Herausnehmen"
## Überschrift der Liste im Fenster.
@export var picker_list_heading: String = "Runen im Lager"
## Liste ohne passende Unterstützungs-Rune.
@export var empty_list_text: String = (
	"Du hast keine passende Unterstützungs-Rune im Lager. "
	+ "Runen findest du in Silber- und Gold-Truhen, bei Bossen und beim Händler."
)
## Liste ohne Fertigkeits-Rune (sie fällt nicht als Beute).
@export var empty_skill_list_text: String = (
	"Du hast keine freie Fertigkeits-Rune im Lager. "
	+ "Steckt sie in einem anderen Stab, nimm sie dort heraus."
)
## Tooltip eines freien Platzes.
@export var empty_slot_tooltip: String = "Freier Runenplatz. Klicken: Rune wählen."
## Zusatz im Tooltip eines belegten Platzes.
@export var remove_hint: String = "Klicken: tauschen oder herausnehmen"
## Zusatz im Tooltip einer Rune in der Liste.
@export var insert_hint: String = "Klicken: in den ersten freien Platz setzen"
## Eine Zeile der Liste: Name mit Stufe und Anzahl, darunter die Wirkung.
@export var list_row_format: String = "{name} ×{count}\n{effect}"
## Beschriftung unter dem Bindungsplatz eines Boss-Stabs (PRD Zauber, Auslöser, Runenwörter 5.1).
@export var bound_caption: String = "Gebunden"
## Beschriftung unter dem Auslöser-Platz.
@export var trigger_caption: String = "Auslöser"
## Zeichen zwischen Auslöser- und Bindungsplatz: Der Auslöser zündet den gebundenen Zauber.
@export var bound_link_text: String = "⟶"
## Überschrift über Bindungs- und Auslöser-Platz.
@export var bound_heading: String = "Zweitzauber"
## Satz unter den beiden Plätzen, solange der Bindungsplatz frei ist.
@export var bound_empty_text: String = (
	"Bindungsplatz: Eine zweite Fertigkeits-Rune wirkt hier nie von selbst, nur über die "
	+ "Auslöser-Rune daneben."
)
## Derselbe Satz mit gebundenem Zauber, aber ohne Auslöser-Rune; {spell} = Name des Zaubers.
@export var bound_without_trigger_format: String = (
	"{spell} ist gebunden, tut aber nichts: " + "Es fehlt eine Auslöser-Rune."
)
## Derselbe Satz, wenn beide Plätze belegt sind; {spell} = Zauber, {trigger} = Auslöser-Rune.
@export var bound_ready_format: String = "{trigger} wirkt {spell}."
## Derselbe Satz mit Auslöser-Rune, aber ohne gebundenen Zauber; {trigger} = Auslöser-Rune.
@export var trigger_without_bound_format: String = (
	"{trigger} steckt, aber im Bindungsplatz " + "fehlt ein Zauber."
)
## Tooltip des freien Bindungsplatzes.
@export var empty_bound_tooltip: String = (
	"Bindungsplatz: eine zweite Fertigkeits-Rune, nicht dieselbe wie die erste. "
	+ "Klicken: Rune wählen."
)
## Tooltip des freien Auslöser-Platzes.
@export var empty_trigger_tooltip: String = (
	"Auslöser-Platz: bestimmt, wann der gebundene Zauber wirkt. " + "Klicken: Rune wählen."
)
## Titel des Fensters „Rune wählen“ für den Bindungsplatz.
@export var picker_bound_title: String = "Gebundenen Zauber wählen"
## Titel desselben Fensters für den Auslöser-Platz.
@export var picker_trigger_title: String = "Auslöser-Rune wählen"
## Liste ohne Auslöser-Rune.
@export var empty_trigger_list_text: String = (
	"Keine Auslöser-Rune im Lager. " + "Sie fallen in Truhen und bei Bossen."
)
## Erste Zeile im Infokasten einer Auslöser-Rune.
@export
var trigger_kind_text: String = "Auslöser-Rune · passt nur in den Auslöser-Platz eines Boss-Stabs"

@export_group("Regeln-Fenster und Enzyklopädie")
## Überschrift der Grundregeln auf der Seite „Stäbe und Runen“.
@export var info_rules_heading: String = "Stäbe und Runen"
## Die Grundregeln, eine Zeile je Eintrag. Platzhalter: {max_slots} = höchste Zahl an Plätzen für
## Unterstützungs-Runen, {max_level} = höchste Runenstufe, {merge_count} = Runen je Verschmelzen.
@export var info_rules_lines: Array[String] = [
	(
		"Dein Stab bestimmt, was du zauberst: In ihm steckt eine Fertigkeits-Rune und, je nach "
		+ "Stab, bis zu {max_slots} Unterstützungs-Runen. Ab Meisterwerk hat ein Stab einen Platz "
		+ "mehr."
	),
	(
		"Dein Stab gibt den Grundwert deines Angriffsschadens, die Qualität hebt ihn "
		+ "(Meisterwerk +20 %). Alle Prozente auf Schaden, von Ausrüstung, Passivbaum, Runen, "
		+ "Talenten und Karten, zählen zusammen und rechnen von diesem Grundwert: Ein stärkerer "
		+ "Stab hebt also alles, was Prozente gibt."
	),
	(
		"Im aktiven Raster liegt immer nur ein Stab. Im Lager dürfen beliebig viele liegen, jeder "
		+ "mit seinen eigenen Runen."
	),
	"Ohne Stab mit Fertigkeits-Rune im aktiven Raster startet kein Dungeon und kein Boss-Kampf.",
	(
		"Runen setzt du im Runen-Fenster ein und nimmst sie dort wieder heraus, jederzeit außerhalb "
		+ "eines Kampfs und ohne Kosten. Ein Klick auf einen Runenplatz zeigt die Runen, die "
		+ "hineinpassen. Das Fenster öffnet sich per Rechtsklick auf einen Stab und über den Knopf "
		+ "im Charakter-Screen."
	),
	(
		"Dieselbe Unterstützungs-Rune passt nur einmal in einen Stab. Eine Rune, die nicht zur "
		+ "Fertigkeit passt, steckt im Stab, wirkt aber nicht."
	),
	(
		"Wechsel-Runen wechseln das Element der Fertigkeit, z. B. zu Frost oder Blitz. Stecken zwei "
		+ "im Stab, wirkt nur die vordere; die andere ist ausgegraut."
	),
	(
		"Runen gibt es in {max_level} Stufen. Sie wirken im Dungeon und im Boss-Kampf. Manche "
		+ "haben einen Preis: weniger Schaden je Geschoss oder eine längere Abklingzeit."
	),
	(
		"Warlock und Deathknight heilen sich an jedem Geschoss, das die Arena verlässt, ohne zu "
		+ "treffen: Zusätzliche Geschosse sind dort ein Risiko."
	),
]
## Überschrift des Abschnitts, woher Runen kommen.
@export var info_sources_heading: String = "Woher Runen kommen"
## Die Quellen, eine Zeile je Eintrag. Platzhalter: {silver}, {gold}, {boss} = Chancen in Prozent,
## {boss_conditions} = ab so vielen Bedingungen fällt Stufe {boss_level}, {merge_count} = Runen je
## Verschmelzen, {merge_cost} = Kosten.
@export var info_sources_lines: Array[String] = [
	"Jeder Spielstand beginnt mit dem Lehrlingsstab und der Fertigkeits-Rune Feuerball.",
	(
		"Silber-Truhe: {silver} % auf eine Unterstützungs- oder Auslöser-Rune der Stufe 1. "
		+ "Gold-Truhe: {gold} %."
	),
	(
		"Boss-Sieg: {boss} % auf eine Unterstützungs- oder Auslöser-Rune zusätzlich zur Beute, "
		+ "{boss_conditions} auf Stufe {boss_level}."
	),
	(
		"Verschmelzen (im Fenster „Rune wählen“): {merge_count} gleiche Runen einer Stufe werden "
		+ "eine der nächsten. Das kostet {merge_cost}."
	),
]
## Die Unterstützungs-Runen, die der Händler verkauft (aus der `ShopConfig`, in ihrer Reihenfolge).
## Platzhalter: {names}.
@export var info_shop_runes_format: String = (
	"Der Händler verkauft diese Unterstützungs-Runen " + "auf Stufe 1: {names}."
)
## Die davon, die nie aus Truhen oder von Bossen kommen (nicht im Beute-Pool der
## `RuneDropConfig`). Platzhalter: {names}.
@export var info_shop_only_format: String = (
	"Nur beim Händler, nie aus Truhen " + "oder von Bossen: {names}."
)
## Hängt an die Quelle einer Fertigkeits-Rune, die der Händler danach verkauft. Platzhalter: {gold}.
@export var skill_rune_shop_after_format: String = "Danach liegt sie beim Händler für {gold} Gold."
## Eine Fertigkeits-Rune ohne Quelle, die der Händler von Anfang an verkauft (Runenmine).
## Platzhalter: {name}, {gold}.
@export
var skill_rune_shop_only_format: String = "{name}: von Anfang an beim Händler für {gold} Gold."
## Überschrift der Rune in der Beute eines Bosses („i“ der Boss-Auswahl).
@export var boss_rune_heading: String = "Rune"
## Die Zeile dazu. Platzhalter: {percent} = Chance, {level} = Stufe der Rune auf dieser Boss-Stufe.
@export var boss_rune_format: String = (
	"{percent} % auf eine Unterstützungs- oder " + "Auslöser-Rune der Stufe {level}"
)
## Zeile eines Stabs ohne Eigenschaft.
@export var info_no_trait_text: String = "Keine Eigenschaft."
## Erste Zeile im Abschnitt einer Fertigkeits-Rune (jede hat einen eigenen Abschnitt unter ihrem
## Namen, damit die Enzyklopädie sie verdecken kann).
@export var info_skill_kind_text: String = "Fertigkeits-Rune: Dieser Zauber ist dein Start-Zauber."
## Verhalten im Dungeon; Platzhalter {text} (aus der Rune).
@export var info_skill_dungeon_format: String = "Im Dungeon: {text}"
## Verhalten im Boss-Kampf; Platzhalter {text} (aus der Rune).
@export var info_skill_boss_format: String = "Im Boss-Kampf: {text}"
## Die Tags des Zaubers; Platzhalter {tags}.
@export var info_skill_tags_format: String = "Tags: {tags}"
## Die Unterstützungs-Runen, die zum Zauber passen; Platzhalter {count}, {names}.
@export var info_skill_fitting_format: String = "Passende Unterstützungs-Runen ({count}): {names}"
## Trenner zwischen den Namen der passenden Runen.
@export var info_name_separator: String = ", "
## Überschrift des Abschnitts, was vom Bestand mit welchem Zauber wirkt (PRD 4.4).
@export var info_fit_heading: String = "Was wirkt mit welchem Zauber"
## Eine Zeile je Bestand (Stäbe, Schlüsselknoten, Talente, Karten, Kunstwerke, Relikte); ohne
## Platzhalter. Gilt in Dungeon und Boss-Kampf.
@export var info_fit_lines: Array[String] = [
	(
		"Unterstützungs-Runen: Welche zu einem Zauber passen, steht bei jedem Zauber oben und an "
		+ "jeder Rune („passt zu …“). Eine Rune, die nicht passt, steckt im Stab, wirkt aber nicht."
	),
	(
		"Stäbe: Lehrmeister, Resonanz, Blutpakt, Runengeflecht, Seelenernte und Salve wirken mit "
		+ "jedem Zauber; Glutstrahl und Glutgeister werfen nicht und bekommen von der Salve nur "
		+ "den Schadensbonus. Brennglas bündelt nur zusätzliche Geschosse, also nur mit Feuerball "
		+ "und Frostlanze."
	),
	(
		"Schlüsselknoten: Blinkfeuer wirkt mit jedem Zauber (die nächsten Würfe bzw. Pulse nach "
		+ "einem Blink). Windglut nur mit Feuerball und Frostlanze."
	),
	(
		"Scharfschütze: Der Bonus gilt nur Geschossen (Feuerball, Frostlanze), der Preis trifft "
		+ "Flächen (Pulsschlag, Runenmine). Aschenmeer: Der Bonus gilt nur Flächen (Pulsschlag, "
		+ "Runenmine), der Preis trifft Geschosse (Feuerball, Frostlanze). Steckt Kettenblitz, "
		+ "Glutstrahl oder Glutgeister im Stab, wirkt von beiden nichts."
	),
	"Flächen-Knoten des Passivbaums: Pulsschlag, Runenmine und die Flächen-Fähigkeiten aus Karten.",
	(
		"Feuerball-Talente und die Meisterkarten des Feuerballs: nur mit dem Feuerball im Stab. "
		+ "Mit einem anderen Zauber werden die Meisterkarten im Lauf nicht angeboten."
	),
	(
		"Karten Feuerwelle, Flammenmantel, Meteorschauer und ihre Verschmelzungen: mit jedem "
		+ "Zauber."
	),
	(
		"Kunstwerke: Zwillingsfeuer, Glutkern und Spiegelbild hängen am Geschoss und wirken nur "
		+ "mit Feuerball und Frostlanze. Alle anderen wirken mit jedem Zauber; Glutsprung und "
		+ "Aschenwirbel hören auf Treffer und Kills deines Start-Zaubers."
	),
	"Relikte Zwillingsdocht und Spiegelscherbe: nur mit Feuerball und Frostlanze.",
	(
		"Warlock und Deathknight heilen sich an Geschossen, die die Arena verlassen, also an "
		+ "Feuerball und Frostlanze. Kettenblitz, Pulsschlag, Glutstrahl, Glutgeister und "
		+ "Runenmine verlassen die Arena nie und heilen sie nie."
	),
	(
		"Zauberecho und Instabil (Zusatzbonus verderbter Runen) wirken nicht auf Glutstrahl und "
		+ "Glutgeister, weil diese nicht werfen; das Zauberecho verlängert dann auch ihre "
		+ "Abklingzeit nicht."
	),
	(
		"Begleiter: Gefolge und Herdenführer im Passivbaum und die Knoten der Berufung "
		+ "Seelenrufer stärken nur Begleiter, heute die Glutgeister. Herdenführer schwächt dafür "
		+ "alle anderen Treffer (Karten, Kunstwerke, Scherbenregen, jeder Zauber ohne Tag "
		+ "Begleiter); Takte wie Brand und Feuerpfützen ändert er nicht."
	),
]
## Überschrift des Abschnitts der Begriffe.
@export var info_terms_heading: String = "Begriffe"
## Ein Begriff mit seiner Erklärung; Platzhalter {term}, {explanation}.
@export var info_term_line_format: String = "{term}: {explanation}"
## Die Begriffe rund um Stäbe und Runen (Begriff -> Erklärung); die Erklärung steht auch im „i“.
@export var info_terms: Dictionary[String, String] = {
	"Fertigkeits-Rune": "Bestimmt, was der Stab zaubert. Jeder Stab hat genau einen Platz dafür.",
	"Unterstützungs-Rune":
	"Verändert, wie die Fertigkeit wirkt, z. B. mehr Geschosse oder Durchschlag.",
	"Runenplatz": "Ein Platz im Stab für eine Rune. Wie viele ein Stab hat, hängt von ihm ab.",
	"Runenstufe":
	(
		"Je höher die Stufe einer Unterstützungs-Rune, desto stärker ihre Wirkung. Hebt ein Stab"
		+ " sie an (Lehrmeister), stehen beide Stufen da: die der Rune und die, auf der sie wirkt."
	),
	"Schaden pro Treffer":
	(
		"Der Grundwert deines Stabs mal alle Zuschläge aus Ausrüstung, Runen, Stabeigenschaft,"
		+ " Passivbaum, Talenten, Karten und Relikten. Die Zuschläge addieren sich, Preise"
		+ " multiplizieren sich. Woher er kommt, steht im Charakter-Screen und im"
		+ " Charakterfenster des Laufs (Tab)."
	),
	"Preis":
	(
		"Was eine Rune kostet: weniger Schaden je Geschoss oder eine längere Abklingzeit. Die"
		+ " Schadens-Preise mehrerer Runen multiplizieren sich: 30 % und 50 % lassen 35 % übrig."
	),
	"Stabeigenschaft":
	"Eine eigene Regel des Stabs. Sie ändert, wie Runen in ihm zählen oder wie er schießt.",
}


## Die Namen der Tags in diesem Bitfeld, mit Komma getrennt.
func describe_tags(tags: int) -> String:
	var names: PackedStringArray = []
	for bit_index in tag_names.size():
		if tags & (1 << bit_index) != 0:
			names.append(tag_names[bit_index])
	return ", ".join(names)


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if slot_size_px < 44 or list_row_height_px < 44:
		problems.append("Runenplätze und Zeilen müssen mindestens 44 Pixel groß sein.")
	problems.append_array(
		ConfigChecks.find_range_problems("inactive_alpha", inactive_alpha, 0.0, 1.0)
	)
	problems.append_array(_find_word_look_problems())
	if tag_names.size() != AbilityTag.Tag.size():
		problems.append(
			"tag_names braucht %d Namen (hat %d)." % [AbilityTag.Tag.size(), tag_names.size()]
		)
	var placeholders := _get_placeholders()
	for property_name in placeholders:
		var template: String = get(property_name)
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, template, placeholders[property_name]
			)
		)
	return problems


## Die Werte der Optik der Runenwörter (Etappe 15).
func _find_word_look_problems() -> Array[String]:
	var problems: Array[String] = []
	var positives: Dictionary[String, float] = {
		"word_note_visible_s": word_note_visible_s,
		"min_text_contrast": min_text_contrast,
		"word_link_width_px": word_link_width_px,
		"word_discovery_pulse_s": word_discovery_pulse_s,
		"word_burst_lifetime_s": word_burst_lifetime_s,
	}
	for property_name in positives:
		if positives[property_name] <= 0.0:
			problems.append("%s muss größer als 0 sein." % property_name)
	if word_link_halo_px < 0.0 or word_burst_amount < 1:
		problems.append("word_link_halo_px < 0 oder word_burst_amount < 1.")
	if word_burst_speed_px.x < 0.0 or word_burst_speed_px.y < word_burst_speed_px.x:
		problems.append("word_burst_speed_px: 0 ≤ kleinstes ≤ größtes.")
	return problems


func _get_placeholders() -> Dictionary[String, PackedStringArray]:
	return {
		"fan_format": PackedStringArray(["count"]),
		"bound_caption": PackedStringArray([]),
		"trigger_caption": PackedStringArray([]),
		"bound_link_text": PackedStringArray([]),
		"bound_heading": PackedStringArray([]),
		"bound_empty_text": PackedStringArray([]),
		"bound_without_trigger_format": PackedStringArray(["spell"]),
		"bound_ready_format": PackedStringArray(["spell", "trigger"]),
		"trigger_without_bound_format": PackedStringArray(["trigger"]),
		"empty_bound_tooltip": PackedStringArray([]),
		"empty_trigger_tooltip": PackedStringArray([]),
		"picker_bound_title": PackedStringArray([]),
		"picker_trigger_title": PackedStringArray([]),
		"empty_trigger_list_text": PackedStringArray([]),
		"trigger_kind_text": PackedStringArray([]),
		"ring_format": PackedStringArray(["count"]),
		"pierce_one_text": PackedStringArray([]),
		"pierce_many_format": PackedStringArray(["count"]),
		"explosion_format": PackedStringArray(["radius", "percent"]),
		"speed_format": PackedStringArray(["percent"]),
		"damage_bonus_format": PackedStringArray(["percent"]),
		"damage_penalty_format": PackedStringArray(["percent"]),
		"cooldown_reduction_format": PackedStringArray(["percent"]),
		"cooldown_cost_format": PackedStringArray(["percent"]),
		"price_format": PackedStringArray(["price"]),
		"waived_price_format": PackedStringArray(["bonus"]),
		"part_separator": PackedStringArray([]),
		"price_separator": PackedStringArray([]),
		"level_line_format": PackedStringArray(["level", "text"]),
		"tamed_bonus_hint_format": PackedStringArray(["bonus"]),
		"effective_level_line_format": PackedStringArray(["level", "text"]),
		"own_level_mark": PackedStringArray([]),
		"support_kind_format": PackedStringArray(["tags"]),
		"support_kind_any_text": PackedStringArray([]),
		"skill_kind_text": PackedStringArray([]),
		"item_hint_format": PackedStringArray(["count"]),
		"summary_format": PackedStringArray(["skill", "parts"]),
		"projectiles_one_text": PackedStringArray([]),
		"projectiles_many_format": PackedStringArray(["count"]),
		"summary_pierce_format": PackedStringArray(["count"]),
		"summary_cooldown_format": PackedStringArray(["seconds"]),
		"summary_separator": PackedStringArray([]),
		"dps_change_format": PackedStringArray(["sign", "percent"]),
		"staff_skill_format": PackedStringArray(["name"]),
		"staff_no_skill_text": PackedStringArray([]),
		"staff_support_format": PackedStringArray(["slots"]),
		"slot_free_text": PackedStringArray([]),
		"slot_filled_format": PackedStringArray(["name", "level"]),
		"slot_boosted_format": PackedStringArray(["name", "level", "effective"]),
		"boosted_level_format": PackedStringArray(["level", "effective"]),
		"level_derivation_format": PackedStringArray(["level", "bonuses", "sum"]),
		"level_bonus_format": PackedStringArray(["sign", "amount", "source"]),
		"level_capped_format": PackedStringArray(["max"]),
		"guide_text": PackedStringArray([]),
		"blocked_slot_tooltip_format": PackedStringArray(["name"]),
		"slot_blocked_text": PackedStringArray([]),
		"slot_separator": PackedStringArray([]),
		"inactive_format": PackedStringArray(["skill", "tags"]),
		"fit_none_format": PackedStringArray(["skill"]),
		"fit_price_only_format": PackedStringArray(["skill"]),
		"fit_bonus_only_format": PackedStringArray(["skill"]),
		"fit_part_format": PackedStringArray(["skill"]),
		"skill_rune_granted_format": PackedStringArray(["name"]),
		"rune_word_line_format": PackedStringArray(["name", "level"]),
		"rune_word_discovered_format": PackedStringArray(["name"]),
		"skill_rune_waiting_format": PackedStringArray(["name"]),
		"skill_rune_source_format": PackedStringArray(["name", "boss"]),
		"skill_rune_dungeon_source_format": PackedStringArray(["name", "dungeon", "tier"]),
		"skill_rune_shop_after_format": PackedStringArray(["gold"]),
		"skill_rune_shop_only_format": PackedStringArray(["name", "gold"]),
		"info_shop_runes_format": PackedStringArray(["names"]),
		"info_shop_only_format": PackedStringArray(["names"]),
		"info_skill_kind_text": PackedStringArray([]),
		"info_skill_dungeon_format": PackedStringArray(["text"]),
		"info_skill_boss_format": PackedStringArray(["text"]),
		"info_skill_tags_format": PackedStringArray(["tags"]),
		"info_skill_fitting_format": PackedStringArray(["count", "names"]),
		"info_name_separator": PackedStringArray([]),
		"info_fit_heading": PackedStringArray([]),
		"overridden_text": PackedStringArray([]),
		"no_staff_text": PackedStringArray([]),
		"skill_caption": PackedStringArray([]),
		"support_caption_format": PackedStringArray(["number"]),
		"picker_skill_title": PackedStringArray([]),
		"picker_support_title": PackedStringArray([]),
		"picker_current_heading": PackedStringArray([]),
		"picker_remove_text": PackedStringArray([]),
		"picker_list_heading": PackedStringArray([]),
		"empty_list_text": PackedStringArray([]),
		"empty_skill_list_text": PackedStringArray([]),
		"empty_slot_tooltip": PackedStringArray([]),
		"remove_hint": PackedStringArray([]),
		"insert_hint": PackedStringArray([]),
		"list_row_format": PackedStringArray(["name", "count", "effect"]),
	}
