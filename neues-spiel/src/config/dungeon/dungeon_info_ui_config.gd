class_name DungeonInfoUiConfig
extends Resource
## Die Texte, Maße und Farben der Dungeon-Info-Box (PRD Fähigkeiten-Upgrades 11): Überschriften,
## Satzvorlagen und die Beschriftung der Bedienung. Der Inhalt selbst entsteht aus den Inhalten des
## Spiels (`DungeonInfoBuilder`), hier steht nie ein Wert eines Gegners, Affixes oder Items. Die
## Vorlagen haben benannte Platzhalter in geschweiften Klammern; `validate()` prüft, dass jeder da
## ist.

@export_group("Überschriften")
## Titel der Box; Platzhalter `{dungeon}` und `{tier}`.
@export var title_format: String = "{dungeon} · Stufe {tier}"
## Überschrift der Regeln.
@export var rules_heading: String = "Regeln"
## Überschrift der Werte im Dungeon.
@export var stats_heading: String = "Deine Werte im Dungeon"
## Überschrift der Heilungsregeln.
@export var healing_heading: String = "Heilung"
## Überschrift der Begriffe (AOE-Radius, Schaden, ...).
@export var terms_heading: String = "Begriffe"
## Überschrift der Gegner.
@export var enemies_heading: String = "Gegner"
## Überschrift der Elites.
@export var elites_heading: String = "Elite-Gegner"
## Überschrift der Affixe.
@export var affixes_heading: String = "Affixe"
## Überschrift der Beute.
@export var drops_heading: String = "Beute"
## Zeile über der Beute, wenn die Stufe die Drop-Chancen erhöht; Platzhalter `{tier}` (auf dieser
## Stufe ist die Grenze erreicht) und `{max}` (die Grenze in Prozent).
@export var tier_drop_bonus_format: String = (
	"Diese Stufe: höhere Drop-Chancen" + " (sie steigen bis Stufe {tier} auf {max} %)"
)
## Beschriftung der Seiten in der linken Leiste des Regeln-Fensters, in der Reihenfolge von
## `InfoSection.Category`.
@export var category_labels: Array[String] = [
	"Überblick",
	"Fähigkeiten",
	"Upgrades",
	"Begriffe",
	"Gegner",
	"Elite-Gegner",
	"Affixe",
	"Beute",
	"Kunstwerk-Effekte",
	"Angriffe",
	"Phasen und Wut",
	"Adds und Ziele",
	"Phasen",
	"Ausrüstung",
	"Talente",
	"Stärke und Stufen",
	"Passivbaum",
	"Beute",
	"Relikte",
	"Wandlungen",
	"Einschmelzen",
	"Essenzen",
	"Rahmen",
	"Gold und Shop",
	"Bedingungen",
	"Erste Schritte",
	"Charakterwerte",
	"Schmelzofen",
	"Schmiede",
	"Juwelier",
	"Qualität",
	"Verbessern",
	"Inventar",
	"Passivbaum-Knoten",
	"Stäbe und Runen",
	"Elemente und Zustände",
	"Schwarzglut und Verderben",
	"Berufungen",
	"Zweitzauber und Auslöser",
	"Runenwörter",
	"Schadensstatistik",
	"Ausrüstung und Affixe",
	"Unikate",
	"Zauber und Karten",
	"Wegmarken",
]

@export_group("Fähigkeiten und Begriffe")
## Zeile über den Verbesserungen einer Fähigkeit.
@export var ability_hint_heading: String = "Verbessern mit:"
## Eine Verbesserung einer Fähigkeit; Platzhalter `{item}`.
@export var ability_hint_item_format: String = "• {item}"
## Überschrift der Karte zu Blink (Wunsch von Daniel vom 15.11.2026: Blink auch im Dungeon).
@export var blink_heading: String = "Blink (Leertaste)"
## Erklärung von Blink mit den Zahlen der `BlinkConfig`; Platzhalter `{distance}`, `{cooldown_s}`,
## `{invulnerable_s}`.
@export_multiline var blink_description_format: String = (
	"Springt sofort {distance} weit in die Richtung, in die du gerade läufst, auch über Gegner"
	+ " hinweg. Danach bist du {invulnerable_s} s unverwundbar. Abklingzeit {cooldown_s} s, kürzer"
	+ " durch Abklingzeit-Verringerung. Ohne gedrückte Richtung geschieht nichts."
)
## Ein Begriff in der Liste; Platzhalter `{term}` und `{explanation}`.
@export var term_line_format: String = "{term}: {explanation}"
## Tooltip am "i" eines Begriffs; Platzhalter `{explanation}`, `{affected}`, `{boosted_by}`.
@export_multiline var term_tooltip_format: String = (
	"{explanation}\n\nBetrifft: {affected}" + "\nErhöht durch: {boosted_by}"
)
## Beschriftung des Hinweises am "i" (die Schrift hat keine Symbole).
@export var term_marker_text: String = "i"
## Die Texte der Seite „Schadensstatistik“ (PRD Damage-Meter A9); null = Seite ohne Abschnitte.
@export var damage_meter_info: DamageMeterInfoConfig
## Die Texte der Seite „Ausrüstung und Affixe“ (PRD Item-Affixe 8); null = Seite ohne Abschnitte.
@export var gear_info: GearInfoConfig
## Die Texte der Seite „Schmiede“ (PRD Item-Umschmieden 8); null = Seite ohne Abschnitte.
@export var reforge_info: ReforgeInfoConfig
## Die Texte der Seite „Unikate“ (PRD Boss-Ressourcen und Unikate 7); null = Seite ohne Abschnitte.
@export var unique_info: UniqueInfoConfig
## Der Wortlaut für die Zahl der Bedingungen eines Boss-Kampfs (PRD Boss-Bedingungen, Etappe 3).
@export var boss_conditions: BossConditionTextConfig = BossConditionTextConfig.new()
## Die Texte der Seiten „Zauber und Karten“ und „Wegmarken“ (PRD Karten, Builds und Entwicklungen,
## Etappe A8); null = Seiten ohne Abschnitte.
@export var build_info: BuildInfoConfig

@export_group("Elites")
## Was einen Elite ausmacht.
@export
var elite_description_text: String = "Elites sind größer, haben einen farbigen Ring und Affixe."
## Stärke eines Elites gegenüber einem normalen Gegner; Platzhalter `{hp}`, `{damage}`, `{xp}`.
@export var elite_strength_format: String = (
	"Stärke: {hp}-faches Leben, " + "{damage}-facher Schaden, {xp}-fache EXP"
)

@export_group("Endbedingung")
## Überleben; Platzhalter `{time}` (m:ss).
@export var end_survival_format: String = "Überlebe {time} Minuten"
## Alle Gegner besiegen.
@export var end_defeat_all_text: String = "Besiege alle Gegner"
## Nur der Tod beendet den Lauf.
@export var end_endless_text: String = "Endlos: Nur dein Tod beendet den Lauf"
## Den Boss besiegen.
@export var end_boss_text: String = "Besiege den Boss"
## Eine Zeile je Modifikator; Platzhalter `{label}` und `{description}`.
@export var modifier_line_format: String = "{label}: {description}"
## Eine Zeile je Modifikator, den der Spieler vor dem Lauf zuschalten kann; Platzhalter `{label}`,
## `{description}` und `{bonus}` (mehr Items je Drop in Prozent, die Drop-Chance bleibt gleich).
@export var selectable_modifier_line_format: String = (
	"Wählbar: {label}: {description}" + " (Item-Menge +{bonus} %, Drop-Chance gleich)"
)

@export_group("Werte")
## Eine Zeile je geänderten Wert; Platzhalter `{stat}`, `{full}` (mit Ausrüstung) und `{dungeon}`.
@export var stat_line_format: String = "{stat}: {full} → {dungeon} im Dungeon"

@export_group("Heilung")
## Obergrenze des Lebensraubs; Platzhalter `{percent}`.
@export var lifesteal_cap_format: String = (
	"Lebensraub heilt höchstens {percent} % deines" + " Lebens pro Sekunde."
)
## Lebensraub ist aus.
@export var lifesteal_off_text: String = "In diesem Dungeon wirkt kein Lebensraub."
## Fähigkeiten, die nur teilweise heilen; Platzhalter `{abilities}` (Namen, mit Komma).
@export var partial_lifesteal_format: String = "{abilities} heilen mit Lebensraub nur teilweise."
## Eine Zeile je Heilungsreduktion der Gegner; Platzhalter `{name}` und `{description}`.
@export var debuff_line_format: String = "{name}: {description}"

@export_group("Was die Stufe erhöht")
## Überschrift des Blocks im Überblick ab Stufe 2 (Wunsch von Daniel vom 21.11.2026); Platzhalter
## `{tier}`.
@export var tier_growth_heading_format: String = "Was Stufe {tier} schwerer macht"
## Leben der Gegner gegenüber Stufe 1; Platzhalter `{factor}`.
@export var tier_growth_hp_format: String = "Leben der Gegner ×{factor}"
## Wachstum des Lebens im Lauf; Platzhalter `{percent}`.
@export var tier_growth_hp_minute_format: String = "Leben der Gegner: +{percent} % je Minute"
## Schaden der Gegner gegenüber Stufe 1; Platzhalter `{factor}`.
@export var tier_growth_damage_format: String = "Schaden der Gegner ×{factor}"
## Tempo der Gegner gegenüber Stufe 1; Platzhalter `{move}`, `{attack}` und `{projectile}`.
@export var tier_growth_speed_format: String = (
	"Tempo der Gegner: Laufen ×{move}," + " Angriffe ×{attack}, Geschosse ×{projectile}"
)
## Credits des Spielleiters (mehr Gegner) gegenüber Stufe 1; Platzhalter `{factor}`.
@export var tier_growth_credits_format: String = "Mehr Gegner: Credits des Spielleiters ×{factor}"
## Elite-Chance zu Beginn eines Laufs; Platzhalter `{percent}` (diese Stufe) und `{base}` (Stufe 1).
@export
var tier_growth_elite_format: String = "Elite-Chance zu Beginn: {percent} % (Stufe 1: {base} %)"
## Die Drop-Chancen; Platzhalter `{tier}` und `{max}` wie bei `tier_drop_bonus_format`.
@export var tier_growth_drops_format: String = "Drop-Chancen steigen bis Stufe {tier} auf {max} %"

@export_group("Gegner")
## Wann ein Gegner kommt, wenn nicht von Anfang an; Platzhalter `{minute}`.
@export var enemy_timing_format: String = "Kommt ab Minute {minute}"
## Wann ein Gegner kommt, wenn von Anfang an.
@export var enemy_from_start_text: String = "Kommt von Anfang an"
## Das Leben eines Gegners; Platzhalter `{value}`.
@export var enemy_hp_format: String = "Leben: {value}"
## Das Lauftempo eines Gegners; Platzhalter `{value}`.
@export var enemy_speed_format: String = "Lauftempo: {value}"
## Die EXP für den Kill; Platzhalter `{value}`.
@export var enemy_xp_format: String = "EXP: {value}"
## Schaden eines Nahkämpfers; Platzhalter `{damage}` und `{seconds}` (Pause zwischen Treffern).
@export var enemy_contact_damage_format: String = "Schaden: {damage} pro Treffer, alle {seconds} s"
## Schaden eines Schützen; Platzhalter `{damage}` und `{seconds}` (Pause zwischen Schüssen).
@export var enemy_arrow_damage_format: String = "Schaden: {damage} pro Pfeil, alle {seconds} s"
## Schaden eines Magiers; Platzhalter `{damage}` und `{seconds}` (Pause zwischen Strahlen).
@export
var enemy_laser_damage_format: String = "Schaden: {damage} pro Treffer, Strahl alle {seconds} s"
## Schaden eines Spuckers (Seuchen-Ghul); Platzhalter `{damage}` (Volltreffer) und `{seconds}`.
@export
var enemy_spit_damage_format: String = "Schaden: {damage} pro Schleimklumpen, alle {seconds} s"
## Die Giftpfütze eines Spuckers als besonderer Effekt; Platzhalter `{radius}`, `{seconds}`
## (Dauer) und `{damage}` (pro Sekunde).
@export var enemy_puddle_effect_format: String = (
	"Hinterlässt eine Giftpfütze (Radius {radius}) für {seconds} s: {damage} Schaden pro Sekunde,"
	+ " überlappende Pfützen addieren sich"
)
## Der besondere Effekt eines Gegners; Platzhalter `{effect}`.
@export var enemy_effect_format: String = "Wirkung: {effect}"
## Ein Wert eines Gegners auf einer höheren Stufe mit dem Faktor gegenüber Stufe 1 (Wunsch von
## Daniel vom 21.11.2026); Platzhalter `{value}` und `{factor}`.
@export var enemy_tier_factor_format: String = "{value} (×{factor})"
## Chance auf einen Elite; Platzhalter `{percent}`.
@export var elite_chance_format: String = "Elite-Chance: ca. {percent} %, steigt mit der Zeit"
## Anzahl der Affixe, wenn sie schwankt; Platzhalter `{min}` und `{max}`.
@export var elite_affix_range_format: String = "Affixe pro Elite: {min} bis {max}"
## Anzahl der Affixe, wenn sie feststeht; Platzhalter `{count}`.
@export var elite_affix_fixed_format: String = "Affixe pro Elite: {count}"
## Ein Affix; Platzhalter `{name}` und `{description}`.
@export var affix_line_format: String = "{name}: {description}"

@export_group("Beute")
## Ein Drop; Platzhalter `{item}`, `{frequency}` (Wort), `{percent}` (leer oder Prozentzahl),
## `{quantity}` und `{source}`.
@export var drop_line_format: String = "{item} – {frequency}{percent}, {quantity} – {source}"
## "häufig".
@export var frequency_common_text: String = "häufig"
## "gelegentlich".
@export var frequency_uncommon_text: String = "gelegentlich"
## "selten".
@export var frequency_rare_text: String = "selten"
## Zusatz mit der Prozentzahl; Platzhalter `{percent}`.
@export var drop_percent_format: String = " (ca. {percent} %)"
## Genau ein Stück; Platzhalter `{count}`.
@export var quantity_single_format: String = "{count} Stück"
## Von bis; Platzhalter `{min}` und `{max}`.
@export var quantity_range_format: String = "{min}–{max} Stück"
## Alle Gegner des Pools droppen es.
@export var source_all_text: String = "alle Gegner"
## Nur einige Gegner; Platzhalter `{enemies}` (Namen, mit Komma).
@export var source_some_format: String = "nur {enemies}"
## Die EXP-Orbs, die jeder Gegner fallen lässt.
@export var exp_orbs_text: String = "EXP-Orbs (jeder Gegner)"
## Der Magnet (PRD_Magnet_Pickup); Platzhalter `{interval}` (Sekunden zwischen zwei Magneten).
## Steht nur da, wenn der Magnet an ist.
@export var magnet_format := "Magnet – erscheint alle {interval} s, zieht alle EXP und Beute zu dir"
## Der Elite-Bonus (PRD_Beute_Fortschrittskette 6, Eisen-Teaser): je Eintrag eine Zeile, auch auf
## Stufen, auf denen er noch nicht gilt (der Spieler soll wissen, worauf er hinspielt). Platzhalter
## `{item}`, `{percent}` (Chance ohne Stufen-Zuschlag), `{quantity}`, `{tier}` (leer oder
## `elite_bonus_tier_format`) und `{pity}` (leer oder `elite_bonus_pity_format`).
@export var elite_bonus_format: String = (
	"{item} – Elite-Bonus: {percent} % je Elite{tier}," + " {quantity}{pity}"
)
## Ab welcher Stufe der Bonus gilt; Platzhalter `{tier}`.
@export var elite_bonus_tier_format: String = " ab Stufe {tier}"
## Statt `elite_bonus_tier_format`, wenn der Eintrag nur bis zu einer Stufe gilt; Platzhalter
## `{min}` und `{max}` (z. B. die Essenzen der Truhen).
@export var loot_tier_band_format: String = " auf Stufe {min}–{max}"
## Der Pech-Ausgleich; Platzhalter `{count}` (so viele Elites ohne Treffer, dann sicher).
@export var elite_bonus_pity_format: String = ", sicher nach {count} Elites ohne Fund"
## Derselbe Pech-Ausgleich nach genau einem Elite; Platzhalter `{count}`.
@export var elite_bonus_pity_one_format: String = ", sicher nach {count} Elite ohne Fund"
## Die Auswahl des Elite-Bonus (z. B. eine Essenz, PRD Item-Umschmieden 4.4), darunter je Eintrag
## eine Zeile wie in den Truhen; Platzhalter `{percent}` (`weighted_chance_percent`) und `{count}`
## (so viele werden gezogen).
@export var elite_bonus_pick_format: String = "Elite-Bonus: mit {percent} % je Elite {count} aus:"

@export_group("Schatz-Goblin")
## Überschrift des Abschnitts auf der Seite „Beute“ (`TreasureGoblinInfoBuilder`).
@export var goblin_heading: String = "Schatz-Goblin"
## Wie oft er kommt; Platzhalter `{percent}` (Chance je Lauf), `{tier}` (leer oder
## `goblin_tier_format`) und `{pity}` (so viele Läufe ohne ihn, dann sicher).
@export var goblin_chance_format: String = (
	"Selten: in etwa {percent} % der Läufe{tier}, nach {pity} Läufen ohne ihn" + " sicher"
)
## Ab welcher Stufe er kommt; Platzhalter `{tier}`.
@export var goblin_tier_format: String = " ab Stufe {tier}"
## Was er tut; Platzhalter `{seconds}` (bis er entkommt).
@export var goblin_behavior_format: String = (
	"Er greift nicht an, flieht vor dir und entkommt" + " nach {seconds} s"
)
## Die Spritzer; Platzhalter `{percent}` (je so viel verlorenes Leben).
@export var goblin_spill_format: String = "Je {percent} % verlorenes Leben lässt er Beute fallen"
## Zeile vor dem Jackpot.
@export var goblin_jackpot_text: String = "Erlegt bringt er:"
## Seine Truhe (nur in einem Dungeon mit Truhen); Platzhalter `{percent}` (Chance auf Gold).
@export var goblin_chest_format: String = "Dazu immer eine Truhe: Silber, mit {percent} % Gold"

@export_group("Verbrauchsgüter")
## Überschrift des Abschnitts auf der Seite „Upgrades“ (`ConsumableInfoBuilder`).
@export var consumables_heading: String = "Verbrauchsgüter"
## Woher sie kommen und wo man sie einsetzt.
@export var consumables_intro_text: String = (
	"Aus Truhen. Vor dem Lauf in der Dungeon-Auswahl unter „Vorbereitung“ einsetzen; verbraucht"
	+ " wird beim Betreten"
)
## Je Verbrauchsgut; Platzhalter `{name}`, `{effect}` (Beschreibung) und `{max}` (Grenze je Lauf).
@export var consumable_line_format: String = "{name}: {effect} Höchstens {max} je Lauf."
## Die Regel des Verbannens.
@export var banish_rule_text: String = (
	"Verbannen: Die Karte verschwindet für den Rest des Laufs, nur sie wird ersetzt."
	+ " Verschmelzungen und Ersatzkarten lassen sich nicht verbannen"
)

@export_group("Freischaltung")
## Im Ergebnisfenster des Kampfes, der einen Dungeon freischaltet (PRD_Beute_Fortschrittskette 13);
## Platzhalter `{dungeon}`.
@export var dungeon_unlocked_hint_format: String = "Neuer Dungeon freigeschaltet: {dungeon}"

@export_group("Seltene Beute")
## Überschrift des Abschnitts (`RareLootInfoBuilder`).
@export var rare_loot_heading: String = "Seltene Beute"
## Was als selten gilt; Platzhalter `{percent}` (die Schwelle).
@export var rare_loot_rule_format: String = (
	"Beute mit weniger als {percent} % Chance oder mit Pech-Ausgleich ist selten" + " (Eisenerz)"
)
## Wie sich seltene Beute zeigt.
@export var rare_loot_feedback_text: String = (
	"Sie blitzt beim Fallen und beim Öffnen einer Truhe mit Klang auf und steht im Ergebnis oben"
	+ " in eigener Farbe"
)

@export_group("Truhen")
## Überschrift des Abschnitts mit den Regeln (`ChestInfoBuilder`).
@export var chest_heading: String = "Truhen"
## Wie oft Elites Truhen hinterlassen; Platzhalter `{percent}` und `{max}` (Grenze je Lauf).
@export var chest_drop_format: String = (
	"Elites hinterlassen mit {percent} % eine Truhe," + " höchstens {max} je Lauf"
)
## Dass man hinlaufen muss und Liegengebliebenes verloren ist.
@export var chest_collect_text: String = (
	"Truhen kommen nicht zu dir: Lauf hin, um sie einzusammeln. Was am Ende noch liegt, ist"
	+ " verloren"
)
## Die Chancen der Stufen auf dieser Dungeon-Stufe; Platzhalter `{tier}`, `{bronze}`, `{silver}`
## und `{gold}` (Prozent).
@export var chest_tiers_format: String = (
	"Auf Stufe {tier}: Bronze {bronze} %," + " Silber {silver} %, Gold {gold} %"
)
## Der Pech-Ausgleich für Gold; Platzhalter `{count}`.
@export var chest_gold_pity_format: String = "Gold sicher nach {count} Truhen ohne Gold"
## Derselbe Pech-Ausgleich nach genau einer Truhe; Platzhalter `{count}`.
@export var chest_gold_pity_one_format: String = "Gold sicher nach {count} Truhe ohne Gold"
## Überschriften der Abschnitte mit dem Inhalt je Stufe.
@export var chest_bronze_heading: String = "Bronze-Truhe"
@export var chest_silver_heading: String = "Silber-Truhe"
@export var chest_gold_heading: String = "Gold-Truhe"
## Zeile vor einer Auswahl; Platzhalter `{count}` (so viele werden gezogen).
@export var chest_pick_format: String = "Dazu {count} aus:"
## Statt `chest_pick_format`, wenn die Auswahl nur mit einer Chance zieht (unter 100 %); Platzhalter
## `{percent}` und `{count}`.
@export var loot_pick_chance_format: String = "Mit {percent} % dazu {count} aus:"
## Ein Eintrag der Auswahl; Platzhalter `{item}`, `{quantity}` und `{tier}` (leer,
## `elite_bonus_tier_format` oder `loot_tier_band_format`).
@export var chest_choice_format: String = "{item} – {quantity}{tier}"
## Ein Eintrag mit Chance; Platzhalter `{item}`, `{quantity}`, `{percent}` und `{tier}` (leer oder
## `elite_bonus_tier_format`).
@export var chest_chance_format: String = "{item} – {quantity}, mit {percent} % Chance{tier}"

@export_group("Boss-Beute")
## Überschrift der Item-Auswahl auf der Beute-Seite im „i“ der Boss-Auswahl (`BossLootInfoBuilder`);
## darunter je Teil ein Abschnitt mit seinen Werten.
@export var boss_loot_heading: String = "Beute-Auswahl"
## Wie viele Teile nach dem Sieg zur Wahl stehen; Platzhalter `{count}` (mit den Bedingungen).
@export var boss_loot_offer_format: String = "Nach dem Sieg wählst du eins von {count} Teilen aus:"
## Die Mindest-Qualität der Teile (nur, wenn besser als normal); Platzhalter `{quality}`.
@export var boss_loot_quality_format: String = "Mindestens in der Qualität „{quality}“."
## Mit welchen Tiers die Teile auf einer Dungeon-Stufe würfeln (PRD Item-Affixe 4.5; bei Bossen
## `BossConditionTextConfig.loot_tiers_format`); Platzhalter `{count}`
## (Affixe je Teil) und `{chances}` (Chance je Tier, `gear_drop_window_tier_chance_format`).
@export var boss_loot_tiers_format: String = (
	"Jedes Teil würfelt einen Grundwert und {count} Affixe, jeden Wert mit eigenem Tier; auf dieser"
	+ " Stufe {chances} (Tier 1 ist der beste)."
)
## Dieselbe Zeile, wenn auf dieser Stufe nur ein Tier fällt; Platzhalter `{count}` und `{tier}`.
@export var boss_loot_single_tier_format: String = (
	"Jedes Teil würfelt einen Grundwert und {count} Affixe, auf dieser Stufe in Tier {tier}"
	+ " (Tier 1 ist der beste)."
)
## Zeile je Teil: die möglichen Grundwerte seiner Item-Art; Platzhalter `{names}`.
@export var boss_loot_base_values_format: String = "Grundwert: {names}"
## Zeile je Teil: die möglichen Affixe seiner Item-Art; Platzhalter `{count}` und `{names}`.
@export var boss_loot_affixes_format: String = "{count} Affixe aus: {names}"
## Trennt die Namen in den beiden Zeilen.
@export var boss_loot_name_separator: String = ", "

@export_group("Ausrüstung im Dungeon")
## Überschrift der Ausrüstung eines Dungeons auf der Seite „Beute“ (PRD Item-Affixe 7).
@export var gear_drop_heading: String = "Ausrüstung"
## Fundchancen je Gegner; Platzhalter `{normal}` und `{elite}` (Prozent).
@export var gear_drop_chances_format: String = (
	"Fundchancen: {normal} % je normalem Gegner," + " {elite} % je Elite-Gegner."
)
## Stücke aus Truhen und vom Schatz-Goblin; Platzhalter `{bronze}` (Prozent), `{bronze_count}`,
## `{silver}`, `{gold}` und `{goblin}` (Stückzahlen; „Stück“ ist Einzahl und Mehrzahl).
@export var gear_drop_chests_format: String = (
	"Truhen: Bronze zu {bronze} % mit {bronze_count} Stück, Silber mit {silver} Stück, Gold mit"
	+ " {gold} Stück; der Schatz-Goblin gibt {goblin} Stück."
)
## Die Teile, die hier fallen; Platzhalter `{names}`.
@export var gear_drop_pieces_format: String = "Teile: {names}"
## Ein Stab, der auf dieser Stufe fallen kann; Platzhalter `{percent}` (Anteil an den Funden) und
## `{names}`.
@export var gear_drop_one_staff_format: String = "Stab ({percent} % der Funde): {names}"
## Mehrere Stäbe; Platzhalter wie `gear_drop_one_staff_format`.
@export var gear_drop_staffs_format: String = "Stäbe ({percent} % der Funde): {names}"
## Die Stückzahl-Affixe, die auf dieser Stufe fallen können; Platzhalter `{names}`.
@export var gear_drop_count_affixes_format: String = "Auf dieser Stufe auch möglich: {names}"
## Zeile über den Fenstern aller Stufen.
@export var gear_drop_windows_heading: String = "Tiers je Stufe:"
## Ein Fenster über mehrere Stufen; Platzhalter `{from}`, `{to}` und `{tiers}`.
@export var gear_drop_window_format: String = "Stufe {from}–{to}: {tiers}"
## Ein Fenster über genau eine Stufe; Platzhalter `{from}` und `{tiers}`.
@export var gear_drop_window_one_stage_format: String = "Stufe {from}: {tiers}"
## Das letzte Fenster, offen nach oben; Platzhalter `{from}` und `{tiers}`.
@export var gear_drop_window_open_format: String = "ab Stufe {from}: {tiers}"
## Tiers eines Fensters; Platzhalter `{worst}` und `{best}`.
@export var gear_drop_window_tiers_format: String = "T{worst} bis T{best}"
## Ein Fenster mit einem Tier; Platzhalter `{tier}`.
@export var gear_drop_window_single_tier_format: String = "T{tier}"
## Ein Tier eines Fensters mit seiner Chance; Platzhalter `{tier}` und `{percent}`.
@export var gear_drop_window_tier_chance_format: String = "T{tier} {percent} %"
## Trennt die Tiers mit ihren Chancen.
@export var gear_drop_window_chance_separator: String = " · "
## Überschrift des Materials nach dem Sieg.
@export var boss_material_heading: String = "Material nach dem Sieg"
## Material, das immer kommt; Platzhalter `{item}` und `{quantity}`.
@export var boss_material_guaranteed_format: String = "{item} – {quantity}, immer"
## Material mit Chance; Platzhalter `{item}`, `{quantity}` und `{percent}`.
@export var boss_material_chance_format: String = "{item} – {quantity}, mit {percent} % Chance"

@export_group("Talente")
## Überschrift des Abschnitts, der die Talentbäume erklärt.
@export var talents_heading: String = "So funktionieren Talente"
## Erklärung der Talentbäume; Platzhalter `{gold}` (Kosten des Umskillens).
@export_multiline var talents_intro_text: String = (
	"Fähigkeiten mit Talentbaum sammeln ihre Kills über alle Dungeon-Läufe und Boss-Kämpfe. Ab"
	+ ' einer Kill-Schwelle wird ein Rang frei; im Fenster "Talente" wählst du dort eine Option.'
	+ " Wählbar ist nur, was ein Pfeil mit deinem gewählten Talent im Rang davor verbindet."
	+ " Linksklick wählt aus, Rechtsklick ab, „Talente bestätigen“ übernimmt alles zusammen."
	+ " Die erste Wahl ist kostenlos, Umskillen und Abwählen kosten {gold} Gold je Talent; es gilt"
	+ " ab dem nächsten Lauf."
)
## Überschrift eines Baums; Platzhalter `{name}` (Fähigkeit).
@export var talent_tree_heading_format: String = "{name}-Talente"
## Ein Rang eines Baums; Platzhalter `{rank}` und `{kills}` (Schwelle, mit Tausenderpunkt).
@export var talent_rank_format: String = "Rang {rank} – ab {kills} Kills"
## Eine Option eines Rangs; Platzhalter `{name}` und `{description}`.
@export var talent_option_format: String = "{name}: {description}"
## Überschrift des Baums eines Zaubers, dessen Fertigkeits-Rune der Spieler nie hatte (PRD
## Talentbäume der Zauber 9); nennt den Zauber nicht.
@export var talent_tree_hidden_heading: String = "???-Talente"
## Einzige Zeile eines solchen Baums.
@export var talent_tree_hidden_text: String = (
	"Hattest du die Fertigkeits-Rune dieses Zaubers einmal," + " stehen hier seine Talente."
)
## Statt einer Meisterkarte eines solchen Baums auf der Seite der Upgrades (Name, Wirkung und
## Bedingung verdeckt).
@export var upgrade_hidden_card_text: String = "??? – Meisterkarte eines unbekannten Zaubers"
## Unter einer Karte, die Talente voraussetzt (Meisterkarte); Platzhalter `{talents}` (Namen).
@export var upgrade_requires_talents_format: String = "Nur mit den Talenten {talents}"

@export_group("Stärke und Stufen")
## Überschrift: was die Spielerstärke ist.
@export var ladder_power_heading: String = "Deine Stärke"
## Erklärung der Spielerstärke und der Bewertung.
@export_multiline var ladder_power_text: String = (
	"Deine Stärke fasst Schaden pro Sekunde und Lebenspunkte in einer Zahl zusammen (eine frische"
	+ " Figur hat 100). Ausrüstung, Passivbaum und Talente zählen mit. Jede Dungeon-Stufe und jeder"
	+ " Boss hat eine Zielstärke, bei Bossen heben die Bedingungen sie an: Liegst du darunter, wird"
	+ " es schwer, liegst du deutlich darüber, wird es leicht. Alter Inhalt wird so mit der Zeit"
	+ " leichter, neuer verlangt mehr."
)
## Überschrift der Dungeon-Stufen.
@export var ladder_dungeon_heading: String = "Dungeon-Stufen"
## Ein Dungeon; Platzhalter `{dungeon}`, `{tiers}` (Anzahl), `{tier}` und `{max}` (bis zu dieser
## Stufe steigen die Drop-Chancen auf diese Grenze in Prozent).
@export var ladder_dungeon_format: String = (
	"{dungeon}: {tiers} Stufen;" + " Drop-Chancen steigen bis Stufe {tier} auf {max} %"
)
## Ein Dungeon ohne höchste Stufe (`max_tier` 0); Platzhalter `{dungeon}`, `{tier}` und `{max}`
## wie bei `ladder_dungeon_format`.
@export var ladder_dungeon_unlimited_format: String = (
	"{dungeon}: Stufen ohne Ende, jede schwerer als die vorige;"
	+ " Drop-Chancen steigen bis Stufe {tier} auf {max} %"
)
## Überschrift: wie Boss-Bedingungen funktionieren.
@export var ladder_boss_heading: String = "So funktionieren Bedingungen"
## Was Bedingungen sind und was ihre Prozente bringen.
@export_multiline var ladder_boss_text: String = (
	"Nach dem ersten Sieg über einen Boss schaltest du vor dem Kampf Bedingungen zu, so viele und"
	+ " in welcher Mischung du willst. Jede macht den Kampf schwerer und bringt mehr Beute: Ihre"
	+ " Prozente werden addiert und erhöhen die Menge der Materialien (außer Schwarzglut) und die"
	+ " Chance auf Rune und Unikat. Die Seite „Beute“ nennt die Werte ohne diesen Bonus."
)
## Was die Zahl der Bedingungen bringt; Platzhalter `{most}` (ab so vielen zählt keine weitere,
## `BossConditionTextConfig`).
@export_multiline var ladder_boss_count_format: String = (
	"Auch ihre Zahl zählt: Mehr Bedingungen bringen mehr und bessere Teile zur Auswahl und mehr"
	+ " Fortschritt, etwa Berufungspunkte. {most} steigen nur noch die Prozente."
)
## Überschrift: alle Bosse mit ihrer Zielstärke (Enzyklopädie).
@export var ladder_all_bosses_heading: String = "Alle Bosse im Vergleich"
## Ein Boss; Platzhalter `{boss}`, `{target}` (Zielstärke ohne Bedingung) und `{names}` (seine
## Bedingungen).
@export var ladder_boss_format: String = "{boss}: Zielstärke {target} · {names}"
## Überschrift der Grundform eines Bosses (Enzyklopädie).
@export var ladder_boss_base_heading: String = "Grundform"
## Ihre Zielstärke; Platzhalter `{target}`.
@export var ladder_boss_base_format: String = "Zielstärke ohne Bedingung: {target}"
## Belohnung ohne Zusatz.
@export var ladder_reward_none_text: String = "Beute wie gewohnt"
## Karten mehr zur Auswahl; Platzhalter `{count}`.
@export var ladder_reward_cards_format: String = "Beute-Karten +{count}"
## Bessere Qualität der Beute; Platzhalter `{quality}`.
@export var ladder_reward_quality_format: String = "Beute in {quality}"
## Titel der Erklärung eines Boss-Kampfs; Platzhalter `{boss}` und `{conditions}`.
@export var boss_tier_title_format: String = "{boss} {conditions}"
## Überschrift: was die Bedingungen ändern.
@export var boss_tier_growth_heading: String = "Was die Bedingungen ändern"
## Leben; Platzhalter `{factor}`.
@export var boss_tier_hp_format: String = "Leben von Boss und Zielen: ×{factor}"
## Schaden; Platzhalter `{factor}`.
@export var boss_tier_damage_format: String = "Schaden aller Angriffe: ×{factor}"
## Tempo; Platzhalter `{factor}`.
@export var boss_tier_speed_format: String = "Tempo (Laufen, Angriffe, Geschosse): ×{factor}"
## Zielstärke; Platzhalter `{target}`.
@export var boss_tier_target_format: String = "Zielstärke: {target}"
## Überschrift der Belohnung.
@export var boss_tier_reward_heading: String = "Belohnung"
## Dieselbe Überschrift mit der Zahl der Bedingungen (Enzyklopädie); Platzhalter `{conditions}`.
@export var boss_tier_reward_heading_format: String = "Belohnung {conditions}"
## Überschrift der Bedingungen.
@export var ladder_condition_heading: String = "Bedingungen"
## Statt der Bedingungen, wenn keine zugeschaltet ist.
@export var ladder_no_condition_text: String = "keine zugeschaltet"
## Eine Bedingung; Platzhalter `{icon}`, `{name}`, `{percent}` (Beute-Bonus) und `{description}`.
@export var ladder_condition_format: String = "{icon} {name} (+{percent} % Beute): {description}"

@export_group("Passivbaum")
## Überschrift der Erklärung des Passivbaums.
@export var passive_tree_heading: String = "So funktioniert der Passivbaum"
## Erklärung von Level und Passivbaum; Platzhalter `{xp_per_kill}`, `{points_per_level}`,
## `{max_level}`.
@export_multiline var passive_tree_intro_format: String = (
	"Dein Charakter hat ein Level. Jeder Kill gibt {xp_per_kill} EP, im Dungeon wie im Boss-Kampf."
	+ " Jedes Level-up (bis Level {max_level}) gibt {points_per_level} Punkt für den Passivbaum"
	+ ' (Navigation "Passivbaum"). Ein Punkt geht nur in einen Knoten, der an deinen Baum'
	+ " grenzt; zurücknehmen ist kostenlos, solange der Rest verbunden bleibt. Wegknoten geben"
	+ " den Leitwert ihres Sektors, kleine Knoten wenig auf einen Wert oder eine Art von Fähigkeit,"
	+ " große Knoten mehr davon. Schlüsselknoten am Außenrand tauschen einen starken Vorteil gegen"
	+ " einen Preis, im Dungeon wie im Boss-Kampf. Fassungen nehmen ein 1×1-Relikt auf. Im"
	+ " Charakter-Fenster lässt sich das Level auf 1 zurücksetzen."
)
## Überschrift der Liste der Schlüsselknoten.
@export var passive_keystones_heading: String = "Schlüsselknoten"
## Ein Schlüsselknoten; Platzhalter `{name}` und `{description}`.
@export var passive_keystone_format: String = "{name}: {description}"
## Die Werte eines Schlüsselknotens hinter seiner Beschreibung; Platzhalter `{bonuses}`.
@export var passive_keystone_bonuses_format: String = " ({bonuses})"
## Ein Wert darin; Platzhalter `{value}` (mit Vorzeichen) und `{stat}`.
@export var passive_bonus_line_format: String = "{value} {stat}"

@export_group("Bedienung")
## Beschriftung des Knopfes, der die Box zeigt (die Schrift hat keine Symbole: ein "i").
@export var info_button_text: String = "i"
## Tooltip-Text des Knopfes (nötig, damit der Tooltip erscheint).
@export var info_button_tooltip: String = "Regeln dieses Dungeons"
## Knopf der angepinnten Box: schließen.
@export var close_button_text: String = "Schließen"
## Knopf im Pausenmenü.
@export var pause_rules_button_text: String = "Dungeon-Regeln"
## Zwischenüberschrift der normalen Upgrades.
@export var upgrade_group_common_text: String = "Normal"
## Zwischenüberschrift der seltenen Upgrades.
@export var upgrade_group_rare_text: String = "Selten"
## Zwischenüberschrift der epischen Upgrades.
@export var upgrade_group_epic_text: String = "Episch"
## Zwischenüberschrift der legendären Upgrades.
@export var upgrade_group_legendary_text: String = "Legendär"
## Zwischenüberschrift der Verschmelzungen.
@export var upgrade_group_fusion_text: String = "Verschmelzung"
## Überschrift der Regeln der Wandlungen (PRD Fähigkeiten-Wandlung 8).
@export var transformation_rules_heading: String = "So funktionieren Wandlungen"
## Die Regeln der Wandlungen, eine Zeile je Regel.
@export var transformation_rules: Array[String] = [
	(
		"Erreicht Feuerwelle, Flammenmantel oder Meteorschauer Stufe 5, bietet das nächste Level-up"
		+ " ihre drei Wandlungen an. Eine Wandlung baut die Fähigkeit um: Sie bekommt etwas Neues"
		+ " und zahlt dafür einen Preis."
	),
	(
		"Entweder Wandlung oder Verschmelzung: Nach einer Wandlung ist keine Verschmelzung mit dieser"
		+ " Fähigkeit mehr möglich. Die Karte sagt vorher, welche verloren geht."
	),
	(
		"Ist eine Verschmelzung mit dieser Fähigkeit schon bereit, steht sie links neben den"
		+ " Wandlungen."
	),
	(
		"„Wandlung ablehnen“ (zweimal drücken) ist endgültig: Die Wandlung kommt in diesem Lauf nicht"
		+ " wieder, die Fähigkeit bleibt auf Stufe 5 und kann weiter verschmolzen werden. Du bekommst"
		+ " stattdessen ein normales Level-up."
	),
	(
		"Im Wandlungs-Angebot gibt es weder Neu würfeln noch Verbannen. Alle Stufen-Boni und"
		+ " allgemeinen Karten wirken nach der Wandlung weiter."
	),
]
## Überschrift der Wandlungen einer Fähigkeit; Platzhalter `{ability}`.
@export var transformation_group_format: String = "Wandlungen: {ability}"

@export_group("Maße und Farben")
## Breite der Box in Pixeln der Basisauflösung (größer als 0).
@export var panel_width_px: int = 420
## Gewünschte Breite eines Abschnitts im großen Fenster der Dungeon-Regeln in Pixeln (größer als
## 0); daraus folgt, wie viele Spalten nebeneinander stehen. Die Abschnitte füllen ihre Spalte.
@export var wide_section_width_px: int = 460
## Breite der linken Leiste des Regeln-Fensters in Pixeln (größer als 0).
@export var navigation_width_px: int = 260
## Anteil des Bildschirms, den das Fenster der Dungeon-Regeln einnimmt (0,3 bis 1).
@export_range(0.3, 1.0, 0.01) var popup_screen_ratio: float = 0.92
## Kantenlänge der Item-Symbole in Pixeln (größer als 0).
@export var icon_size_px: int = 20
## Kantenlänge des Farbpunkts eines Affixes in Pixeln (größer als 0).
@export var swatch_size_px: int = 12
## Breite der Tastenspalte der Steuerung in Pixeln (größer als 0; PRD GUI-Untermenüs P16): So
## stehen die Wirkungen aller Tasten bündig untereinander, auch neben "Linksklick".
@export var key_column_width_px: int = 120
## Mindestbreite einer Tasten-Plakette in Pixeln (größer als 0), damit "W" wie eine Taste aussieht.
@export var key_cap_min_width_px: int = 32
## Farbe von Nachteilen (gedämpftes Orange).
@export var worse_color: Color = Color("e0a060")
## Farbe von Verbesserungen (Grün).
@export var better_color: Color = Color("6fd08c")
## Farbpunkt vor dem Leben eines Gegners.
@export var enemy_hp_color: Color = Color("e05555")
## Farbpunkt vor dem Schaden eines Gegners.
@export var enemy_damage_color: Color = Color("f08a3c")
## Farbpunkt vor dem Tempo eines Gegners.
@export var enemy_speed_color: Color = Color("5ab4f0")
## Farbpunkt vor den EXP eines Gegners.
@export var enemy_xp_color: Color = Color("f0d040")


## Der Titel der Box.
func build_title(dungeon_name: String, tier: int) -> String:
	return title_format.format({"dungeon": dungeon_name, "tier": str(tier)})


## Ein Text zum Zuschlag der Stufe auf die Drop-Chancen (`DropChanceBoost`): füllt `{dungeon}`,
## `{tier}` (auf dieser Stufe ist die Grenze erreicht) und `{max}` (die Grenze in Prozent).
func describe_drop_boost(format: String, dungeon: DungeonDef) -> String:
	return (
		format
		. format(
			{
				"dungeon": dungeon.display_name,
				"tier": str(dungeon.drop_chance_max_tier),
				"max": UpgradeStrengthTexts.format_number(dungeon.drop_chance_max_percent),
			}
		)
	)


## Die Zwischenüberschrift einer Seltenheit in der Liste der Upgrades.
func get_upgrade_group_text(rarity: UpgradeRarity.Rarity) -> String:
	match rarity:
		UpgradeRarity.Rarity.RARE:
			return upgrade_group_rare_text
		UpgradeRarity.Rarity.EPIC:
			return upgrade_group_epic_text
		UpgradeRarity.Rarity.LEGENDARY:
			return upgrade_group_legendary_text
		UpgradeRarity.Rarity.FUSION:
			return upgrade_group_fusion_text
		_:
			return upgrade_group_common_text


## Die Beschriftung der Seite in der linken Leiste.
func get_category_label(category: InfoSection.Category) -> String:
	return category_labels[category]


## Das Wort zu einer Häufigkeit.
func get_frequency_text(frequency: DropFrequency.Frequency) -> String:
	match frequency:
		DropFrequency.Frequency.COMMON:
			return frequency_common_text
		DropFrequency.Frequency.UNCOMMON:
			return frequency_uncommon_text
		_:
			return frequency_rare_text


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"title_format": PackedStringArray(["dungeon", "tier"]),
		"end_survival_format": PackedStringArray(["time"]),
		"modifier_line_format": PackedStringArray(["label", "description"]),
		"selectable_modifier_line_format": PackedStringArray(["label", "description", "bonus"]),
		"stat_line_format": PackedStringArray(["stat", "full", "dungeon"]),
		"lifesteal_cap_format": PackedStringArray(["percent"]),
		"partial_lifesteal_format": PackedStringArray(["abilities"]),
		"debuff_line_format": PackedStringArray(["name", "description"]),
		"enemy_timing_format": PackedStringArray(["minute"]),
		"enemy_hp_format": PackedStringArray(["value"]),
		"enemy_speed_format": PackedStringArray(["value"]),
		"enemy_xp_format": PackedStringArray(["value"]),
		"enemy_contact_damage_format": PackedStringArray(["damage", "seconds"]),
		"enemy_arrow_damage_format": PackedStringArray(["damage", "seconds"]),
		"enemy_laser_damage_format": PackedStringArray(["damage", "seconds"]),
		"enemy_spit_damage_format": PackedStringArray(["damage", "seconds"]),
		"enemy_puddle_effect_format": PackedStringArray(["radius", "seconds", "damage"]),
		"enemy_effect_format": PackedStringArray(["effect"]),
		"enemy_tier_factor_format": PackedStringArray(["value", "factor"]),
		"tier_growth_heading_format": PackedStringArray(["tier"]),
		"tier_growth_hp_format": PackedStringArray(["factor"]),
		"tier_growth_hp_minute_format": PackedStringArray(["percent"]),
		"tier_growth_damage_format": PackedStringArray(["factor"]),
		"tier_growth_speed_format": PackedStringArray(["move", "attack", "projectile"]),
		"tier_growth_credits_format": PackedStringArray(["factor"]),
		"tier_growth_elite_format": PackedStringArray(["percent", "base"]),
		"tier_growth_drops_format": PackedStringArray(["tier", "max"]),
		"elite_chance_format": PackedStringArray(["percent"]),
		"elite_affix_range_format": PackedStringArray(["min", "max"]),
		"elite_affix_fixed_format": PackedStringArray(["count"]),
		"affix_line_format": PackedStringArray(["name", "description"]),
		"drop_line_format":
		PackedStringArray(["item", "frequency", "percent", "quantity", "source"]),
		"drop_percent_format": PackedStringArray(["percent"]),
		"magnet_format": PackedStringArray(["interval"]),
		"elite_bonus_format": PackedStringArray(["item", "percent", "quantity", "tier", "pity"]),
		"elite_bonus_tier_format": PackedStringArray(["tier"]),
		"loot_tier_band_format": PackedStringArray(["min", "max"]),
		"elite_bonus_pity_format": PackedStringArray(["count"]),
		"elite_bonus_pity_one_format": PackedStringArray(["count"]),
		"elite_bonus_pick_format": PackedStringArray(["percent", "count"]),
		"loot_pick_chance_format": PackedStringArray(["percent", "count"]),
		"goblin_chance_format": PackedStringArray(["percent", "tier", "pity"]),
		"goblin_tier_format": PackedStringArray(["tier"]),
		"goblin_behavior_format": PackedStringArray(["seconds"]),
		"goblin_spill_format": PackedStringArray(["percent"]),
		"goblin_chest_format": PackedStringArray(["percent"]),
		"chest_drop_format": PackedStringArray(["percent", "max"]),
		"rare_loot_rule_format": PackedStringArray(["percent"]),
		"dungeon_unlocked_hint_format": PackedStringArray(["dungeon"]),
		"consumable_line_format": PackedStringArray(["name", "effect", "max"]),
		"chest_tiers_format": PackedStringArray(["tier", "bronze", "silver", "gold"]),
		"chest_gold_pity_format": PackedStringArray(["count"]),
		"chest_gold_pity_one_format": PackedStringArray(["count"]),
		"chest_pick_format": PackedStringArray(["count"]),
		"chest_choice_format": PackedStringArray(["item", "quantity"]),
		"chest_chance_format": PackedStringArray(["item", "quantity", "percent", "tier"]),
		"boss_loot_offer_format": PackedStringArray(["count"]),
		"boss_loot_quality_format": PackedStringArray(["quality"]),
		"boss_loot_tiers_format": PackedStringArray(["count", "chances"]),
		"boss_loot_single_tier_format": PackedStringArray(["count", "tier"]),
		"boss_loot_base_values_format": PackedStringArray(["names"]),
		"boss_loot_affixes_format": PackedStringArray(["count", "names"]),
		"gear_drop_chances_format": PackedStringArray(["normal", "elite"]),
		"gear_drop_chests_format":
		PackedStringArray(["bronze", "bronze_count", "silver", "gold", "goblin"]),
		"gear_drop_pieces_format": PackedStringArray(["names"]),
		"gear_drop_one_staff_format": PackedStringArray(["percent", "names"]),
		"gear_drop_staffs_format": PackedStringArray(["percent", "names"]),
		"gear_drop_count_affixes_format": PackedStringArray(["names"]),
		"gear_drop_window_format": PackedStringArray(["from", "to", "tiers"]),
		"gear_drop_window_one_stage_format": PackedStringArray(["from", "tiers"]),
		"gear_drop_window_open_format": PackedStringArray(["from", "tiers"]),
		"gear_drop_window_tiers_format": PackedStringArray(["worst", "best"]),
		"gear_drop_window_single_tier_format": PackedStringArray(["tier"]),
		"gear_drop_window_tier_chance_format": PackedStringArray(["tier", "percent"]),
		"boss_material_guaranteed_format": PackedStringArray(["item", "quantity"]),
		"boss_material_chance_format": PackedStringArray(["item", "quantity", "percent"]),
		"quantity_single_format": PackedStringArray(["count"]),
		"quantity_range_format": PackedStringArray(["min", "max"]),
		"source_some_format": PackedStringArray(["enemies"]),
		"ability_hint_item_format": PackedStringArray(["item"]),
		"blink_description_format": PackedStringArray(["distance", "cooldown_s", "invulnerable_s"]),
		"term_line_format": PackedStringArray(["term", "explanation"]),
		"elite_strength_format": PackedStringArray(["hp", "damage", "xp"]),
		"term_tooltip_format": PackedStringArray(["explanation", "affected", "boosted_by"]),
		"talent_tree_heading_format": PackedStringArray(["name"]),
		"talent_rank_format": PackedStringArray(["rank", "kills"]),
		"talent_option_format": PackedStringArray(["name", "description"]),
		"upgrade_requires_talents_format": PackedStringArray(["talents"]),
		"talent_tree_hidden_heading": PackedStringArray(),
		"talent_tree_hidden_text": PackedStringArray(),
		"upgrade_hidden_card_text": PackedStringArray(),
		"passive_tree_heading": PackedStringArray(),
		"passive_tree_intro_format":
		PackedStringArray(["xp_per_kill", "points_per_level", "max_level"]),
		"passive_keystones_heading": PackedStringArray(),
		"passive_keystone_format": PackedStringArray(["name", "description"]),
		"passive_keystone_bonuses_format": PackedStringArray(["bonuses"]),
		"passive_bonus_line_format": PackedStringArray(["value", "stat"]),
		"tier_drop_bonus_format": PackedStringArray(["tier", "max"]),
		"ladder_power_heading": PackedStringArray(),
		"ladder_power_text": PackedStringArray(),
		"ladder_dungeon_heading": PackedStringArray(),
		"ladder_dungeon_format": PackedStringArray(["dungeon", "tiers", "tier", "max"]),
		"ladder_dungeon_unlimited_format": PackedStringArray(["dungeon", "tier", "max"]),
		"ladder_boss_heading": PackedStringArray(),
		"ladder_boss_text": PackedStringArray(),
		"ladder_boss_count_format": PackedStringArray(["most"]),
		"ladder_all_bosses_heading": PackedStringArray(),
		"ladder_boss_format": PackedStringArray(["boss", "target", "names"]),
		"ladder_boss_base_heading": PackedStringArray(),
		"ladder_boss_base_format": PackedStringArray(["target"]),
		"ladder_reward_none_text": PackedStringArray(),
		"ladder_reward_cards_format": PackedStringArray(["count"]),
		"ladder_reward_quality_format": PackedStringArray(["quality"]),
		"ladder_condition_heading": PackedStringArray(),
		"ladder_no_condition_text": PackedStringArray(),
		"boss_tier_title_format": PackedStringArray(["boss", "conditions"]),
		"boss_tier_growth_heading": PackedStringArray(),
		"boss_tier_hp_format": PackedStringArray(["factor"]),
		"boss_tier_damage_format": PackedStringArray(["factor"]),
		"boss_tier_speed_format": PackedStringArray(["factor"]),
		"boss_tier_target_format": PackedStringArray(["target"]),
		"boss_tier_reward_heading": PackedStringArray(),
		"boss_tier_reward_heading_format": PackedStringArray(["conditions"]),
		"ladder_condition_format": PackedStringArray(["icon", "name", "percent", "description"]),
		"talents_heading": PackedStringArray(),
		"talents_intro_text": PackedStringArray(["gold"]),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), templates[property_name]
			)
		)
	var plain_texts: Array[String] = [
		"rules_heading",
		"stats_heading",
		"healing_heading",
		"ability_hint_heading",
		"blink_heading",
		"terms_heading",
		"term_marker_text",
		"enemies_heading",
		"elites_heading",
		"enemy_from_start_text",
		"affixes_heading",
		"elite_description_text",
		"drops_heading",
		"end_defeat_all_text",
		"end_endless_text",
		"end_boss_text",
		"lifesteal_off_text",
		"frequency_common_text",
		"frequency_uncommon_text",
		"frequency_rare_text",
		"source_all_text",
		"exp_orbs_text",
		"info_button_text",
		"info_button_tooltip",
		"close_button_text",
		"pause_rules_button_text",
		"upgrade_group_common_text",
		"upgrade_group_rare_text",
		"upgrade_group_epic_text",
		"upgrade_group_legendary_text",
		"upgrade_group_fusion_text",
		"transformation_rules_heading",
		"boss_loot_heading",
		"boss_material_heading",
		"gear_drop_heading",
		"gear_drop_windows_heading",
		"goblin_heading",
		"goblin_jackpot_text",
		"chest_heading",
		"consumables_heading",
		"consumables_intro_text",
		"banish_rule_text",
		"rare_loot_heading",
		"rare_loot_feedback_text",
		"chest_collect_text",
		"chest_bronze_heading",
		"chest_silver_heading",
		"chest_gold_heading",
	]
	for text_name in plain_texts:
		if str(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	for size_name: String in [
		"panel_width_px",
		"wide_section_width_px",
		"navigation_width_px",
		"icon_size_px",
		"swatch_size_px",
		"key_column_width_px",
		"key_cap_min_width_px",
	]:
		if int(get(size_name)) <= 0:
			problems.append(
				"%s muss größer als 0 sein (ist %d)." % [size_name, int(get(size_name))]
			)
	if transformation_rules.is_empty():
		problems.append("transformation_rules darf nicht leer sein.")
	if not transformation_group_format.contains("{ability}"):
		problems.append("transformation_group_format braucht den Platzhalter {ability}.")
	if category_labels.size() != InfoSection.Category.size():
		problems.append(
			(
				"category_labels braucht %d Einträge, einen je Seite (hat %d)."
				% [InfoSection.Category.size(), category_labels.size()]
			)
		)
	for label in category_labels:
		if label.strip_edges().is_empty():
			problems.append("category_labels darf keinen leeren Eintrag haben.")
	if popup_screen_ratio < 0.3 or popup_screen_ratio > 1.0:
		problems.append("popup_screen_ratio muss von 0,3 bis 1 sein (ist %s)." % popup_screen_ratio)
	if damage_meter_info != null:
		for problem in damage_meter_info.validate():
			problems.append("damage_meter_info: %s" % problem)
	if gear_info != null:
		for problem in gear_info.validate():
			problems.append("gear_info: %s" % problem)
	if reforge_info != null:
		for problem in reforge_info.validate():
			problems.append("reforge_info: %s" % problem)
	if unique_info != null:
		for problem in unique_info.validate():
			problems.append("unique_info: %s" % problem)
	if boss_conditions == null:
		problems.append("boss_conditions fehlt.")
	else:
		for problem in boss_conditions.validate():
			problems.append("boss_conditions: %s" % problem)
	if build_info != null:
		for problem in build_info.validate():
			problems.append("build_info: %s" % problem)
	return problems
