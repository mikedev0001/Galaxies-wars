
extends Node2D

@export_group("Universe")
@export var universe_seed: int = 123456

@export_group("Appearance")
@export_range(0.0, 1.0) var dust_opacity: float = 0.75
@export var blue_color: Color = Color(0.10, 0.24, 0.65)
@export var violet_color: Color = Color(0.32, 0.12, 0.55)
@export var cyan_color: Color = Color(0.12, 0.42, 0.58)

@export_group("Density")
@export_range(0.0, 1.0) var cloud_density: float = 0.48
@export_range(0.01, 1.0) var filament_strength: float = 0.65
@export_range(0.1, 3.0) var detail_strength: float = 1.0

@export_group("Scale")
@export var cloud_scale: float = 0.00055
@export var detail_scale: float = 0.0025

var dust_material: ShaderMaterial
var current_camera: Camera2D


const DUST_SHADER: String = """
shader_type canvas_item;
render_mode blend_mix;

uniform vec2 camera_world_position = vec2(0.0);
uniform vec2 view_world_size = vec2(1920.0, 1080.0);

uniform float universe_seed = 123456.0;

uniform float dust_opacity = 0.75;
uniform float cloud_density = 0.48;
uniform float filament_strength = 0.65;
uniform float detail_strength = 1.0;

uniform float cloud_scale = 0.00055;
uniform float detail_scale = 0.0025;

uniform vec4 blue_color : source_color = vec4(0.10, 0.24, 0.65, 1.0);
uniform vec4 violet_color : source_color = vec4(0.32, 0.12, 0.55, 1.0);
uniform vec4 cyan_color : source_color = vec4(0.12, 0.42, 0.58, 1.0);


float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21) + universe_seed);
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}


float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);

    f = f * f * (3.0 - 2.0 * f);

    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));

    return mix(
        mix(a, b, f.x),
        mix(c, d, f.x),
        f.y
    );
}


float fbm(vec2 p) {
    float value = 0.0;
    float amplitude = 0.5;
    float total = 0.0;

    for (int i = 0; i < 5; i++) {
        value += noise2(p) * amplitude;
        total += amplitude;

        p = p * 2.03 + vec2(17.1, 9.2);
        amplitude *= 0.5;
    }

    return value / total;
}


void fragment() {
    // Convert screen position into continuous world coordinates.
    vec2 world_position =
        camera_world_position
        + (UV - vec2(0.5)) * view_world_size;

    vec2 p = world_position * cloud_scale;

    // Large-scale domain warping.
    vec2 warp = vec2(
        fbm(p + vec2(12.7, 5.3)),
        fbm(p + vec2(7.1, 19.4))
    );

    vec2 warped = p + (warp - 0.5) * 2.8;

    // Large-scale cloud formations.
    float broad = fbm(warped);

    // Medium-scale structure.
    float medium = fbm(warped * 2.1 + vec2(31.0, 12.0));

    // Fine irregular structure.
    float fine = fbm(
        world_position * detail_scale
        + warped * 3.0
    );

    // Create irregular filament structures.
    float ridges = 1.0 - abs(
        fbm(warped * 3.2 + vec2(4.0, 17.0)) * 2.0 - 1.0
    );

    float filaments = smoothstep(
        0.55,
        0.88,
        ridges
    );

    // Combine cloud scales.
    float field =
        broad * 0.55
        + medium * 0.30
        + fine * 0.15;

    field += filaments * filament_strength * 0.12;

    // Preserve large empty regions.
    float density = smoothstep(
        cloud_density,
        cloud_density + 0.20,
        field
    );

    float detail = mix(
        0.65,
        1.15,
        fine
    );

    density *= detail;

    // Color variation.
    float color_mix = fbm(warped * 0.8 + vec2(43.0, 21.0));

    vec3 color = mix(
        blue_color.rgb,
        violet_color.rgb,
        smoothstep(0.35, 0.75, color_mix)
    );

    color = mix(
        color,
        cyan_color.rgb,
        smoothstep(0.72, 0.95, fine) * 0.35
    );

    // Fine internal turbulence.
    float texture_detail = mix(
        0.55,
        1.0,
        fine * detail_strength
    );

    color *= texture_detail;

    float alpha = density * dust_opacity;

    COLOR = vec4(color, alpha);
}
"""


func _ready() -> void:
    create_dust_material()

    current_camera = get_viewport().get_camera_2d()

    update_dust()


func _process(_delta: float) -> void:
    var camera: Camera2D = get_viewport().get_camera_2d()

    if camera == null:
        return

    if camera != current_camera:
        current_camera = camera

    update_dust()


func create_dust_material() -> void:
    var shader := Shader.new()
    shader.code = DUST_SHADER

    dust_material = ShaderMaterial.new()
    dust_material.shader = shader

    dust_material.set_shader_parameter(
        "universe_seed",
        float(universe_seed)
    )

    dust_material.set_shader_parameter(
        "dust_opacity",
        dust_opacity
    )

    dust_material.set_shader_parameter(
        "cloud_density",
        cloud_density
    )

    dust_material.set_shader_parameter(
        "filament_strength",
        filament_strength
    )

    dust_material.set_shader_parameter(
        "detail_strength",
        detail_strength
    )

    dust_material.set_shader_parameter(
        "cloud_scale",
        cloud_scale
    )

    dust_material.set_shader_parameter(
        "detail_scale",
        detail_scale
    )

    dust_material.set_shader_parameter(
        "blue_color",
        blue_color
    )

    dust_material.set_shader_parameter(
        "violet_color",
        violet_color
    )

    dust_material.set_shader_parameter(
        "cyan_color",
        cyan_color
    )

    material = dust_material


func update_dust() -> void:
    if current_camera == null:
        return

    var camera_position: Vector2 = current_camera.global_position

    var viewport_size: Vector2 = get_viewport_rect().size
    var camera_zoom: Vector2 = current_camera.zoom

    var world_size := Vector2(
        viewport_size.x / maxf(camera_zoom.x, 0.001),
        viewport_size.y / maxf(camera_zoom.y, 0.001)
    )

    dust_material.set_shader_parameter(
        "camera_world_position",
        camera_position
    )

    dust_material.set_shader_parameter(
        "view_world_size",
        world_size
    )

    queue_redraw()


func _draw() -> void:
    if dust_material == null or current_camera == null:
        return

    var camera_local_position: Vector2 = to_local(
        current_camera.global_position
    )

    var viewport_size: Vector2 = get_viewport_rect().size
    var world_size := Vector2(
        viewport_size.x / maxf(current_camera.zoom.x, 0.001),
        viewport_size.y / maxf(current_camera.zoom.y, 0.001)
    )

    var rect := Rect2(
        camera_local_position - world_size * 0.5,
        world_size
    )

    draw_rect(rect, Color.WHITE)
