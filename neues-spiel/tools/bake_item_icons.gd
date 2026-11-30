extends SceneTree
## Backt die Item-Bilder: zeichnet jedes Bild des `ItemArtCatalog` (tools/item_art/) in einen
## SubViewport mit durchsichtigem Hintergrund und speichert es als PNG. Läuft OHNE `--headless`
## (ein Fenster öffnet sich kurz, ohne Fenster gibt es kein Bild):
##
##   godot --path . -s res://tools/bake_item_icons.gd [-- <zielordner>]
##
##   <zielordner>   Standard: res://assets/items/equipment. Ein anderer Ordner (z. B. im
##                  Temp-Verzeichnis) dient zum Ansehen, ohne das Repository anzufassen.
##
## Jedes Bild heißt <item_id>.png und ist Breite und Höhe der Form mal 88 px groß (doppelte
## Zellgröße; ein 2x3-Teil ist 176x264 px). Gezeichnet wird vierfach vergrößert und danach
## verkleinert, weil der Compatibility-Renderer kein 2D-MSAA hat.
##
## Nach dem Backen prüft das Skript jedes Bild und endet bei einem Befund mit Exit-Code 1:
## - In leeren Zellen der Form (".") sind mindestens 98 % der Pixel ganz durchsichtig.
## - Die äußerste Pixelreihe ist rundum durchsichtig (nichts ist abgeschnitten).
## - Keine Form wurde beim Zeichnen ausgelassen.
##
## Neue PNGs brauchen danach einen Import (`godot --headless --path . --import`), der die
## .import-Dateien anlegt.

const TARGET_DIRECTORY: String = "res://assets/items/equipment"
const CELL_SIZE_PX: int = 88
## So oft wird das groß gezeichnete Bild halbiert (2 = vierfach gezeichnet).
const SUPERSAMPLING_HALVINGS: int = 2
const FRAMES_TO_WAIT: int = 2
const MIN_TRANSPARENT_SHARE_IN_EMPTY_CELLS: float = 0.98

var _problems: Array[String] = []


func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	var target_directory := TARGET_DIRECTORY
	if arguments.size() > 0:
		target_directory = arguments[0].replace("\\", "/").trim_suffix("/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target_directory))

	await process_frame
	var entries := ItemArtCatalog.get_entries()
	for entry in entries:
		var image := await _bake(entry)
		_check(entry, image)
		var save_error := image.save_png("%s/%s.png" % [target_directory, entry.item_id])
		if save_error != OK:
			_problems.append(
				"%s: nicht gespeichert (%s)" % [entry.item_id, error_string(save_error)]
			)

	if not _problems.is_empty():
		for problem in _problems:
			printerr("FEHLER: %s" % problem)
		quit(1)
		return
	print("%d Bilder nach %s" % [entries.size(), target_directory])
	quit(0)


func _bake(entry: ItemArtEntry) -> Image:
	var oversize := 1 << SUPERSAMPLING_HALVINGS
	var cell_count := Vector2i(entry.get_column_count(), entry.get_row_count())
	var viewport := SubViewport.new()
	viewport.size = cell_count * CELL_SIZE_PX * oversize
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var canvas := ItemArtCanvas.new()
	canvas.entry = entry
	canvas.pixels_per_cell = float(CELL_SIZE_PX * oversize)
	viewport.add_child(canvas)
	root.add_child(viewport)
	for frame in FRAMES_TO_WAIT:
		await process_frame
	await RenderingServer.frame_post_draw

	var image := viewport.get_texture().get_image()
	if canvas.skipped_shape_count > 0:
		_problems.append(
			(
				"%s: %d Form(en) nicht gezeichnet (Umriss schneidet sich selbst?)"
				% [entry.item_id, canvas.skipped_shape_count]
			)
		)
	viewport.queue_free()
	image.convert(Image.FORMAT_RGBA8)
	for halving in SUPERSAMPLING_HALVINGS:
		image.shrink_x2()
	return _to_straight_alpha(image)


## Ein durchsichtiger Viewport liefert vormultiplizierte Farben (Farbe mal Deckkraft). Ein PNG
## braucht die Farbe unabhängig von der Deckkraft, sonst bekommen weiche Kanten dunkle Säume.
func _to_straight_alpha(image: Image) -> Image:
	var bytes := image.get_data()
	for offset in range(0, bytes.size(), 4):
		var alpha := bytes[offset + 3]
		if alpha == 0:
			bytes[offset] = 0
			bytes[offset + 1] = 0
			bytes[offset + 2] = 0
		elif alpha < 255:
			for channel in 3:
				bytes[offset + channel] = mini(255, roundi(bytes[offset + channel] * 255.0 / alpha))
	return Image.create_from_data(
		image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, bytes
	)


func _check(entry: ItemArtEntry, image: Image) -> void:
	var expected_size := Vector2i(entry.get_column_count(), entry.get_row_count()) * CELL_SIZE_PX
	if image.get_size() != expected_size:
		_problems.append(
			"%s: Bild ist %s statt %s" % [entry.item_id, image.get_size(), expected_size]
		)
		return
	if not _is_border_transparent(image):
		_problems.append("%s: Die Zeichnung reicht bis an den Bildrand" % entry.item_id)
	for row in entry.get_row_count():
		for column in entry.get_column_count():
			if entry.is_cell_filled(column, row):
				continue
			var share := _transparent_share(image, column, row)
			if share < MIN_TRANSPARENT_SHARE_IN_EMPTY_CELLS:
				_problems.append(
					(
						"%s: leere Zelle (%d, %d) ist nur zu %.1f %% durchsichtig"
						% [entry.item_id, column, row, share * 100.0]
					)
				)


func _is_border_transparent(image: Image) -> bool:
	var last_x := image.get_width() - 1
	var last_y := image.get_height() - 1
	for x in image.get_width():
		if image.get_pixel(x, 0).a8 > 0 or image.get_pixel(x, last_y).a8 > 0:
			return false
	for y in image.get_height():
		if image.get_pixel(0, y).a8 > 0 or image.get_pixel(last_x, y).a8 > 0:
			return false
	return true


## Anteil der ganz durchsichtigen Pixel (Deckkraft 0) in einer Zelle der Form.
func _transparent_share(image: Image, column: int, row: int) -> float:
	var transparent_count := 0
	for y in range(row * CELL_SIZE_PX, (row + 1) * CELL_SIZE_PX):
		for x in range(column * CELL_SIZE_PX, (column + 1) * CELL_SIZE_PX):
			if image.get_pixel(x, y).a8 == 0:
				transparent_count += 1
	return float(transparent_count) / (CELL_SIZE_PX * CELL_SIZE_PX)
