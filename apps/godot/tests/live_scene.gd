## Instantiates scenes inside the editor with their scripts running. There the nodes of a scene only get a placeholder of
## any script that is not a tool, while a node made straight from the script runs it.
@tool
extends RefCounted


## Returns an instance of the scene at [param path] whose scripts run.
static func instantiate(path: String) -> Node:
	return _awake((load(path) as PackedScene).instantiate())


static func _awake(node: Node) -> Node:
	for child: Node in node.get_children():
		_awake(child)
	var script: GDScript = node.get_script() as GDScript
	if script == null or script.is_tool():
		return node
	var live: Node = script.new()
	for property: Dictionary in node.get_property_list():
		if property["usage"] & PROPERTY_USAGE_STORAGE and property["name"] != "script":
			live.set(property["name"], node.get(property["name"]))
	var place: int = node.get_index() if node.get_parent() != null else -1
	var parent: Node = node.get_parent()
	for child: Node in node.get_children():
		node.remove_child(child)
		child.owner = null
		live.add_child(child)
	if parent != null:
		parent.remove_child(node)
		parent.add_child(live)
		parent.move_child(live, place)
	live.name = node.name
	node.free()
	return live
