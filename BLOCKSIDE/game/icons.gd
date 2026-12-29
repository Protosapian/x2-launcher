extends SceneTree
func _initialize() -> void:
	root.set_meta("skip_menu", true)
	root.add_child(load("res://icon_node.gd").new())
