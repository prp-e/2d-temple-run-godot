extends SceneTree

const SOURCE := "res://art_source/"
const OUTPUT := "res://assets/ember/"

func _initialize() -> void:
	var explorer := Image.load_from_file(SOURCE + "explorer.png")
