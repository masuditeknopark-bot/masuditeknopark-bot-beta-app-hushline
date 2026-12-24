extends RefCounted

# Bake static direct light on the flat ground once. Dynamic objects still use
# the real lamps. Shadowed lights remain entirely dynamic.
static func bake(arena: Node3D, ground: MeshInstance3D, extent: Vector2):
	var image := Image.create(int(extent.x),int(extent.y),false,Image.FORMAT_RGB8)
	image.fill(Color.BLACK)
	ground.layers = 2
	for child in arena.get_children():
		var light := child as OmniLight3D
		if not light or light.shadow_enabled:
			continue
		light.light_cull_mask &= ~2
		var radius := light.omni_range
		var center := Vector2(light.position.x, light.position.z) + extent*.5
		var tint := light.light_color * light.light_energy
		var height := light.position.y
		for y in range(maxi(0,floori(center.y-radius)),mini(image.get_height(),ceili(center.y+radius))):
			for x in range(maxi(0,floori(center.x-radius)),mini(image.get_width(),ceili(center.x+radius))):
				var distance := sqrt(Vector2(x+.5,y+.5).distance_squared_to(center)+height*height)
				if distance >= radius: continue
				var falloff := 1.0-pow(distance/radius,4)
				var contribution := height*falloff*falloff/maxf(distance*distance*distance,.1)
				image.set_pixel(x,y,image.get_pixel(x,y)+tint*contribution)
	image.generate_mipmaps()
	ground.material_override.set_shader_parameter("lamp_map",ImageTexture.create_from_image(image))
	ground.material_override.set_shader_parameter("extent",extent)
