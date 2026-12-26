extends RefCounted
## A rim is bound to the displayed Texture2D, never to the previous animation's frame metadata.
## Pre-made masks are used when correctly sized; new poses get one-pixel silhouette masks on demand.
const DEPTH_EPS := 0.002

static func frame_name(body: Texture2D) -> String:
	if body == null:
		return ""
	# File-backed textures are authoritative. Dynamically desaturated pedestrian textures
	# carry their own immutable source id, not a mutable frame name on the Sprite3D.
	var path := body.resource_path
	if path.begins_with("res://assets/") and path.ends_with(".png"):
		return path.get_file().trim_suffix(".png")
	return String(body.get_meta("rim_source_frame", ""))

static func mask_pair(body: Texture2D, cache: Dictionary) -> Array:
	if body == null:
		return [null, null]
	var key := body.get_instance_id()
	if cache.has(key):
		return cache[key]
	var name := frame_name(body)
	var masks: Array = []
	if not name.is_empty():
		for side in ["l", "r"]:
			var path := "res://assets/" + name + "-rim" + String(side) + ".png"
			var mask: Texture2D = null
			if ResourceLoader.exists(path):
				mask = load(path) as Texture2D
			if mask == null or mask.get_size() != body.get_size():
				masks.clear()
				break
			masks.append(mask)
	if masks.size() != 2:
		# Safe fallback for e.g. C3's 32 left/right injury and prosthesis poses.
		# Build only once per displayed texture, using the same outside-row algorithm as gen_char_rim.py.
		var image := body.get_image()
		if image == null or image.is_empty():
			masks = [null, null]
		else:
			if image.is_compressed():
				image = image.duplicate()
				if image.decompress() != OK:
					cache[key] = [null, null]
					return cache[key]
			var w := image.get_width()
			var h := image.get_height()
			var left := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
			var right := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
			left.fill(Color.TRANSPARENT)
			right.fill(Color.TRANSPARENT)
			for y in h:
				for x in w:
					if image.get_pixel(x, y).a > 10.0 / 255.0:
						left.set_pixel(x, y, Color.WHITE)
						break
				for x in range(w - 1, -1, -1):
					if image.get_pixel(x, y).a > 10.0 / 255.0:
						right.set_pixel(x, y, Color.WHITE)
						break
			masks = [ImageTexture.create_from_image(left), ImageTexture.create_from_image(right)]
	cache[key] = masks
	return masks

static func copy_geometry(body: Sprite3D, rim: Sprite3D) -> void:
	# Both are siblings. Match the body basis (including guest sit/stretch/lean and battle dodge),
	# plus only enough depth separation to avoid z-fighting. Old 0.02m separation was a full pixel
	# for some frames and created perspective parallax.
	rim.transform = body.transform
	rim.position += body.basis.z.normalized() * DEPTH_EPS
	rim.pixel_size = body.pixel_size
	rim.offset = body.offset
	rim.centered = body.centered
	rim.flip_h = body.flip_h
	rim.flip_v = body.flip_v
	rim.axis = body.axis
	rim.billboard = body.billboard
	rim.layers = body.layers
	rim.render_priority = body.render_priority
