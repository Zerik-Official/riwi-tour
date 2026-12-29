## Reception counter of the RIWI hall, whose backlit [code]</Riwi>[/code] logo can be switched on and off.
##
## The logo is every mesh of the counter whose name holds [code]Logo[/code]; their materials are copied on ready so
## switching one counter does not touch the shared imported materials.
class_name ReceptionDesk
extends Node3D

## Whether the logo glows.
@export var logo_lit: bool = true:
	set(value):
		logo_lit = value
		_apply()

var _logo_materials: Array[StandardMaterial3D] = []


func _ready() -> void:
	for mesh: Node in find_children("*Logo*", "MeshInstance3D", true, false):
		_own_materials(mesh as MeshInstance3D)
	_apply()


## Switches the logo to the other state.
func toggle_logo() -> void:
	logo_lit = not logo_lit


## Materials of the logo, one per surface, after [method Node._ready].
func logo_materials() -> Array[StandardMaterial3D]:
	return _logo_materials


func _own_materials(mesh: MeshInstance3D) -> void:
	for surface: int in mesh.get_surface_override_material_count():
		var material: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
		if material == null:
			continue
		var copy: StandardMaterial3D = material.duplicate() as StandardMaterial3D
		mesh.set_surface_override_material(surface, copy)
		_logo_materials.append(copy)


func _apply() -> void:
	for material: StandardMaterial3D in _logo_materials:
		material.emission_enabled = logo_lit
