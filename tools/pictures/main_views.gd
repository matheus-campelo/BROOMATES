extends PictureShots
## The menu and the home pad: the example to copy, and the two views most changes touch.

const MENU: PackedScene = preload("res://scenes/main/main_menu.tscn")
const WORLD: PackedScene = preload("res://scenes/main/online_world.tscn")


func take() -> void:
	var menu: Node = MENU.instantiate()
	tree.root.add_child(menu)
	tree.current_scene = menu
	await save("menu")
	menu.free()

	var net: NetworkManagerNode = tree.root.get_node(^"NetworkManager")
	net.start_local_training()
	net.local_training = false
	var world: Node3D = WORLD.instantiate()
	tree.root.add_child(world)
	tree.current_scene = world
	await save("home_pad")
	world.free()
	net.leave_room()
