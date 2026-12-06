extends GutTest

const SCRIPTS_ROOT := "res://scripts"


## Loading every script compiles it, so the project's warning levels gate scripts no test reaches.
func test_every_script_compiles() -> void:
	var script_paths := _find_scripts(SCRIPTS_ROOT)

	assert_gt(script_paths.size(), 0, "expected scripts under %s" % SCRIPTS_ROOT)

	var failures: Array[String] = []

	for script_path in script_paths:
		var script := load(script_path) as GDScript

		if script == null:
			failures.append(script_path)

	assert_eq(failures, [] as Array[String], "scripts that failed to compile")


func _find_scripts(directory: String) -> Array[String]:
	var results: Array[String] = []

	for file_name in DirAccess.get_files_at(directory):
		if file_name.get_extension() == "gd":
			results.append(directory.path_join(file_name))

	for subdirectory in DirAccess.get_directories_at(directory):
		results.append_array(_find_scripts(directory.path_join(subdirectory)))

	return results
