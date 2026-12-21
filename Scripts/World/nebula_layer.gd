
extends Node2D

@export_group("Universe")
@export var universe_seed: int = 123456

@export_group("Nebula")
@export var texture_size: int = 512
@export var cloud_opacity: float = 0.55
@export var world_scale: float = 0.00045
@export var threshold: float = 0.48
@export var contrast: float = 0.85

@export_group("Colors")
@export var far_color: Color = Color(0.10, 0.16, 0.55)
@export var mid_color: Color = Color(0.35, 0.12, 0.65)
@export var near_color: Color = Color(0.08, 0.48, 0.65)

@export_group("Infinite Rendering")
@export var tile_world_size: float = 4096.0
@export var render_radius: int = 2

var nebula_textures: Array[Texture2D] = []
var current_tile: Vector2i = Vector2i(999999, 999999)


func _ready() -> void:
	generate_nebula_textures()
	update_camera_tile()
	queue_redraw()


func _process(_delta: float) -> void:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera == null:
		return

	var new_tile := Vector2i(
		floori(camera.global_position.x / tile_world_size),
		floori(camera.global_position.y / tile_world_size)
	)

	if new_tile != current_tile:
		current_tile = new_tile
		queue_redraw()


func update_camera_tile() -> void:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera != null:
		current_tile = Vector2i(
			floori(camera.global_position.x / tile_world_size),
			floori(camera.global_position.y / tile_world_size)
		)
	else:
		current_tile = Vector2i.ZERO


func generate_nebula_textures() -> void:
	nebula_textures.clear()

	var frequencies: Array[float] = [0.004, 0.009, 0.018]
	var colors: Array[Color] = [far_color, mid_color, near_color]
	var opacities: Array[float] = [0.48, 0.35, 0.22]

	for layer: int in range(3):
		var noise := FastNoiseLite.new()
		noise.seed = universe_seed + layer * 100
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
		noise.frequency = frequencies[layer]
		noise.fractal_type = FastNoiseLite.FRACTAL_FBM
		noise.fractal_octaves = 4
		noise.fractal_gain = 0.5
		noise.fractal_lacunarity = 2.0

		var image := Image.create(
			texture_size,
			texture_size,
			false,
			Image.FORMAT_RGBA8
		)

		for y: int in range(texture_size):
			for x: int in range(texture_size):
				var sample := noise.get_noise_2d(
					float(x) * 8.0,
					float(y) * 8.0
				)

				var value := clampf(
					(sample - threshold) / contrast,
					0.0,
					1.0
				)

				value = smoothstep(0.0, 1.0, value)

				var color := colors[layer]
				color.a = value * opacities[layer] * cloud_opacity

				image.set_pixel(x, y, color)

		nebula_textures.append(ImageTexture.create_from_image(image))


func _draw() -> void:
	if nebula_textures.size() != 3:
		return

	for y: int in range(
		current_tile.y - render_radius,
		current_tile.y + render_radius + 1
	):
		for x: int in range(
			current_tile.x - render_radius,
			current_tile.x + render_radius + 1
		):
			var tile_position := Vector2(
				float(x) * tile_world_size,
				float(y) * tile_world_size
			)

			var rect := Rect2(
				to_local(tile_position),
				Vector2(tile_world_size, tile_world_size)
			)

			draw_texture_rect(nebula_textures[0], rect, false)
			draw_texture_rect(nebula_textures[1], rect, false)
			draw_texture_rect(nebula_textures[2], rect, false)
