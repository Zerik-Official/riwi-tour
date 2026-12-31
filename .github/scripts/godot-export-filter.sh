# Sets export_exclude_filter, the files that no exported build carries: the godot_ai editor addon, the tests and the
# models that only the Blender scripts read. The game draws the lighter ones they make from them, in props/packed.
# It is sourced by the export scripts.
model_sources="world/sede/models/software_factory.glb,world/sede/props/light/*"
for name in bin chair city_hall_banner city_hall_totem desk fan keyboard monitor mouse remote riwi_totem short_table \
	tower tower_fan_led tv whiteboard; do
	model_sources+=",world/sede/props/$name.glb"
done
model_sources+=",world/sede/props/city_hall_banner_CityHall.png,world/sede/props/city_hall_totem_CityHall.png"
export_exclude_filter="addons/godot_ai/*,tests/*,${model_sources}"
