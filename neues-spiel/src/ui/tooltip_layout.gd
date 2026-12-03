class_name TooltipLayout
extends RefCounted
## Ordnet den Inhalt eines eigenen Tooltips an, bevor Godot ihn misst (Fehler 01.12.). Godot legt
## den Inhalt in ein Popup und nimmt dessen Mindestgröße, bevor die Container ihre Kinder angeordnet
## haben; ein umbrechendes Label hat dann noch keine Breite, bricht nach jedem Wort um und macht das
## Popup bildschirmhoch (es schrumpft danach nicht wieder). `settle` gibt dem Inhalt die Breite, die
## er ohnehin braucht, und ordnet ihn darin an.


## Ordnet `root` in seiner Mindestbreite an und hält dann jede umbrechende Zeile in ihrer Breite
## fest, sodass sie ihre echte Höhe meldet, auch wenn das Popup selbst noch einmal anordnet.
## Aufrufen, solange der Inhalt gefüllt an einer sichtbaren Stelle im Baum hängt (in einem
## versteckten Fenster ordnen Container nicht an).
static func settle(root: Control) -> void:
	var width := root.get_combined_minimum_size().x
	for pass_index in 2:
		root.size = Vector2(width, root.get_combined_minimum_size().y)
		_sort(root)
	for node in root.find_children("*", "Label", true, false):
		var line_label := node as Label
		if line_label.autowrap_mode != TextServer.AUTOWRAP_OFF:
			line_label.custom_minimum_size.x = line_label.size.x
			line_label.update_minimum_size()


## Ordnet von oben nach unten an und meldet danach die neuen Mindestgrößen von unten nach oben.
static func _sort(control: Control) -> void:
	if control is Container:
		control.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for child in control.get_children():
		if child is Control:
			_sort(child as Control)
	control.update_minimum_size()
