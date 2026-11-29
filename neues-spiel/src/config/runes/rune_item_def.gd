class_name RuneItemDef
extends StackableItemDef
## Eine Rune als Item im Lager (PRD Stäbe/Runen/Passivbaum 5.2): ein Feld, stapelbar je Rune und
## Stufe. Sie steht in keiner `.tres`, sondern entsteht aus ihrer Definition
## (`RuneCatalog.get_item`). Als Stapel liegt sie nie im aktiven Raster; sie wirkt nur im Stab.

const SKILL_ID_PREFIX: String = "skill_rune_"
const SUPPORT_ID_PREFIX: String = "rune_"

## Die Fertigkeits-Rune, oder `null` bei einer Unterstützungs-Rune.
var skill_rune: SkillRuneDef
## Die Unterstützungs-Rune, oder `null` bei einer Fertigkeits-Rune.
var support_rune: SupportRuneDef
## Die Stufe (1 bei einer Fertigkeits-Rune).
var level: int = 1


## Die Item-ID der Fertigkeits-Rune mit dieser Kennung.
static func skill_item_id(rune_id: StringName) -> String:
	return SKILL_ID_PREFIX + String(rune_id)


## Die Item-ID der Unterstützungs-Rune mit dieser Kennung auf dieser Stufe.
static func support_item_id(rune_id: StringName, rune_level: int) -> String:
	return "%s%s_%d" % [SUPPORT_ID_PREFIX, rune_id, rune_level]


static func create_skill(rune: SkillRuneDef, config: RuneConfig) -> RuneItemDef:
	var item := RuneItemDef.new()
	item.skill_rune = rune
	item.id = skill_item_id(rune.id)
	item.display_name = config.skill_item_name_format.format({"name": rune.display_name})
	item._fill_common(rune.display_name, rune.description, rune.accent_color, config)
	return item


static func create_support(
	rune: SupportRuneDef, rune_level: int, config: RuneConfig
) -> RuneItemDef:
	var item := RuneItemDef.new()
	item.support_rune = rune
	item.level = rune_level
	item.id = support_item_id(rune.id, rune_level)
	item.display_name = config.support_item_name_format.format(
		{"name": rune.display_name, "level": str(rune_level)}
	)
	item._fill_common(rune.display_name, rune.description, rune.accent_color, config)
	return item


func is_skill_rune() -> bool:
	return skill_rune != null


## Die Kennung der Rune (ohne Stufe).
func get_rune_id() -> StringName:
	return skill_rune.id if skill_rune != null else support_rune.id


func _fill_common(rune_name: String, text: String, accent: Color, config: RuneConfig) -> void:
	short_name = rune_name
	description = text
	color = accent
	icon_ref = id
	stack_max = config.stack_max
