## Checks how the loading screen of the Android app tells apart the materials that need a pipeline of their own.
@tool
extends McpTestSuite


func suite_name() -> String:
	return "render_warmup"


func test_the_values_of_a_material_do_not_make_a_new_kind() -> void:
	var red: StandardMaterial3D = StandardMaterial3D.new()
	red.albedo_color = Color.RED
	red.roughness = 0.2
	assert_eq(RenderWarmup.kind_of(red), RenderWarmup.kind_of(StandardMaterial3D.new()))


func test_an_option_or_a_texture_makes_a_new_kind() -> void:
	var plain: String = RenderWarmup.kind_of(StandardMaterial3D.new())
	var glass: StandardMaterial3D = StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var textured: StandardMaterial3D = StandardMaterial3D.new()
	textured.albedo_texture = PlaceholderTexture2D.new()
	assert_ne(RenderWarmup.kind_of(glass), plain)
	assert_ne(RenderWarmup.kind_of(textured), plain)


func test_the_materials_of_one_shader_are_one_kind() -> void:
	var shader: Shader = Shader.new()
	shader.code = "shader_type spatial;"
	var first: ShaderMaterial = ShaderMaterial.new()
	first.shader = shader
	var second: ShaderMaterial = ShaderMaterial.new()
	second.shader = shader
	assert_eq(RenderWarmup.kind_of(first), RenderWarmup.kind_of(second))


func test_the_frame_pacing_of_android_is_off() -> void:
	var project: ConfigFile = ConfigFile.new()
	assert_eq(project.load("res://project.godot"), OK)
	assert_eq(project.get_value("display", "window/frame_pacing/android/enable_frame_pacing", true), false)
