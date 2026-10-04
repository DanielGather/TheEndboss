class_name PlaceholderPanel
extends VBoxContainer
## Der Platzhalter eines Features der Navigation, das noch kein eigenes Panel hat: Er nennt das
## Feature und sagt, dass es später kommt.

var _feature_label: String = ""

@onready var _titled_panel: TitledPanel = %TitledPanel


func _ready() -> void:
	_titled_panel.title = _feature_label


## Zeigt den Platzhalter für dieses Feature (seine Beschriftung aus der Navigation). Auch vor dem
## Einhängen in den Baum aufrufbar.
func show_feature(feature_label: String) -> void:
	_feature_label = feature_label
	if is_node_ready():
		_titled_panel.title = feature_label
