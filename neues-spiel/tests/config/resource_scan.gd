class_name ResourceScan
extends RefCounted
## Test-Hilfe für Regel 8: findet alle .tres-Dateien einer Resource-Klasse. Ein Config-Test lädt
## damit jede Datei der Klasse und ruft `validate()` auf, auch neu hinzukommende.


## Lädt alle .tres unter `directory_path` (rekursiv), deren Skript `resource_script` ist.
static func load_all_of_class(directory_path: String, resource_script: Script) -> Array[Resource]:
	var found_resources: Array[Resource] = []
	for resource_path in _list_tres_files(directory_path):
		var loaded_resource := load(resource_path) as Resource
		if loaded_resource != null and loaded_resource.get_script() == resource_script:
			found_resources.append(loaded_resource)
	return found_resources


static func _list_tres_files(directory_path: String) -> Array[String]:
	var tres_paths: Array[String] = []
	var directory := DirAccess.open(directory_path)
	if directory == null:
		return tres_paths

	for subdirectory_name in directory.get_directories():
		tres_paths.append_array(_list_tres_files(directory_path.path_join(subdirectory_name)))
	for file_name in directory.get_files():
		if file_name.ends_with(".tres"):
			tres_paths.append(directory_path.path_join(file_name))
	return tres_paths
