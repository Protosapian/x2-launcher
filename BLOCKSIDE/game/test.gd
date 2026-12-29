extends SceneTree
func _initialize() -> void:
	root.set_meta("skip_menu", true)
	if OS.get_environment("NW") != "": root.set_meta("nowarm", true)
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	root.add_child(load("res://test_node.gd").new())
