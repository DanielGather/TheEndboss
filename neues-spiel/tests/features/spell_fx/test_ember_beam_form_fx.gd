extends GutTest

# Neu (PRD Talentbäume der Zauber 8, Etappe 13a): die Optik der drei Glutstrahl-Formen. Prisma:
# Nebenstrahlen vom Ziel aus, jeder mit seiner eigenen Hitze (Spektrum: in den Farben der Elemente)
# und ein kreisender Kristall am Ziel. Schweißbrenner: ein Flammenkegel statt einer Linie je Gegner.
# Leuchtfeuer: Strahlen von der Figur aus mit einer Leuchtspur dahinter (Gegenlicht: zwei, nicht
# eine Linie quer durch die Figur).

const CONFIG_PATH: String = "res://src/config/dungeon/ember_beam_config.tres"
const ORIGIN: Vector2 = Vector2(500, 500)

var _config: EmberBeamConfig
var _view: EmberBeamView


func before_all() -> void:
	_config = load(CONFIG_PATH) as EmberBeamConfig


func before_each() -> void:
	_view = EmberBeamView.create(_config)
	_view.is_muted = true
	add_child_autofree(_view)


func _picture(form: EmberBeamTalents.Form) -> EmberBeamPicture:
	var picture := EmberBeamPicture.new()
	picture.form = form
	return picture


func test_the_prism_draws_its_side_beams_with_their_own_heat() -> void:
	var picture := _picture(EmberBeamTalents.Form.PRISM)
	picture.prism_ends = PackedVector2Array([ORIGIN + Vector2(160, 30), ORIGIN + Vector2(160, -30)])
	picture.prism_heat = PackedFloat32Array([1.0, 0.0])
	picture.prism_elements = [Element.Kind.NONE, Element.Kind.NONE] as Array[Element.Kind]
	var ends := PackedVector2Array([ORIGIN + Vector2(150, 0)])
	ends.append_array(picture.prism_ends)

	_view.show_beam(ORIGIN, ends, 0.0, picture)

	assert_eq(_view.get_split_count(), 2)
	assert_eq(_view.get_split_color(0), _config.look.hot_color, "das heiße Nebenziel")
	assert_eq(_view.get_split_color(1), _config.look.cold_color, "das kalte Nebenziel")
	assert_true(_view.get_form_fx().is_prism_shown())


func test_spectrum_beams_take_the_colors_of_their_elements() -> void:
	var elements := (load("res://src/config/game_content.tres") as GameContent).element_config
	var picture := _picture(EmberBeamTalents.Form.PRISM)
	picture.prism_ends = PackedVector2Array([ORIGIN + Vector2(160, 30), ORIGIN + Vector2(160, -30)])
	picture.prism_heat = PackedFloat32Array([0.0, 0.0])
	picture.prism_elements = [Element.Kind.FROST, Element.Kind.LIGHTNING] as Array[Element.Kind]
	var ends := PackedVector2Array([ORIGIN + Vector2(150, 0)])
	ends.append_array(picture.prism_ends)
	_view.elements = elements

	_view.show_beam(ORIGIN, ends, 0.0, picture)

	var frost := elements.get_element(Element.Kind.FROST).look.condition_color
	var lightning := elements.get_element(Element.Kind.LIGHTNING).look.condition_color
	assert_eq(_view.get_split_color(0).to_html(false), frost.to_html(false))
	assert_eq(_view.get_split_color(1).to_html(false), lightning.to_html(false))


func test_the_welding_torch_shows_a_cone_instead_of_lines() -> void:
	var picture := _picture(EmberBeamTalents.Form.WELDING_TORCH)
	picture.cone_deg = 30.0
	picture.range_px = 190.0
	picture.cone_ends = PackedVector2Array([ORIGIN + Vector2(120, 20), ORIGIN + Vector2(130, -20)])
	var ends := PackedVector2Array([ORIGIN + Vector2(150, 0)])
	ends.append_array(picture.cone_ends)

	_view.show_beam(ORIGIN, ends, 0.5, picture)

	assert_eq(_view.get_split_count(), 0, "keine Linie je Gegner im Kegel")
	assert_true(_view.get_form_fx().is_cone_shown())
	var cone := _view.get_form_fx().get_cone_polygon()
	assert_almost_eq(cone[0].distance_to(ORIGIN), 0.0, 0.01)
	var far := 0.0
	for point in cone:
		far = maxf(far, point.distance_to(ORIGIN))
	assert_almost_eq(far, 190.0, 0.5)


func test_beacon_beams_start_at_the_figure() -> void:
	var picture := _picture(EmberBeamTalents.Form.BEACON)
	picture.beacon_origin = ORIGIN
	picture.range_px = 380.0
	picture.beacon_angles = PackedFloat32Array([0.0, PI])
	var ends := PackedVector2Array([ORIGIN + Vector2(380, 0), ORIGIN + Vector2(-380, 0)])

	_view.show_beam(ORIGIN + Vector2(10, -20), ends, 0.0, picture)

	var lines := _view.get_shown_core_lines()
	assert_eq(lines.size(), 2)
	for line in lines:
		assert_eq(line[0], ORIGIN, "von der Figur aus")
	assert_eq(lines[1][1], ORIGIN + Vector2(-380, 0))
	assert_eq(_view.get_form_fx().get_trail_count(), 2)


func test_without_picture_the_beam_looks_as_before() -> void:
	_view.show_beam(ORIGIN, PackedVector2Array([ORIGIN + Vector2(150, 0)]), 0.0)

	assert_eq(_view.get_shown_core_lines().size(), 1)
	assert_false(_view.get_form_fx().is_cone_shown())
	assert_false(_view.get_form_fx().is_prism_shown())
	assert_eq(_view.get_form_fx().get_trail_count(), 0)


func test_a_muted_beam_plays_no_sound() -> void:
	AudioTestHelper.install_probe([SoundEvent.Id.EMBER_BEAM_IGNITE] as Array[SoundEvent.Id])

	_view.show_beam(ORIGIN, PackedVector2Array([ORIGIN + Vector2(150, 0)]), 0.0)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.EMBER_BEAM_IGNITE), 0)
	AudioTestHelper.restore()
