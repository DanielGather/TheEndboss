class_name QualityLook
extends RefCounted
## Wie ein Item mit Qualität aussieht (PRD Crafting-Qualität 7.4): Randfarbe im Raster, Name mit
## Stufe im Infokasten, die Zeile "Qualität: ..." und bei einem Kunstwerk sein Effekt mit
## Erklärung. Alle Texte und Maße stehen in der `QualityConfig`. Das Raster baut den Look je
## Instanz und gibt ihn der Item-Ansicht und dem Infokasten; die rechnen nichts.

## Die Stufe des Items (nie Normal, ein Normal-Item hat keinen Look).
var tier: ItemQuality.Tier
## Farbe der Stufe: Rand im Raster und Name im Infokasten.
var color: Color
## Name im Infokasten, zum Beispiel "Kupferring (Meisterwerk)".
var name_text: String
## Zeilen unter den Werten: die Stufe, bei einem Kunstwerk dazu Effekt-Name und Erklärung.
var lines: Array[String] = []
## Randstärke im Raster in Pixeln.
var border_width_px: int
## Deckkraft des Glanzes eines Kunstwerks (0 bis 1).
var glow_alpha: float
## Ist das Item ein Kunstwerk (mit Glanz im Raster)?
var is_artwork: bool
## Zeilen aus `lines`, die rot stehen (der Nachteil eines verfluchten Relikts).
var danger_lines: Array[String] = []
## Zeilen, die nur bei gehaltener Alt-Taste erscheinen (Bereich und Wurf eines Relikts).
var detail_lines: Array[String] = []


## Der Look dieser Instanz, oder null: Ein Normal-Item und ein Rahmen sehen aus wie immer.
## `effect_id` ist der Kunstwerk-Effekt (leer oder unbekannt: die Zeilen zum Effekt entfallen).
static func create(
	item: GridEquipmentItemDef, tier: ItemQuality.Tier, effect_id: String, game_content: GameContent
) -> QualityLook:
	if tier == ItemQuality.Tier.NORMAL or item.frame != null:
		return null

	var quality_config := game_content.quality_config
	var tier_def := quality_config.get_tier_def(tier)
	var look := QualityLook.new()
	look.tier = tier
	look.color = tier_def.color
	look.name_text = quality_config.name_with_quality_format.format(
		{"item": item.display_name, "quality": tier_def.display_name}
	)
	var bonus_percent := UpgradeStrengthTexts.format_number(tier_def.stat_bonus * 100.0)
	var quality_line := quality_config.tooltip_quality_format.format(
		{"quality": tier_def.display_name, "percent": bonus_percent}
	)
	look.lines.append(quality_line)
	look.border_width_px = quality_config.grid_border_width_px
	look.glow_alpha = quality_config.artwork_glow_alpha
	look.is_artwork = tier == ItemQuality.Tier.ARTWORK
	look._append_effect_lines(effect_id, game_content)
	return look


func _append_effect_lines(effect_id: String, game_content: GameContent) -> void:
	var effect := game_content.find_artwork_effect(effect_id)
	if effect == null:
		return
	lines.append(
		game_content.quality_config.tooltip_effect_format.format({"effect": effect.display_name})
	)
	lines.append(effect.describe())
	var limit := SpellFit.describe_artwork_limit(effect, game_content)
	if not limit.is_empty():
		lines.append(limit)
