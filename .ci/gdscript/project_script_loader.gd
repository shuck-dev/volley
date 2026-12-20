extends SceneTree


func _init() -> void:
	await process_frame
	_run()


func _run() -> void:
	var failures: Array[String] = []

	for script_path: String in _find_scripts("res://scripts"):
		var script: GDScript = load(script_path) as GDScript

		if script == null or not script.can_instantiate():
			failures.append(script_path)

	for script_path: String in failures:
		print("SCRIPT WARNING CHECK FAILED: ", script_path)

	quit(1 if not failures.is_empty() else 0)


func _find_scripts(directory: String) -> Array[String]:
	var results: Array[String] = []

	for file_name: String in DirAccess.get_files_at(directory):
		if file_name.get_extension() == "gd":
			results.append(directory.path_join(file_name))

	for subdirectory: String in DirAccess.get_directories_at(directory):
		results.append_array(_find_scripts(directory.path_join(subdirectory)))

	return results
