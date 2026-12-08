class_name DungeonUiConfig
extends Resource
## Texte und Maße der Oberfläche des Dungeons (`DungeonHud.tsx`,
## `LevelUpOverlay.tsx` und `DungeonResultScreen.tsx` in TheIdle). Die Referenz schreibt die Texte
## fest in die Komponenten, hier stehen alle an einer Stelle (Regel 8). Die Vorlagen haben benannte
## Platzhalter in geschweiften Klammern (`{hp}`); `validate()` prüft, dass jeder da ist. Die Tasten
## stehen nie im Text: `InputActionText` setzt sie aus der InputMap ein (Regel 3).

@export_group("Start")
## Knopf: den Lauf beginnen. Referenz: "Dungeon betreten".
@export var enter_button: String = "Dungeon betreten"

@export_group("Auswahl")
## Höchste geschaffte Stufe auf der Karte; Platzhalter `{tier}`.
@export var highest_tier_format: String = "Höchste Stufe: {tier}"
## Auf der Karte, solange keine Stufe geschafft ist.
@export var no_progress_text: String = "Noch keine Stufe geschafft"
## Hinweis auf einem gesperrten Dungeon; Platzhalter `{dungeon}` (Name) und `{tier}`.
@export var locked_format: String = "Gesperrt – freischalten: {dungeon} Stufe {tier}"
## Gesperrt, bis ein Boss besiegt ist (PRD_Beute_Fortschrittskette 13); Platzhalter `{boss}`.
@export var locked_boss_format: String = "Gesperrt – freischalten: {boss} besiegen"

@export_group("Dungeon-Fenster")
## Überschrift des Dungeon-Fensters in der Hauptszene.
@export var panel_title: String = "Dungeon"
## Einleitung unter der Überschrift.
@export var panel_intro: String = "Wähle einen Dungeon und eine Stufe. Stärkere Gegner je Stufe."
## Hinweis, solange der Spielstand nicht geladen ist.
@export var panel_not_loaded_text: String = "Der Spielstand ist noch nicht geladen."
## Die gewählte Stufe zwischen den Pfeilen und auf der Kachel; Platzhalter `{tier}`.
@export var tier_label_format: String = "Stufe {tier}"
## Tooltip des linken Pfeils.
@export var tier_down_tooltip: String = "Eine Stufe leichter"
## Tooltip des rechten Pfeils, wenn die nächste Stufe offen ist.
@export var tier_up_tooltip: String = "Eine Stufe schwerer"
## Tooltip des gesperrten rechten Pfeils; Platzhalter `{tier}` (gewählt) und `{next}` (nächste).
@export
var tier_up_locked_tooltip_format: String = "Schaffe Stufe {tier}, um Stufe {next} zu öffnen."
## Tooltip des rechten Pfeils auf der höchsten Stufe eines begrenzten Dungeons; Platzhalter
## `{tier}`.
@export var tier_max_tooltip_format: String = "Stufe {tier} ist die höchste."
## Anzeige der gewählten Stufe neben dem Knopf "Dungeon betreten"; {tier} ist die Stufe.
@export var tier_selected_format: String = "Gewählt: Stufe {tier}"
## Wird an die gewählte Stufe gehängt, wenn sie die Drop-Chancen erhöht (`DropChanceBoost`).
@export var tier_drop_bonus_text: String = " · höhere Drop-Chancen"
## Farbton über dem Bild der Kachel eines gesperrten Dungeons (abgeblendet; PRD GUI-Untermenüs P14:
## nur das Bild, der Grund bleibt in normaler Textfarbe lesbar).
@export var locked_modulate: Color = Color(1.0, 1.0, 1.0, 0.55)
## Mindestgröße der Stufenpfeile und Modifikator-Schalter in Pixeln (für sicheres Klicken).
@export var tier_button_min_size_px: int = 48

@export_group("Kacheln und Detailfenster")
## Mindestbreite einer Dungeon-Kachel in Pixeln der Basisauflösung.
@export var tile_min_width_px: int = 300
## Höhe des Bildbereichs einer Kachel in Pixeln der Basisauflösung.
@export var tile_portrait_height_px: int = 200
## Deckkraft des Scheins in der Akzentfarbe hinter dem Bild (0 bis 1).
@export var tile_glow_alpha: float = 0.35
## Zeichen vor dem Grund auf der Kachel eines gesperrten Dungeons (PRD GUI-Untermenüs P14).
@export var tile_lock_symbol: String = "🔒"
## So viele Zeilen hält eine Kachel für Fortschritt oder Sperrgrund frei, damit alle Kacheln gleich
## hoch sind, egal wie lang der Text ist (PRD GUI-Untermenüs P14).
@export var tile_record_lines: int = 2
## Breite der linken Spalte des Detailfensters (Stufen, Stärke, Vorbereitung) in Pixeln.
@export var detail_left_width_px: int = 520
## In so vielen Spalten stehen die Abschnitte eines Reiters (1 bis 4).
@export var detail_info_columns: int = 2
## Knopf rechts unten im Detailfenster: alle Regeln des Dungeons als eigenes Fenster.
@export var rules_button: String = "Alle Regeln"
## Überschrift der Gruppe mit Stufenwahl, Modifikatoren und Stärke im Detailfenster.
@export var tier_group_heading: String = "Stufe"
## Seitenlänge des quadratischen Bilds im Kopf des Detailfensters in Pixeln der Basisauflösung;
## kleiner als auf der Kachel, damit "Dungeon betreten" auch bei 130 % UI-Größe Platz hat.
@export var detail_portrait_size_px: int = 112
## Vergrößerung des Bilds im Detailfenster relativ zu `portrait_scale` des Dungeons (Kachel = 1).
@export var detail_portrait_zoom: float = 0.75

@export_group("Stärke")
## Die Stärke des Charakters (PRD_Dungeon_Skalierung 14.2); Platzhalter `{power}`.
@export var power_player_format: String = "Deine Stärke: {power}"
## Die empfohlene Stärke der gewählten Stufe; Platzhalter `{power}`.
@export var power_recommended_format: String = "Empfohlen: {power}"
## Die Bewertung; Platzhalter `{rating}` (eines der vier Wörter unten). Die Farbe allein trägt die
## Bewertung nie, das Wort steht immer da.
@export var rating_format: String = "Bewertung: {rating}"
## Bewertung unter `very_hard_below`.
@export var rating_very_hard_text: String = "Sehr schwer"
## Bewertung unter `hard_below`.
@export var rating_hard_text: String = "Schwer"
## Bewertung unter `fair_below`.
@export var rating_fair_text: String = "Angemessen"
## Bewertung darüber.
@export var rating_easy_text: String = "Leicht"
## Farbe von "Sehr schwer" (Rot).
@export var rating_very_hard_color: Color = Color8(0xe8, 0x62, 0x62)
## Farbe von "Schwer" (Orange).
@export var rating_hard_color: Color = Color8(0xe8, 0xa2, 0x3a)
## Farbe von "Angemessen" (Grün).
@export var rating_fair_color: Color = Color8(0x5c, 0xc2, 0x6a)
## Farbe von "Leicht" (Grau).
@export var rating_easy_color: Color = Color8(0xa8, 0xac, 0xb6)
## Erklärung der Stärke als Tooltip; Platzhalter `{dps}` und `{ehp}`.
@export_multiline
var power_tooltip_format: String = "Schaden pro Sekunde: {dps}\nEffektive Lebenspunkte: {ehp}"

@export_group("Modifikatoren")
## Eine Zeile eines Modifikators; Platzhalter `{label}` und `{description}`.
@export var modifier_entry_format: String = "{label}: {description}"
## Die Modifikatoren auf der Karte eines Dungeons; Platzhalter `{labels}` (durch Komma getrennt).
@export var modifiers_card_format: String = "Modifikatoren: {labels}"
## Beschriftung vor den Schaltern, mit denen der Spieler den Lauf schwerer macht.
@export var modifier_choice_title: String = "Schwerer machen:"
## Tooltip eines Schalters; Platzhalter `{description}` und `{bonus}` (mehr Items je Drop in
## Prozent). Modifikatoren erhöhen die Menge, nicht die Drop-Chance.
@export_multiline var modifier_choice_tooltip_format: String = (
	"{description}\nMehr Items: +{bonus} % Menge je Drop" + " (die Drop-Chance bleibt gleich)"
)
## Anhang der Modifikator-Zeile, solange die Item-Menge durch Modifikatoren steigt; Platzhalter
## `{bonus}` (Summe in Prozent).
@export var modifiers_loot_format: String = " · Item-Menge +{bonus} %"

@export_group("HUD")
## Wie lange ein Hinweis (Welle, Druckphase) im HUD zu sehen ist, in Millisekunden (größer als 0).
## Beispiel: 2000.
@export var banner_duration_ms: float = 2000.0
## Dungeon und Stufe im HUD; Platzhalter `{dungeon}` und `{tier}`.
@export var tier_format: String = "{dungeon} · Stufe {tier}"
## Leben; Platzhalter `{hp}` (aufgerundet) und `{max_hp}` (gerundet). Referenz: "HP: 87 / 100".
@export var hp_format: String = "HP: {hp} / {max_hp}"
## Barriere über dem Leben (PRD Barriere 4.3); Platzhalter `{icon}` (Symbol des Charakterwerts),
## `{barrier}` (aufgerundet) und `{max_barrier}` (gerundet).
@export var barrier_format: String = "{icon} Barriere: {barrier} / {max_barrier}"
## EXP-Leiste; Platzhalter `{level}`, `{xp}` und `{threshold}`. Referenz: "Level 2 · 3 / 15 EXP".
@export var xp_format: String = "Level {level} · {xp} / {threshold} EXP"
## Laufzeit; Platzhalter `{time}` (m:ss). Referenz: "⏱ 1:05" (das Symbol fehlt der Schrift).
@export var time_format: String = "Zeit {time}"
## Kills; Platzhalter `{kills}`. Referenz: "☠ 12" (das Symbol fehlt der Schrift).
@export var kills_format: String = "Kills {kills}"
## Lebende Gegner (neu); Platzhalter `{enemies}`.
@export var enemies_format: String = "Gegner {enemies}"
## Eingesammelte Truhen (PRD_Beute_Fortschrittskette 8.1a); Platzhalter `{chests}`. Erst sichtbar,
## wenn eine eingesammelt ist.
@export var chests_format: String = "Truhen {chests}"

@export_group("Level-up")
## Überschrift des Overlays. Referenz: "Level Up!".
@export var level_up_title: String = "Level Up!"
## Zeile unter der Überschrift; Platzhalter `{level}` (das erreichte Level).
@export var level_up_prompt_format: String = "Level {level} erreicht. Wähle ein Upgrade:"
## Hinweis zur Bedienung; Platzhalter `{previous}`, `{next}` (Tasten zum Wechseln der Karte),
## `{accept}` (Taste zum Wählen) und `{numbers}` (Zifferntasten, z. B. "1-3").
@export var level_up_hint_format: String = (
	"{previous}/{next}: wechseln · {numbers}: direkt wählen" + " · {accept}: wählen · oder klicken"
)
## Knopf unter den Karten zum Neu-Würfeln; Platzhalter `{key}` (Taste), `{left}` (übrige Versuche)
## und `{total}` (Versuche im Lauf).
@export var level_up_reroll_format: String = "Neu würfeln [{key}] · noch {left} von {total}"
## Knopf oben rechts auf einer Karte (PRD_Verbrauchsgueter_Verbannen 5); verbannt sie für den Lauf.
@export var banish_button_text: String = "Verbannen"
## Tooltip dieses Knopfes; Platzhalter `{key}` (Taste, z. B. „Umschalt+1“).
@export var banish_tooltip_format: String = "Für den Rest des Laufs entfernen [{key}]"
## Zusatz im Tooltip, wenn die Karte Bestandteil einer Verschmelzung ist; Platzhalter `{fusions}`.
@export var banish_fusion_warning_format: String = "{fusions} ist danach nicht mehr möglich."
## Übrige Verbannungen neben dem Knopf zum Neu-Würfeln; Platzhalter `{left}`.
@export var banishes_format: String = "Verbannen: {left}"
## Die verbannten Karten dieses Laufs; Platzhalter `{names}`.
@export var banished_list_format: String = "Verbannt: {names}"
## Aufforderung im Wandlungs-Angebot; Platzhalter `{ability}` (PRD Fähigkeiten-Wandlung 7.1).
@export var transformation_prompt_format: String = "Wandlung: {ability}. Wähle eine oder lehne ab:"
## Aufforderung im Angebot der Entwicklungen (PRD Karten 9.3).
@export var evolution_prompt_text: String = "Dein Zauber entwickelt sich. Wähle eine oder lehne ab:"
## Aufforderung im Angebot der Vollendung; Platzhalter `{evolution}` (die gewählte Entwicklung).
@export var completion_prompt_format: String = "Vollendung von {evolution}. Nimm sie oder lehne ab:"
## Aufforderung, wenn neben der Vollendung eine Verschmelzung des Start-Zaubers bereit ist
## (entweder-oder).
@export var both_prompt_text: String = "Vollendung oder Verschmelzung? Wähle oder lehne ab:"
## Aufforderung, wenn nur die Verschmelzung des Start-Zaubers bereit ist (PRD Karten 9.3).
@export var spell_fusion_prompt_text: String = "Dein Zauber verschmilzt. Nimm sie oder lehne ab:"
## Knopf zum Ablehnen der Entwicklung oder Vollendung; Platzhalter `{key}`.
@export var decline_evolution_button_format: String = "Ablehnen [{key}]"
## Tooltip des Knopfs im Angebot der Entwicklungen.
@export var decline_evolution_tooltip: String = (
	"Das Angebot ist danach für diesen Lauf weg."
	+ " Du bekommst stattdessen ein normales Level-up."
)
## Knopf zum Ablehnen der Wandlung; Platzhalter `{key}`.
@export var decline_button_format: String = "Wandlung ablehnen [{key}]"
## Derselbe Knopf nach dem ersten Druck (Bestätigung); Platzhalter `{key}`.
@export var decline_confirm_format: String = "Wirklich ablehnen? Nochmal drücken [{key}]"
## Tooltip des Knopfs.
@export var decline_tooltip: String = (
	"Die Wandlung ist danach für diesen Lauf weg."
	+ " Du bekommst stattdessen ein normales Level-up."
)
## So lange wartet der Knopf nach dem ersten Druck auf die Bestätigung, in Millisekunden (größer
## als 0). Beispiel: 2500.
@export var decline_confirm_ms: float = 2500.0
## Mindestbreite einer Karte in Pixeln der Basisauflösung (1920 x 1080). Die drei Karten teilen
## sich die Breite, sie wachsen über dieses Maß hinaus.
@export var level_up_card_min_width_px: int = 380
## Bis zu so vielen Karten gilt die volle Mindestbreite; mehr Karten (Seherauge, PRD_Sockel_Praegen
## 4.3) teilen sich diese Breite, damit alle auf den Bildschirm passen.
@export var level_up_cards_at_full_width: int = 4
## Abstand zwischen den Karten in Pixeln der Basisauflösung.
@export var level_up_card_gap_px: int = 32
## Abstand der Karten zum Rand des Bildschirms in Pixeln der Basisauflösung.
@export var level_up_screen_margin_px: int = 48
## Liegt über dem Bild einer Karte (`AbilityUpgradeOption.card_background`), damit die Schrift
## lesbar bleibt: Farbe und Stärke (Deckkraft; 0 = Bild unverändert, 1 = Bild unsichtbar).
@export var card_background_dim_color: Color = Color(0.0, 0.0, 0.0, 0.55)
## Dunkler Umriss um die Schrift einer Karte mit Bild, in Pixeln (0 = keiner); hebt sie auch vor
## hellen Flammen ab.
@export var card_background_text_outline_px: int = 6
## Farbe dieses Umrisses.
@export var card_background_text_outline_color: Color = Color(0.0, 0.0, 0.0, 0.9)
## Kennzeichen einer Karte, die eine neue Fähigkeit freischaltet.
@export var upgrade_kind_new_ability_text: String = "NEUE FÄHIGKEIT"
## Kennzeichen einer Karte, die eine Fähigkeit verbessert (verändert, wie sie wirkt).
@export var upgrade_kind_improvement_text: String = "VERBESSERUNG"
## Kennzeichen einer Karte, die nur Werte erhöht.
@export var upgrade_kind_stat_boost_text: String = "WERTE"
## Wie oft die Option noch wählbar ist, wenn sie begrenzt ist; Platzhalter `{remaining}` (noch
## offen, mindestens 2) und `{max}` (Grenze je Lauf).
@export var picks_remaining_format: String = "Noch {remaining} von {max} Wahlen"
## Wie `picks_remaining_format`, wenn es die letzte Wahl ist.
@export var picks_last_text: String = "Letzte Wahl"
## Für Optionen ohne Grenze.
@export var picks_unlimited_text: String = "Beliebig oft wählbar"
## Schriftfarbe auf dem farbigen Kennzeichen (dunkel, damit sie auf allen Farben lesbar bleibt).
@export var upgrade_kind_badge_text_color: Color = Color8(0x10, 0x12, 0x18)
## Farbe des Kennzeichens, des Rahmens und der Stärke einer Karte "Neue Fähigkeit".
@export var upgrade_kind_new_ability_color: Color = Color8(0xe0, 0xa0, 0x30)
## Farbe des Kennzeichens und der Kopfzeile einer Karte "Verbesserung".
@export var upgrade_kind_improvement_color: Color = Color8(0x4c, 0x9a, 0xe6)
## Farbe des Kennzeichens und der Kopfzeile einer Karte "Werte".
@export var upgrade_kind_stat_boost_color: Color = Color8(0x4c, 0xaf, 0x50)
## Die Stärke jedes Upgrades ("+5 % Schaden"), aus dem Effekt der Option.
@export var strength_texts: UpgradeStrengthTexts

@export_group("Seltenheit")
## Beschriftung einer normalen Karte.
@export var rarity_common_text: String = "NORMAL"
## Beschriftung einer seltenen Karte.
@export var rarity_rare_text: String = "SELTEN"
## Beschriftung einer epischen Karte.
@export var rarity_epic_text: String = "EPISCH"
## Beschriftung einer legendären Karte.
@export var rarity_legendary_text: String = "LEGENDÄR"
## Beschriftung einer Verschmelzung.
@export var rarity_fusion_text: String = "VERSCHMELZUNG"
## Zusatz im Tooltip der Ewigen Glut, solange die Phönixasche auflädt; Platzhalter `{seconds}`.
@export var recharge_note_format: String = "Lädt auf: noch {seconds} s"
## Beschriftung der Seltenheit Wandlung.
@export var rarity_transformation_text: String = "WANDLUNG"
## Beschriftung einer Entwicklung des Start-Zaubers.
@export var rarity_evolution_text: String = "ENTWICKLUNG"
## Beschriftung einer Option einer Wegmarke.
@export var rarity_waypoint_text: String = "WEGMARKE"
## Beschriftung einer Vollendung (Seltenheit Entwicklung mit `completes_evolution_id`).
@export var rarity_completion_text: String = "VOLLENDUNG"
## Stufenanzeige, wenn das Upgrade neu ist.
@export var stage_new_text: String = "NEU"
## Stufenanzeige, wenn das Upgrade schon gewählt wurde; Platzhalter `{current}` (jetzige Stufe) und
## `{next}` (Stufe nach der Wahl).
@export var stage_format: String = "Stufe {current} → {next}"
## Nach dem Erscheinen der Karten reagieren sie so lange nicht auf Eingaben (gegen versehentliche
## Klicks), in Millisekunden. 0 = aus. Beispiel: 300.
@export var level_up_input_lock_ms: float = 300.0
## Dauer des Einfliegens einer legendären Karte oder Verschmelzung in Millisekunden. 0 = aus.
@export var card_entry_duration_ms: float = 250.0
## Größe, mit der eine solche Karte beginnt, im Verhältnis zur endgültigen (größer als 0, höchstens
## 1). Beispiel: 0,9.
@export_range(0.1, 1.0, 0.01) var card_entry_start_scale: float = 0.9
## Breite der Glanzlinie als Anteil der Kartenbreite (größer als 0, höchstens 1). Beispiel: 0,25.
@export_range(0.01, 1.0, 0.01) var shimmer_width: float = 0.25
## Dauer eines Durchlaufs der Glanzlinie in Millisekunden (größer als 0). Beispiel: 2200.
@export var shimmer_period_ms: float = 2200.0
## Deckkraft der Glanzlinie in der Mitte, von 0 bis 1. Beispiel: 0,35.
@export_range(0.0, 1.0, 0.01) var shimmer_strength: float = 0.35

@export_group("Upgrade-Leiste")
## Kantenlänge eines Eintrags der Leiste der gewählten Upgrades in Pixeln der Basisauflösung.
@export var upgrade_bar_icon_size_px: int = 40
## Abstand zwischen den Einträgen in Pixeln.
@export var upgrade_bar_gap_px: int = 6
## Abstand der Leiste zum linken und unteren Rand in Pixeln.
@export var upgrade_bar_margin_px: int = 8
## Breite des Rahmens in der Farbe der Seltenheit in Pixeln.
@export var upgrade_bar_border_px: int = 2
## Hintergrund eines Eintrags.
@export var upgrade_bar_background_color: Color = Color(0.07, 0.08, 0.11, 0.85)
## Deckkraft eines verbrauchten Upgrades (Phönixasche) von 0 bis 1. Beispiel: 0,4.
@export_range(0.0, 1.0, 0.05) var upgrade_bar_consumed_alpha: float = 0.4
## Tooltip eines Eintrags; Platzhalter `{name}`, `{stack}` (Stufe) und `{strength}` (Wirkung).
@export var upgrade_bar_tooltip_format: String = "{name} · Stufe {stack}\n{strength}"

@export_group("Heilungsreduktion")
## Anzeige der Stärke neben dem Zeichen; Platzhalter `{percent}`.
@export var debuff_reduction_format: String = "−{percent} %"
## Kantenlänge des Kreises neben dem Lebensbalken in Pixeln der Basisauflösung.
@export var debuff_indicator_size_px: int = 40
## Breite des ablaufenden Rings in Pixeln.
@export var debuff_ring_width_px: float = 4.0
## Breite des Rands um den Lebensbalken, solange es wirkt, in Pixeln (0 = kein Rand).
@export var debuff_hp_border_px: int = 2

@export_group("Endlos")
## Überschrift der Frage am Ende einer geschafften Stufe.
@export var endless_offer_title: String = "Geschafft!"
## Text der Frage.
@export_multiline var endless_offer_text: String = (
	"Du hast die Stufe geschafft. Spiele endlos weiter: Es wird mit jeder Minute schwieriger, bis du"
	+ " fällst. Die Stufe zählt als geschafft."
)
## Knopf: endlos weiterspielen.
@export var endless_continue_button: String = "Endlos weiterspielen"
## Knopf: den Lauf beenden.
@export var endless_finish_button: String = "Beenden"

@export_group("Ergebnis")
## Dungeon und Stufe im Ergebnis; Platzhalter `{dungeon}` und `{tier}`.
@export var result_tier_format: String = "{dungeon} · Stufe {tier}"
## Die Stufe war geschafft.
@export var tier_cleared_text: String = "Stufe geschafft"
## Die Stufe war nicht geschafft.
@export var tier_failed_text: String = "Stufe nicht geschafft"
## Eine neue Stufe ist frei; Platzhalter `{tier}`.
@export var tier_unlocked_result_format: String = "Stufe {tier} freigeschaltet!"
## Knopf: die nächste Stufe spielen.
@export var next_tier_button: String = "Nächste Stufe"
## Überschrift nach einem Sieg (alle Wellen besiegt). Referenz: "Geschafft!".
@export var victory_title: String = "Geschafft!"
## Überschrift nach dem Tod oder dem Aufgeben. Referenz: "Niederlage".
@export var defeat_title: String = "Niederlage"
## Dauer; Platzhalter `{time}` (m:ss). Referenz: "Dauer überlebt: 1:05".
@export var duration_format: String = "Dauer überlebt: {time}"
## Level; Platzhalter `{level}`. Referenz: "Erreichtes Level: 3".
@export var level_format: String = "Erreichtes Level: {level}"
## Kills; Platzhalter `{kills}`. Referenz: "Kills: 12".
@export var result_kills_format: String = "Kills: {kills}"
## Zeile, wenn in diesem Lauf ein Schatz-Goblin erlegt wurde (PRD_Beute_Fortschrittskette 9).
@export var result_goblin_killed_text: String = "Schatz-Goblin erlegt"
## Zeile, wenn er entkommen ist.
@export var result_goblin_escaped_text: String = "Schatz-Goblin entkommen"
## Zeile mit dem Gold der eingesammelten Gold-Kugeln (Zusatzbonus Goldader); Platzhalter `{gold}`.
@export var result_orb_gold_format: String = "Gold-Kugeln: +{gold} Gold"
## Schaden (neu); Platzhalter `{damage}` (ganze Zahl mit Tausenderpunkt).
@export var damage_format: String = "Schaden: {damage}"
## Überschrift über der Beute. Referenz: "Beute:".
@export var loot_heading: String = "Beute:"
## Eine Zeile der Beute; Platzhalter `{quantity}` und `{name}`. Referenz: "3× Kupfererz".
@export var loot_entry_format: String = "{quantity}× {name}"
## Eine Zeile je gefundenem Ausrüstungsteil (PRD Item-Affixe 7); Platzhalter `{name}` (mit
## Qualität), `{tiers}` und `{sockets}` (leer ohne Sockel). Beispiel: "Helm (Gut) · T6 / T5 / T4".
@export var result_gear_format: String = "{name} · {tiers}{sockets}"
## Ein Tier in dieser Zeile; Platzhalter `{tier}`.
@export var result_gear_tier_format: String = "T{tier}"
## Trenner zwischen Grundwert und Affixen in dieser Zeile.
@export var result_gear_tier_separator: String = " / "
## Die Sockel am Ende dieser Zeile; Platzhalter `{count}`.
@export var result_gear_socket_format: String = " · {count} Sockel"
## Text, wenn nichts eingesammelt wurde (neu; die Referenz lässt die Zeile weg).
@export var no_loot_text: String = "Keine Beute eingesammelt."
## Kantenlänge des Symbols eines Items der Beute in Pixeln der Basisauflösung.
@export var loot_icon_size_px: int = 48
## Knopf: ein neuer Lauf (neu; die Referenz hat nur "Zurück").
@export var retry_button: String = "Wiederholen"
## Knopf: zurück zur Hauptszene. Referenz: "Zurück".
@export var back_button: String = "Zurück"


## Das Wort der Bewertung ("Sehr schwer").
func get_rating_text(rating: RecommendedPower.Rating) -> String:
	match rating:
		RecommendedPower.Rating.VERY_HARD:
			return rating_very_hard_text
		RecommendedPower.Rating.HARD:
			return rating_hard_text
		RecommendedPower.Rating.FAIR:
			return rating_fair_text
	return rating_easy_text


## Die Farbe der Bewertung.
func get_rating_color(rating: RecommendedPower.Rating) -> Color:
	match rating:
		RecommendedPower.Rating.VERY_HARD:
			return rating_very_hard_color
		RecommendedPower.Rating.HARD:
			return rating_hard_color
		RecommendedPower.Rating.FAIR:
			return rating_fair_color
	return rating_easy_color


## Die Beschriftung einer Seltenheit ("SELTEN").
func get_rarity_text(rarity: UpgradeRarity.Rarity) -> String:
	var texts: Dictionary[UpgradeRarity.Rarity, String] = {
		UpgradeRarity.Rarity.RARE: rarity_rare_text,
		UpgradeRarity.Rarity.EPIC: rarity_epic_text,
		UpgradeRarity.Rarity.LEGENDARY: rarity_legendary_text,
		UpgradeRarity.Rarity.FUSION: rarity_fusion_text,
		UpgradeRarity.Rarity.TRANSFORMATION: rarity_transformation_text,
		UpgradeRarity.Rarity.EVOLUTION: rarity_evolution_text,
		UpgradeRarity.Rarity.WAYPOINT: rarity_waypoint_text,
	}
	return texts.get(rarity, rarity_common_text)


## Die Stufenanzeige einer Karte: "NEU" oder "Stufe 2 → 3". `picks_taken` ist, wie oft die Option
## in diesem Lauf schon gewählt wurde.
func get_stage_text(picks_taken: int) -> String:
	if picks_taken <= 0:
		return stage_new_text
	return stage_format.format({"current": str(picks_taken), "next": str(picks_taken + 1)})


## Das Kennzeichen einer Art ("NEUE FÄHIGKEIT").
func get_kind_text(kind: UpgradeKind.Kind) -> String:
	match kind:
		UpgradeKind.Kind.NEW_ABILITY:
			return upgrade_kind_new_ability_text
		UpgradeKind.Kind.IMPROVEMENT:
			return upgrade_kind_improvement_text
		_:
			return upgrade_kind_stat_boost_text


## Wie oft die Option noch gewählt werden kann, als Text für die Karte. `picks_taken` ist, wie oft
## sie in diesem Lauf schon gewählt wurde.
func get_picks_text(option: AbilityUpgradeOption, picks_taken: int) -> String:
	if not option.has_pick_limit():
		return picks_unlimited_text
	var remaining := maxi(option.max_picks_per_run - picks_taken, 0)
	if remaining <= 1:
		return picks_last_text
	return picks_remaining_format.format(
		{"remaining": str(remaining), "max": str(option.max_picks_per_run)}
	)


## Die Farbe einer Art.
func get_kind_color(kind: UpgradeKind.Kind) -> Color:
	match kind:
		UpgradeKind.Kind.NEW_ABILITY:
			return upgrade_kind_new_ability_color
		UpgradeKind.Kind.IMPROVEMENT:
			return upgrade_kind_improvement_color
		_:
			return upgrade_kind_stat_boost_color


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt, jede Vorlage hat ihre
## Platzhalter, die Maße sind positiv, die Texte der Stärke sind da und gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"enter_button": PackedStringArray(),
		"highest_tier_format": PackedStringArray(["tier"]),
		"no_progress_text": PackedStringArray(),
		"locked_format": PackedStringArray(["dungeon", "tier"]),
		"locked_boss_format": PackedStringArray(["boss"]),
		"panel_title": PackedStringArray(),
		"tile_lock_symbol": PackedStringArray(),
		"panel_intro": PackedStringArray(),
		"panel_not_loaded_text": PackedStringArray(),
		"tier_label_format": PackedStringArray(["tier"]),
		"tier_down_tooltip": PackedStringArray(),
		"tier_up_tooltip": PackedStringArray(),
		"tier_up_locked_tooltip_format": PackedStringArray(["tier", "next"]),
		"tier_max_tooltip_format": PackedStringArray(["tier"]),
		"rules_button": PackedStringArray(),
		"tier_group_heading": PackedStringArray(),
		"tier_selected_format": PackedStringArray(["tier"]),
		"tier_drop_bonus_text": PackedStringArray(),
		"power_player_format": PackedStringArray(["power"]),
		"power_recommended_format": PackedStringArray(["power"]),
		"rating_format": PackedStringArray(["rating"]),
		"rating_very_hard_text": PackedStringArray(),
		"rating_hard_text": PackedStringArray(),
		"rating_fair_text": PackedStringArray(),
		"rating_easy_text": PackedStringArray(),
		"power_tooltip_format": PackedStringArray(["dps", "ehp"]),
		"tier_format": PackedStringArray(["dungeon", "tier"]),
		"result_tier_format": PackedStringArray(["dungeon", "tier"]),
		"tier_cleared_text": PackedStringArray(),
		"tier_failed_text": PackedStringArray(),
		"tier_unlocked_result_format": PackedStringArray(["tier"]),
		"next_tier_button": PackedStringArray(),
		"endless_offer_title": PackedStringArray(),
		"endless_offer_text": PackedStringArray(),
		"endless_continue_button": PackedStringArray(),
		"endless_finish_button": PackedStringArray(),
		"modifier_entry_format": PackedStringArray(["label", "description"]),
		"modifiers_card_format": PackedStringArray(["labels"]),
		"modifier_choice_title": PackedStringArray(),
		"modifier_choice_tooltip_format": PackedStringArray(["description", "bonus"]),
		"modifiers_loot_format": PackedStringArray(["bonus"]),
		"hp_format": PackedStringArray(["hp", "max_hp"]),
		"barrier_format": PackedStringArray(["icon", "barrier", "max_barrier"]),
		"xp_format": PackedStringArray(["level", "xp", "threshold"]),
		"time_format": PackedStringArray(["time"]),
		"kills_format": PackedStringArray(["kills"]),
		"enemies_format": PackedStringArray(["enemies"]),
		"chests_format": PackedStringArray(["chests"]),
		"level_up_title": PackedStringArray(),
		"level_up_prompt_format": PackedStringArray(["level"]),
		"level_up_hint_format": PackedStringArray(["previous", "next", "accept", "numbers"]),
		"level_up_reroll_format": PackedStringArray(["key", "left", "total"]),
		"banish_tooltip_format": PackedStringArray(["key"]),
		"banish_fusion_warning_format": PackedStringArray(["fusions"]),
		"banishes_format": PackedStringArray(["left"]),
		"banished_list_format": PackedStringArray(["names"]),
		"transformation_prompt_format": PackedStringArray(["ability"]),
		"evolution_prompt_text": PackedStringArray(),
		"completion_prompt_format": PackedStringArray(["evolution"]),
		"both_prompt_text": PackedStringArray(),
		"spell_fusion_prompt_text": PackedStringArray(),
		"decline_evolution_button_format": PackedStringArray(["key"]),
		"decline_evolution_tooltip": PackedStringArray(),
		"decline_button_format": PackedStringArray(["key"]),
		"decline_confirm_format": PackedStringArray(["key"]),
		"decline_tooltip": PackedStringArray(),
		"rarity_common_text": PackedStringArray(),
		"rarity_rare_text": PackedStringArray(),
		"rarity_epic_text": PackedStringArray(),
		"rarity_legendary_text": PackedStringArray(),
		"rarity_fusion_text": PackedStringArray(),
		"rarity_transformation_text": PackedStringArray(),
		"rarity_evolution_text": PackedStringArray(),
		"rarity_waypoint_text": PackedStringArray(),
		"rarity_completion_text": PackedStringArray(),
		"recharge_note_format": PackedStringArray(["seconds"]),
		"stage_new_text": PackedStringArray(),
		"stage_format": PackedStringArray(["current", "next"]),
		"upgrade_bar_tooltip_format": PackedStringArray(["name", "stack", "strength"]),
		"debuff_reduction_format": PackedStringArray(["percent"]),
		"picks_remaining_format": PackedStringArray(["remaining", "max"]),
		"picks_last_text": PackedStringArray(),
		"picks_unlimited_text": PackedStringArray(),
		"upgrade_kind_new_ability_text": PackedStringArray(),
		"upgrade_kind_improvement_text": PackedStringArray(),
		"upgrade_kind_stat_boost_text": PackedStringArray(),
		"victory_title": PackedStringArray(),
		"defeat_title": PackedStringArray(),
		"duration_format": PackedStringArray(["time"]),
		"level_format": PackedStringArray(["level"]),
		"result_kills_format": PackedStringArray(["kills"]),
		"result_goblin_killed_text": PackedStringArray(),
		"result_goblin_escaped_text": PackedStringArray(),
		"result_orb_gold_format": PackedStringArray(["gold"]),
		"result_gear_format": PackedStringArray(["name", "tiers", "sockets"]),
		"result_gear_tier_format": PackedStringArray(["tier"]),
		"result_gear_socket_format": PackedStringArray(["count"]),
		"damage_format": PackedStringArray(["damage"]),
		"loot_heading": PackedStringArray(),
		"loot_entry_format": PackedStringArray(["quantity", "name"]),
		"no_loot_text": PackedStringArray(),
		"retry_button": PackedStringArray(),
		"back_button": PackedStringArray(),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), templates[property_name]
			)
		)
	problems.append_array(
		ConfigChecks.find_positive_problems("decline_confirm_ms", decline_confirm_ms)
	)
	if level_up_cards_at_full_width <= 0:
		problems.append(
			(
				"level_up_cards_at_full_width muss größer als 0 sein (ist %d)."
				% level_up_cards_at_full_width
			)
		)
	if level_up_card_min_width_px <= 0:
		problems.append(
			(
				"level_up_card_min_width_px muss größer als 0 sein (ist %d)."
				% level_up_card_min_width_px
			)
		)
	problems.append_array(
		ConfigChecks.find_non_negative_problems(
			"card_background_text_outline_px", card_background_text_outline_px
		)
	)
	for gap_name: String in ["level_up_card_gap_px", "level_up_screen_margin_px"]:
		if int(get(gap_name)) < 0:
			problems.append("%s darf nicht negativ sein (ist %d)." % [gap_name, int(get(gap_name))])
	problems.append_array(
		ConfigChecks.find_positive_problems("banner_duration_ms", banner_duration_ms)
	)
	for count_name: String in [
		"tier_button_min_size_px",
		"tile_min_width_px",
		"tile_portrait_height_px",
		"tile_record_lines",
		"detail_left_width_px",
		"detail_portrait_size_px"
	]:
		if int(get(count_name)) <= 0:
			problems.append(
				"%s muss größer als 0 sein (ist %d)." % [count_name, int(get(count_name))]
			)
	problems.append_array(
		ConfigChecks.find_range_problems("detail_info_columns", detail_info_columns, 1.0, 4.0)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("tile_glow_alpha", tile_glow_alpha, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("detail_portrait_zoom", detail_portrait_zoom)
	)
	for time_name: String in ["level_up_input_lock_ms", "card_entry_duration_ms"]:
		problems.append_array(ConfigChecks.find_non_negative_problems(time_name, get(time_name)))
	problems.append_array(
		ConfigChecks.find_positive_problems("shimmer_period_ms", shimmer_period_ms)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("debuff_ring_width_px", debuff_ring_width_px)
	)
	for size_name: String in [
		"upgrade_bar_icon_size_px", "upgrade_bar_border_px", "debuff_indicator_size_px"
	]:
		if int(get(size_name)) <= 0:
			problems.append(
				"%s muss größer als 0 sein (ist %d)." % [size_name, int(get(size_name))]
			)
	if loot_icon_size_px <= 0:
		problems.append("loot_icon_size_px muss größer als 0 sein (ist %d)." % loot_icon_size_px)
	if strength_texts == null:
		problems.append("strength_texts fehlt.")
	else:
		for strength_problem in strength_texts.validate():
			problems.append("strength_texts: %s" % strength_problem)
	return problems
