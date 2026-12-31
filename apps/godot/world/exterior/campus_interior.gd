## Both floors of the campus. The light of its rooms is baked into the walls, the floors and the ceilings by
## [code]BakedLight[/code], so the lamps of [code]Lights[/code] only have to reach what is not in the bake: the furniture,
## the doors, the blinds and the small fixtures, which [method RoomLighting.receive] marks for them. Nothing else, in
## particular the street outside, pays for those lamps.
##
## The sun still lights these rooms where it comes in by the entrance and the passage of the plaza. A solid copy of the
## walls and the roof, never drawn, keeps it out everywhere else.
##
## The baked light has no probes, so the engine gives it an empty box at the origin of the campus and would switch it off
## whenever that point of the street is out of view; it is kept out of the culling instead.
class_name CampusInterior
extends Node3D

const _LIT_BY_LAMPS: Array[NodePath] = [^"Props", ^"Doors", ^"Blinds", ^"Elevator", ^"SoftwareFactory/Fixtures", ^"UpperFloor"]

const _BAKED_LIGHT: NodePath = ^"BakedLight"
const _SUN_BLOCKER: NodePath = ^"Model/CampusInteriorBlocker"


func _ready() -> void:
	if has_node(_BAKED_LIGHT):
		RenderingServer.instance_set_ignore_culling((get_node(_BAKED_LIGHT) as VisualInstance3D).get_instance(), true)
	if has_node(_SUN_BLOCKER):
		(get_node(_SUN_BLOCKER) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for path: NodePath in _LIT_BY_LAMPS:
		if has_node(path):
			RoomLighting.receive(get_node(path))
	RoomLighting.mark_indoors(self)
