class_name ElementFireballLooks
extends RefCounted
## Das Aussehen des Feuerballs je Element (PRD Elemente und Zustände 6.5, Etappe 7a), geteilt von
## Dungeon (`DungeonFireball`) und Boss-Kampf (`FireballWeapon`): Feuer und „ohne“ zeigen die
## `FireballSpriteConfig` wie heute; Frost und Blitz eine Kopie mit dem Geschoss ihres
## `ElementLook` (eigener Kern, Schweif, Einschlag-Funken), ohne eigenes Geschoss die Feuer-Optik
## in ihrer Akzentfarbe getönt. Dazu die Dämpfung der Lichtblitze für „Blitzen verringern“; mit der
## Einstellung flackert auch das Glühen der Geschosse schwächer und seltener, und die Entladungen
## um den Blitz-Kern springen seltener (Nachbesserung 7b). Gilt für jedes neue Geschoss; die
## Einstellung lässt sich mitten im Lauf umschalten.

var _sprite_config: FireballSpriteConfig = null
var _element_config: ElementConfig = null
var _configs: Dictionary[Element.Kind, FireballSpriteConfig] = {}
## Dieselben, gedämpft für „Blitzen verringern“.
var _calm_configs: Dictionary[Element.Kind, FireballSpriteConfig] = {}
var _calm_looks: Dictionary[Element.Kind, ElementLook] = {}


static func create(
	sprite_config: FireballSpriteConfig, element_config: ElementConfig
) -> ElementFireballLooks:
	var looks := ElementFireballLooks.new()
	looks._sprite_config = sprite_config
	looks._element_config = element_config
	return looks


## Mit den Elementen aus dem Spielinhalt (`GameState.game_content`); ohne Inhalt sieht alles aus
## wie Feuer.
static func from_game_state(sprite_config: FireballSpriteConfig) -> ElementFireballLooks:
	var content := GameState.game_content
	return create(sprite_config, content.element_config if content != null else null)


## Wie hell Lichtblitze und Lichter sind: 1, mit „Blitzen verringern“ der Anteil der Config.
static func get_flash_factor(element_config: ElementConfig) -> float:
	if element_config == null or not InterfaceService.is_flashing_reduced():
		return 1.0
	return element_config.reduced_flash_factor


func get_sprite_config() -> FireballSpriteConfig:
	return _sprite_config


func get_element_config() -> ElementConfig:
	return _element_config


## Hat ein neues Geschoss bei so vielen Geschossen in der Luft nur Kern und Glühen, ohne Funkenspur
## und Element-Verzierung (`ElementConfig.projectile_trail_limit`)? Ohne Config nie.
func is_simple_at(flying_count: int) -> bool:
	return _element_config != null and flying_count >= _element_config.projectile_trail_limit


## Das Aussehen dieses Elements für Form um den Kern und Einschlag; `null` für Feuer und „ohne“
## (der Feuerball wie heute).
func look_for(element: Element.Kind) -> ElementLook:
	if element == Element.Kind.FIRE or _element_config == null:
		return null
	var element_def := _element_config.get_element(element)
	if element_def == null or element_def.look == null:
		return null
	if not InterfaceService.is_flashing_reduced():
		return element_def.look
	return _calm_look_for(element, element_def.look)


## Die Config des Geschosses in diesem Element (für Feuer und „ohne“ die eigene); mit „Blitzen
## verringern“ mit gedämpftem Flackern.
func sprite_config_for(element: Element.Kind) -> FireballSpriteConfig:
	var sprite_config := _plain_sprite_config_for(element)
	if (
		_element_config == null
		or sprite_config.effect_look == null
		or not InterfaceService.is_flashing_reduced()
	):
		return sprite_config
	if not _calm_configs.has(element):
		var calm := sprite_config.duplicate() as FireballSpriteConfig
		calm.effect_look = sprite_config.effect_look.duplicate() as FireballEffectLookConfig
		calm.effect_look.flicker_amount *= _element_config.reduced_flash_factor
		calm.effect_look.flicker_per_s = minf(
			calm.effect_look.flicker_per_s, _element_config.reduced_flicker_max_per_s
		)
		_calm_configs[element] = calm
	return _calm_configs[element]


## Das Aussehen mit seltener springenden Entladungen (höchstens `reduced_flicker_max_per_s`).
func _calm_look_for(element: Element.Kind, look: ElementLook) -> ElementLook:
	if look.projectile_detail != ElementLook.Detail.ARCS:
		return look
	if not _calm_looks.has(element):
		var calm := look.duplicate() as ElementLook
		calm.projectile_detail_speed = minf(
			look.projectile_detail_speed, _element_config.reduced_flicker_max_per_s
		)
		_calm_looks[element] = calm
	return _calm_looks[element]


func _plain_sprite_config_for(element: Element.Kind) -> FireballSpriteConfig:
	if _configs.has(element):
		return _configs[element]
	var element_def := _element_config.get_element(element) if _element_config != null else null
	if (
		element == Element.Kind.FIRE
		or element_def == null
		or element_def.look == null
		or _sprite_config.effect_look == null
	):
		return _sprite_config
	var element_config := _sprite_config.duplicate() as FireballSpriteConfig
	if element_def.look.projectile != null:
		element_config.effect_look = element_def.look.projectile
	else:
		element_config.effect_look = _sprite_config.effect_look.tinted(element_def.accent_color)
	_configs[element] = element_config
	return element_config


## Wie hell Lichtblitze sind (`get_flash_factor` mit den Elementen dieses Aussehens).
func get_flash_factor_now() -> float:
	return get_flash_factor(_element_config)
