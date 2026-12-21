
extends Node2D

@export_group("Universe")
@export var universe_seed: int = 123456

@export_group("Star Density")
@export_range(0.0, 1.0) var distant_density: float = 0.78
@export_range(0.0, 1.0) var medium_density: float = 0.52
@export_range(0.0, 1.0) var foreground_density: float = 0.20

@export_group("Star Sizes")
@export var distant_size: float = 0.45
@export var medium_size: float = 0.65
@export var foreground_size: float = 0.9

@export_group("Brightness")
@export var distant_brightness: float = 0.45
@export var medium_brightness: float = 0.65
@export var foreground_brightness: float = 0.8

@export_group("Twinkling")
@export_range(0.0, 1.0) var twinkle_strength: float = 0.08
@export_range(0.0, 3.0) var twinkle_speed: float = 0.65

@export_group("Depth")
@export var distant_parallax: float = 0.12
@export var medium_parallax: float = 0.35
@export var foreground_parallax: float = 0.75

@export_group("Colors")
@export var white_color: Color = Color(0.90, 0.94, 1.0)
@export var blue_color: Color = Color(0.55, 0.72, 1.0)
@export var warm_color: Color = Color(1.0, 0.82, 0.66)

var star_material: ShaderMaterial
var current_camera: Camera2D


const STAR_SHADER: String = """
shader_type canvas_item;
render_mode blend_mix;

uniform vec2 camera_world_position = vec2(0.0);
uniform vec2 view_world_size = vec2(1920.0, 1080.0);

uniform float universe_seed = 123456.0;

uniform float distant_density = 0.78;
uniform float medium_density = 0.52;
uniform float foreground_density = 0.20;

uniform float distant_size = 0.45;
uniform float medium_size = 0.65;
uniform float foreground_size = 0.9;

uniform float distant_brightness = 0.45;
uniform float medium_brightness = 0.65;
uniform float foreground_brightness = 0.8;

uniform float twinkle_strength = 0.08;
uniform float twinkle_speed = 0.65;

uniform float distant_parallax = 0.12;
uniform float medium_parallax = 0.35;
uniform float foreground_parallax = 0.75;

uniform vec4 white_color : source_color;
uniform vec4 blue_color : source_color;
uniform vec4 warm_color : source_color;


float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21) + universe_seed);
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}


vec3 get_star_color(float r) {
    if (r < 0.12) {
        return blue_color.rgb;
    }

    if (r > 0.91) {
        return warm_color.rgb;
    }

    return white_color.rgb;
}


vec3 star_layer(
    vec2 world_position,
    float cell_size,
    float density,
    float radius,
    float brightness,
    float seed_offset,
    float twinkle
) {
    vec2 grid = world_position / cell_size;
    vec2 cell = floor(grid);

    vec3 result = vec3(0.0);

    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {

            vec2 neighbor = cell + vec2(float(x), float(y));

            float random_value = hash21(neighbor + seed_offset);

            if (random_value > density) {
                continue;
            }

            vec2 random_position = vec2(
                hash21(neighbor + seed_offset + 13.7),
                hash21(neighbor + seed_offset + 29.3)
            );

            vec2 star_position = (
                neighbor + random_position
            ) * cell_size;

            float distance_to_star = length(
                world_position - star_position
            );

            float random_size = mix(
                0.65,
                1.0,
                hash21(neighbor + seed_offset + 51.2)
            );

            float actual_radius = radius * random_size;

            // Small sharp star core. No glow or halo.
            float core = 1.0 - smoothstep(
                actual_radius * 0.7,
                actual_radius + 0.15,
                distance_to_star
            );

            float phase = random_value * 6.28318;

            float speed = 0.5 + hash21(
                neighbor + seed_offset + 7.1
            );

            float pulse = 1.0 + sin(
                TIME * twinkle_speed * speed + phase
            ) * twinkle;

            vec3 color = get_star_color(
                hash21(neighbor + seed_offset + 101.2)
            );

            result += color * core * brightness * pulse;
        }
    }

    return result;
}


void fragment() {
    vec2 screen_offset = (
        UV - vec2(0.5)
    ) * view_world_size;

    vec2 far_position = (
        camera_world_position + screen_offset
    ) * distant_parallax;

    vec2 middle_position = (
        camera_world_position + screen_offset
    ) * medium_parallax;

    vec2 near_position = (
        camera_world_position + screen_offset
    ) * foreground_parallax;

    vec3 far_stars = star_layer(
        far_position,
        145.0,
        distant_density,
        distant_size,
        distant_brightness,
        11.0,
        twinkle_strength * 0.35
    );

    vec3 middle_stars = star_layer(
        middle_position,
        330.0,
        medium_density,
        medium_size,
        medium_brightness,
        47.0,
        twinkle_strength
    );

    vec3 near_stars = star_layer(
        near_position,
        850.0,
        foreground_density,
        foreground_size,
        foreground_brightness,
        91.0,
        twinkle_strength * 1.3
    );

    vec3 final_color = far_stars + middle_stars + near_stars;

    // Clamp brightness to prevent white overexposure.
    final_color = clamp(final_color, vec3(0.0), vec3(1.0));

    COLOR = vec4(final_color, 1.0);
}
"""


func _ready() -> void:
    create_star_material()
    current_camera = get_viewport().get_camera_2d()
    update_starfield()


func _process(_delta: float) -> void:
    var camera: Camera2D = get_viewport().get_camera_2d()

    if camera == null:
        return

    current_camera = camera
    update_starfield()


func create_star_material() -> void:
    var shader := Shader.new()
    shader.code = STAR_SHADER

    star_material = ShaderMaterial.new()
    star_material.shader = shader

    star_material.set_shader_parameter("universe_seed", float(universe_seed))

    star_material.set_shader_parameter("distant_density", distant_density)
    star_material.set_shader_parameter("medium_density", medium_density)
    star_material.set_shader_parameter("foreground_density", foreground_density)

    star_material.set_shader_parameter("distant_size", distant_size)
    star_material.set_shader_parameter("medium_size", medium_size)
    star_material.set_shader_parameter("foreground_size", foreground_size)

    star_material.set_shader_parameter("distant_brightness", distant_brightness)
    star_material.set_shader_parameter("medium_brightness", medium_brightness)
    star_material.set_shader_parameter("foreground_brightness", foreground_brightness)

    star_material.set_shader_parameter("twinkle_strength", twinkle_strength)
    star_material.set_shader_parameter("twinkle_speed", twinkle_speed)

    star_material.set_shader_parameter("distant_parallax", distant_parallax)
    star_material.set_shader_parameter("medium_parallax", medium_parallax)
    star_material.set_shader_parameter("foreground_parallax", foreground_parallax)

    star_material.set_shader_parameter("white_color", white_color)
    star_material.set_shader_parameter("blue_color", blue_color)
    star_material.set_shader_parameter("warm_color", warm_color)

    material = star_material


func update_starfield() -> void:
    if current_camera == null:
        return

    var viewport_size: Vector2 = get_viewport_rect().size
    var zoom: Vector2 = current_camera.zoom

    var world_size := Vector2(
        viewport_size.x / maxf(zoom.x, 0.001),
        viewport_size.y / maxf(zoom.y, 0.001)
    )

    star_material.set_shader_parameter(
        "camera_world_position",
        current_camera.global_position
    )

    star_material.set_shader_parameter(
        "view_world_size",
        world_size
    )

    queue_redraw()


func _draw() -> void:
    if star_material == null or current_camera == null:
        return

    var camera_position := to_local(
        current_camera.global_position
    )

    var viewport_size: Vector2 = get_viewport_rect().size

    var world_size := Vector2(
        viewport_size.x / maxf(current_camera.zoom.x, 0.001),
        viewport_size.y / maxf(current_camera.zoom.y, 0.001)
    )

    var rect := Rect2(
        camera_position - world_size * 0.5,
        world_size
    )

    draw_rect(rect, Color.WHITE)
