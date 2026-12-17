extends Resource

@export var constellations: Array[Resource] = []
@export var items: Array[Upgrade] = []
@export var chapters: Array[Resource] = []
@export var title := "Aprendizaje"

func all_items() -> Array[Upgrade]:
	var result := items.duplicate()
	for chapter in chapters:
		result.append_array(chapter.items)
	return result
