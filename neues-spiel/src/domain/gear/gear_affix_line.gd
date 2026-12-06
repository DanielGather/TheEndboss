class_name GearAffixLine
extends RefCounted
## Eine Zeile eines gewürfelten Platzes, wie die Anzeigen sie zeigen (Infokasten, Detail-Fenster):
## der Text des Werts und dahinter Tier und Bereich in der Farbe des Tiers. Gebaut von
## `GearAffixLines`; nach dem Bauen nie verändert.

## Die ID des Affixes.
var affix_id: StringName = &""
## Der Wert, der wirkt: der Wurf mal Qualität (ohne Rahmen); bei einem Stückzahl-Affix der Wurf.
var value: float = 0.0
## Der rohe Wurf des Platzes ohne Qualität und Rahmen (`GearAffixValues.get_value`); liegt immer
## im Bereich `range_min` bis `range_max`.
var roll_value: float = 0.0
## Der Tier von 1 (bester) bis 6, oder `RolledAffix.NO_TIER` bei einem Stückzahl-Affix.
var tier: int = RolledAffix.NO_TIER
## Kleinster und größter Wurf dieses Tiers an diesem Platz (beim Grundwert mal
## `base_value_factor`), gerundet wie der Wurf, ohne Qualität. Ohne Tier beide gleich dem Wurf.
var range_min: float = 0.0
var range_max: float = 0.0
## Ist das der Grundwert des Stücks?
var is_base_value: bool = false
## Wirkt der Platz als Fähigkeiten-Effekt oder Regel statt als Charakterwert?
var is_effect: bool = false
## Der Wert als Text: "Leben +31" oder "+6 % Frostschaden".
var text: String = ""
## Tier, Bereich und ab Gut der Aufschlag: "(T2, 30–39 · +20 % Qualität)"; leer ohne Tier.
var tier_text: String = ""
## Die Farbe des Tier-Vermerks.
var tier_color: Color = Color.WHITE
