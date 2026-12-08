## Finds catalog art by name when it is shown, so loading the catalog's data never loads its pictures.

class_name CatalogArt
extends RefCounted

const ART_DIR: String = "res://assets/ui/catalog/"


## The texture named `art_name`, its drawn version before its temporary one, or null when it has none.
static func texture_for(art_name: String) -> Texture2D:
	for path: String in [ART_DIR + art_name + ".png", ART_DIR + art_name + ".tmp.png"]:
		if ResourceLoader.exists(path):
			return load(path)

	return null
