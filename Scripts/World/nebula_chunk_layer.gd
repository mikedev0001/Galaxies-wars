extends Node

extends Node2D

# GALACTIC FRONTIER
# INFINITE PROCEDURAL NEBULA LAYER

@export_group("Camera")
@export var camera: Camera2D
@export_range(0.0, 1.0) var parallax_factor: float = 0.1

@export_group("Generation")
@export var universe_seed: int = 123456
@export var chunk_size: float = 2048.0
@export_range(64, 256, 32) var texture_resolution: int = 128
@export_range(1, 3, 1) var load_radius: int = 1

@export_group("Noise")
@export var noise_frequency: float = 0.0015
@export_range(0.0, 1.0) var cloud_threshold: float = 0.64
@export_range(0.5, 3.0) var cloud_contrast: float = 1.5
@export_range(0.0, 1.0) var cloud_opacity: float = 0.5

@export_group("Colors")
@export var color_a: Color = Color("#142D75")
@export var color_b: Color = Color("#58266F")
@export var color_c: Color = Color("#176B83")

var noise: FastNoiseLite
var warp_noise: FastNoiseLite
var loaded_chunks: Dictionary = {}
var last_center: Vector2i = Vector2i(999999, 999999)


func _ready() -> void:
    noise = FastNoiseLite.new()
    noise.seed = universe_seed
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    noise.frequency = noise_frequency
    noise.fractal_type = FastNoiseLite.FRACTAL_FBM
    noise.fractal_octaves = 5
    noise.fractal_gain = 0.52
    noise.fractal_lacunarity = 2.0

    warp_noise = FastNoiseLite.new()
    warp_noise.seed = universe_seed + 500
    warp_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    warp_noise.frequency = noise_frequency * 0.65
    warp_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
    warp_noise.fractal_octaves = 3

    if camera == null:
        push_error("Nebula layer: assign the PlayerShip Camera2D in the Inspector.")
        set_process(false)
        return

    update_chunks()


func _process(_delta: float) -> void:
    if camera == null:
        return

    # Move this layer at its own parallax speed.
    var camera_position: Vector2 = camera.global_position
    global_position = camera_position * (1.0 - parallax_factor)

    update_chunks()


func update_chunks() -> void:
    if camera == null:
        return

    # Camera position expressed in this layer's local coordinates.
    var local_camera: Vector2 = to_local(camera.global_position)

    var center_x: int = floori(local_camera.x / chunk_size)
    var center_y: int = floori(local_camera.y / chunk_size)
    var center: Vector2i = Vector2i(center_x, center_y)

    if center == last_center:
        return

    last_center = center

    var required_chunks: Dictionary = {}

    for y: int in range(center_y - load_radius, center_y + load_radius + 1):
        for x: int in range(center_x - load_radius, center_x + load_radius + 1):
            var chunk_coordinate: Vector2i = Vector2i(x, y)
            required_chunks[chunk_coordinate] = true

            if not loaded_chunks.has(chunk_coordinate):
                create_chunk(chunk_coordinate)

    # Remove chunks that are no longer needed.
    var old_chunks: Array = loaded_chunks.keys()

    for chunk_coordinate: Vector2i in old_chunks:
        if not required_chunks.has(chunk_coordinate):
            var chunk_sprite: Sprite2D = loaded_chunks[chunk_coordinate]
            chunk_sprite.queue_free()
            loaded_chunks.erase(chunk_coordinate)


func create_chunk(coordinate: Vector2i) -> void:
    var image: Image = Image.create(
        texture_resolution,
        texture_resolution,
        false,
        Image.FORMAT_RGBA8
    )

    var origin_x: float = float(coordinate.x) * chunk_size
    var origin_y: float = float(coordinate.y) * chunk_size

    for y: int in range(texture_resolution):
        for x: int in range(texture_resolution):
            var world_x: float = origin_x + (
                float(x) / float(texture_resolution)
            ) * chunk_size

            var world_y: float = origin_y + (
                float(y) / float(texture_resolution)
            ) * chunk_size

            var warp_x: float = warp_noise.get_noise_2d(
                world_x + 1000.0,
                world_y
            )

            var warp_y: float = warp_noise.get_noise_2d(
                world_x,
                world_y + 1000.0
            )

            var sample_x: float = world_x + warp_x * 300.0
            var sample_y: float = world_y + warp_y * 300.0

            var raw_noise: float = (
                noise.get_noise_2d(sample_x, sample_y) + 1.0
            ) * 0.5

            var density: float = smooth_value(
                cloud_threshold,
                cloud_threshold + 0.25,
                raw_noise
            )

            density = pow(density, cloud_contrast)

            var detail: float = (
                warp_noise.get_noise_2d(
                    sample_x * 1.8,
                    sample_y * 1.8
                ) + 1.0
            ) * 0.5

            density *= lerpf(0.4, 1.0, detail)

            var cloud_color: Color = color_a.lerp(
                color_b,
                clampf(detail, 0.0, 1.0)
            )

            cloud_color = cloud_color.lerp(
                color_c,
                clampf((detail - 0.65) * 1.5, 0.0, 0.4)
            )

            var alpha: float = density * cloud_opacity

            image.set_pixel(
                x,
                y,
                Color(
                    cloud_color.r,
                    cloud_color.g,
                    cloud_color.b,
                    alpha
                )
            )

    var texture: ImageTexture = ImageTexture.create_from_image(image)

    var sprite: Sprite2D = Sprite2D.new()
    sprite.texture = texture
    sprite.centered = false
    sprite.position = Vector2(origin_x, origin_y)
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

    add_child(sprite)
    loaded_chunks[coordinate] = sprite


func smooth_value(edge_a: float, edge_b: float, value: float) -> float:
    var t: float = clampf(
        (value - edge_a) / (edge_b - edge_a),
        0.0,
        1.0
    )

    return t * t * (3.0 - 2.0 * t)
