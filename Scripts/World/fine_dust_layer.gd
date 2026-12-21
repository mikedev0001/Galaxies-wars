
extends Node2D

@export_group("Universe")
@export var universe_seed: int = 98765

@export_group("Performance")
@export var chunk_size: float = 1024.0
@export var texture_resolution: int = 512
@export var particles_per_chunk: int = 220

@export_group("Dust Appearance")
@export var min_opacity: float = 0.12
@export var max_opacity: float = 0.38
@export var min_size: int = 1
@export var max_size: int = 2

@export_group("Depth")
@export_range(0.1, 1.0) var parallax: float = 0.85

@export_group("Dust Colors")
@export var violet: Color = Color("#8063B5")
@export var purple: Color = Color("#59427F")
@export var magenta: Color = Color("#A45C91")
@export var lavender: Color = Color("#B19ACF")


var current_camera: Camera2D

var active_chunks: Dictionary = {}

var last_center_chunk: Vector2i = Vector2i(999999, 999999)
var last_view_size: Vector2 = Vector2.ZERO


func _ready() -> void:
    current_camera = get_viewport().get_camera_2d()


func _process(_delta: float) -> void:
    current_camera = get_viewport().get_camera_2d()

    if current_camera == null:
        return

    # Cheap parallax movement. No particle regeneration.
    global_position = current_camera.global_position * (1.0 - parallax)

    var zoom: Vector2 = current_camera.zoom

    var view_size := Vector2(
        get_viewport_rect().size.x / maxf(zoom.x, 0.001),
        get_viewport_rect().size.y / maxf(zoom.y, 0.001)
    )

    var center_chunk := Vector2i(
        floori(current_camera.global_position.x / chunk_size),
        floori(current_camera.global_position.y / chunk_size)
    )

    if center_chunk != last_center_chunk or view_size != last_view_size:
        last_center_chunk = center_chunk
        last_view_size = view_size
        refresh_visible_chunks(view_size)


func refresh_visible_chunks(view_size: Vector2) -> void:
    if current_camera == null:
        return

    var camera_position: Vector2 = current_camera.global_position

    var half_size: Vector2 = view_size / (2.0 * parallax)

    var min_x: int = floori(
        (camera_position.x - half_size.x) / chunk_size
    )

    var max_x: int = floori(
        (camera_position.x + half_size.x) / chunk_size
    )

    var min_y: int = floori(
        (camera_position.y - half_size.y) / chunk_size
    )

    var max_y: int = floori(
        (camera_position.y + half_size.y) / chunk_size
    )

    var required_chunks: Dictionary = {}

    for x in range(min_x, max_x + 1):
        for y in range(min_y, max_y + 1):
            var key := Vector2i(x, y)
            required_chunks[key] = true

            if not active_chunks.has(key):
                create_chunk(key)

    # Remove chunks outside the visible area.
    for key in active_chunks.keys():
        if not required_chunks.has(key):
            var sprite: Sprite2D = active_chunks[key]
            remove_child(sprite)
            sprite.queue_free()
            active_chunks.erase(key)


func create_chunk(chunk: Vector2i) -> void:
    var texture_image := Image.create(
        texture_resolution,
        texture_resolution,
        false,
        Image.FORMAT_RGBA8
    )

    texture_image.fill(Color(0, 0, 0, 0))

    var rng := RandomNumberGenerator.new()

    var seed_value: int = hash(
        Vector3i(chunk.x, chunk.y, universe_seed)
    )

    rng.seed = seed_value

    for i in range(particles_per_chunk):
        var px: int = rng.randi_range(
            0,
            texture_resolution - 1
        )

        var py: int = rng.randi_range(
            0,
            texture_resolution - 1
        )

        var particle_color: Color = choose_dust_color(rng)

        particle_color.a = rng.randf_range(
            min_opacity,
            max_opacity
        )

        var particle_size: int = rng.randi_range(
            min_size,
            max_size
        )

        # Tiny square particles, generated only once.
        for sx in range(particle_size):
            for sy in range(particle_size):
                var tx: int = px + sx
                var ty: int = py + sy

                if tx < texture_resolution and ty < texture_resolution:
                    texture_image.set_pixel(
                        tx,
                        ty,
                        particle_color
                    )

    var texture := ImageTexture.create_from_image(texture_image)

    var sprite := Sprite2D.new()
    sprite.texture = texture

    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

    var chunk_center := Vector2(
        (float(chunk.x) + 0.5) * chunk_size,
        (float(chunk.y) + 0.5) * chunk_size
    )

    sprite.position = chunk_center * parallax

    var scale_factor: float = (
        chunk_size / float(texture_resolution)
    ) * parallax

    sprite.scale = Vector2.ONE * scale_factor

    add_child(sprite)

    active_chunks[chunk] = sprite


func choose_dust_color(rng: RandomNumberGenerator) -> Color:
    var value: float = rng.randf()

    if value < 0.40:
        return purple

    if value < 0.70:
        return violet

    if value < 0.90:
        return lavender

    return magenta
