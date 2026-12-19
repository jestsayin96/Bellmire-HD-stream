extends RefCounted
## The look, and the switch that turns it down (19 Dec). High: soft two-split sun shadows at 2048,
## a cool rim light from the far side so people and monsters stand off the ground, and a light
## colour grade. Low: the plain look the game had. Chosen in the M panel.

static func apply(town: Node, high: bool) -> void:
	var sun: DirectionalLight3D = null
	var env: Environment = null
	for c in town.get_children():
		if c is DirectionalLight3D and sun == null and c.name != "RimLight":
			sun = c
		elif c is WorldEnvironment:
			env = (c as WorldEnvironment).environment
	if sun != null:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if high else DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 110.0 if high else 80.0
		sun.directional_shadow_split_1 = 0.22
		sun.directional_shadow_blend_splits = high
		sun.shadow_blur = 1.3 if high else 0.6
		sun.shadow_opacity = 0.92 if high else 1.0
	RenderingServer.directional_shadow_atlas_set_size(2048 if high else 1024, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_LOW if high else RenderingServer.SHADOW_QUALITY_HARD)
	var rim := town.get_node_or_null("RimLight") as DirectionalLight3D
	if rim == null:
		rim = DirectionalLight3D.new()
		rim.name = "RimLight"
		rim.rotation = Vector3(deg_to_rad(-22.0), deg_to_rad(38.0 + 180.0), 0.0)
		rim.light_color = Color(0.62, 0.74, 1.0)
		rim.light_energy = 0.22
		rim.light_specular = 0.0      # specular turned double-sided leaves white
		rim.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		town.add_child(rim)
	rim.visible = high
	if env != null:
		env.adjustment_enabled = high
		env.adjustment_saturation = 1.14
		env.adjustment_contrast = 1.07
