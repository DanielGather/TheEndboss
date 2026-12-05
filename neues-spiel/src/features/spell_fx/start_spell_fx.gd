@abstract class_name StartSpellFx
extends Node2D
## Die Optik und die Töne eines Start-Zaubers ohne Flug (PRD Kettenblitz/Pulsschlag 7), geteilt von
## Dungeon (`DungeonSpellcaster`) und Boss-Kampf (`PlayerSpellcaster`): Der Zaubernde gibt jeden
## Wurf hierher (`show_strike`), die Unterklasse zeigt ihn (Kettenblitz: `ChainLightningFx`,
## Pulsschlag: `PulseFx`) aus einem Pool und spielt je Wurf einen Ton für den Wurf und einen für
## Treffer oder Krit (nicht je Ziel). Nur Anzeige: Wen der Wurf trifft, steht schon fest. Farben aus
## dem eigenen Look, mit einer Wechsel-Rune die des neuen Elements (`ElementLook`). „Blitzen
## verringern“ dämpft Kern, Licht und Flackern (`ElementFireballLooks.get_flash_factor`). Die Zeit
## läuft über `_process` (pausiert mit dem Spiel).

## Pixelgröße der Textur für Glühen, Partikel und Licht (reine Zeichen-Auflösung).
const GLOW_TEXTURE_SIZE_PX: int = 64
## Pixelgröße der weißen Textur unter den Vielecken der Formen (reine Zeichen-Auflösung).
const WHITE_TEXTURE_SIZE_PX: int = 4

static var _glow_texture: GradientTexture2D = null
static var _white_texture: GradientTexture2D = null

## Stumm (Vorschau der Formen im Talente-Screen): keine Töne je Wurf.
var is_muted: bool = false

## Das Element, das der Zauber ohne Wechsel-Rune hat (dann gelten die eigenen Farben).
var _native_element: Element.Kind = Element.Kind.NONE
var _elements: ElementConfig = null
## Wie viele Gegner gerade im Bild sind (Grenze der Partikel, `ElementConfig.particle_enemy_limit`).
var _crowd_size: int = 0
## Das Nachleuchten bzw. die Brandspur am Boden (eigene Tiefe im Dungeon).
var _ground: Node2D = null
## Tiefe im Boss-Kampf aus dem Look (`arena_z_index`).
var _arena_z_index: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Die Optik zu diesem Start-Zauber; `null` für den Feuerball (er hat seine eigene Szene) und
## für einen Zauber ohne Look.
static func create_for(
	ability_id: DungeonAbility.Id, abilities: DungeonAbilitiesConfig, elements: ElementConfig
) -> StartSpellFx:
	match ability_id:
		DungeonAbility.Id.CHAIN_LIGHTNING:
			if abilities.chain_lightning.look != null:
				return ChainLightningFx.create(abilities.chain_lightning, elements)
		DungeonAbility.Id.PULSE:
			if abilities.pulse.look != null:
				return PulseFx.create(abilities.pulse, elements)
	return null


## Zeigt einen Wurf von `origin` (Stabspitze bzw. Mitte des Pulses) zum Zielpunkt `aim_point` mit
## seinen Einschlägen in ihrer Reihenfolge (leer: ins Leere); `radius` ist der des Pulses (0 beim
## Kettenblitz); `element` das Element der Treffer; `pull_px`, wie weit der Puls Gegner zur Mitte
## zieht (Rune Strudel, sonst 0).
@abstract func show_strike(
	origin: Vector2,
	aim_point: Vector2,
	impacts: Array[SpellImpact],
	radius: float,
	element: Element.Kind,
	pull_px: float = 0.0
) -> void

## Wie viele Blitze bzw. Wellen gerade laufen.
@abstract func get_active_count() -> int

## Lässt alles um `delta_s` Sekunden altern.
@abstract func advance(delta_s: float) -> void


## Im Boss-Kampf: über dem Körper des Bosses, der erst nach dem Zaubernden in die Welt kommt.
func put_above_targets() -> void:
	z_index = _arena_z_index


## Das Nachleuchten am Boden in eigener, absoluter Tiefe (Dungeon: unter den Gegnern).
func put_ground_at(z: int) -> void:
	_ground.z_as_relative = false
	_ground.z_index = z


func get_ground() -> Node2D:
	return _ground


## Wie viele Gegner gerade im Bild sind (über `particle_enemy_limit` keine Partikel).
func set_crowd_size(count: int) -> void:
	_crowd_size = count


## Wie hell Kern, Lichtblitz und Licht sind: 1, mit „Blitzen verringern“ `reduced_flash_factor`.
func get_flash_factor() -> float:
	return ElementFireballLooks.get_flash_factor(_elements)


## Das Aussehen des Elements, wenn eine Wechsel-Rune den Zauber umfärbt; `null` für das eigene
## Element (dann gelten die Farben des Looks).
func get_element_look(element: Element.Kind) -> ElementLook:
	if element == _native_element or element == Element.Kind.NONE or _elements == null:
		return null
	var element_def := _elements.get_element(element)
	return element_def.look if element_def != null else null


func _process(delta: float) -> void:
	advance(delta)


func _setup_base(native_element: Element.Kind, elements: ElementConfig, arena_z_index: int) -> void:
	_native_element = native_element
	_arena_z_index = arena_z_index
	_elements = elements
	_rng.randomize()
	_ground = Node2D.new()
	_ground.name = "Ground"
	_ground.material = FireballEffectView.additive_material()
	add_child(_ground)


func _allows_particles() -> bool:
	return _elements == null or _crowd_size <= _elements.particle_enemy_limit


## Höchstens so viele Lichter gleichzeitig (`ElementConfig.max_highlight_lights`).
func _max_lights() -> int:
	return _elements.max_highlight_lights if _elements != null else 1


## Ein Ton für den Wurf, dazu einer für Krit (ein Einschlag kritisch) oder Treffer – einmal je Wurf;
## stumm nichts.
func _play_sounds(
	impacts: Array[SpellImpact],
	cast_event: SoundEvent.Id,
	hit_event: SoundEvent.Id,
	crit_event: SoundEvent.Id
) -> void:
	if not is_muted:
		StartSpellFx._play_strike_sounds(impacts, cast_event, hit_event, crit_event)


static func _play_strike_sounds(
	impacts: Array[SpellImpact],
	cast_event: SoundEvent.Id,
	hit_event: SoundEvent.Id,
	crit_event: SoundEvent.Id
) -> void:
	AudioService.play(cast_event)
	if impacts.is_empty():
		return
	for impact in impacts:
		if impact.damage_roll.is_crit:
			AudioService.play(crit_event)
			return
	AudioService.play(hit_event)


## Ein weicher runder Fleck (weiß in der Mitte, durchsichtig am Rand) für Glühen, Partikel und
## Licht.
static func glow_texture() -> GradientTexture2D:
	if _glow_texture != null:
		return _glow_texture
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	_glow_texture = GradientTexture2D.new()
	_glow_texture.gradient = gradient
	_glow_texture.fill = GradientTexture2D.FILL_RADIAL
	_glow_texture.fill_from = Vector2(0.5, 0.5)
	_glow_texture.fill_to = Vector2(0.5, 0.0)
	_glow_texture.width = GLOW_TEXTURE_SIZE_PX
	_glow_texture.height = GLOW_TEXTURE_SIZE_PX
	return _glow_texture


## Eine kleine weiße Textur für Vielecke mit Shader: Ohne Textur bekommt ein `Polygon2D` im
## Kompatibilitäts-Renderer kein UV (die Shader der Formen brauchen es). Ihre UV werden mit
## `WHITE_TEXTURE_SIZE_PX` multipliziert.
static func white_texture() -> GradientTexture2D:
	if _white_texture != null:
		return _white_texture
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color.WHITE)
	_white_texture = GradientTexture2D.new()
	_white_texture.gradient = gradient
	_white_texture.width = WHITE_TEXTURE_SIZE_PX
	_white_texture.height = WHITE_TEXTURE_SIZE_PX
	return _white_texture


## Ein kurzes Licht mit diesem Radius und dieser Farbe, ausgeschaltet.
static func build_light(radius_px: float, color: Color) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = glow_texture()
	light.texture_scale = radius_px * 2.0 / GLOW_TEXTURE_SIZE_PX
	light.color = color
	light.enabled = false
	return light


## Zeichnet einen weichen Fleck (`glow_texture`) mit diesem Radius und dieser Farbe.
static func draw_glow(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	if radius <= 0.0 or color.a <= 0.0:
		return
	var size := Vector2(radius, radius) * 2.0
	canvas.draw_texture_rect(glow_texture(), Rect2(center - size / 2.0, size), false, color)
