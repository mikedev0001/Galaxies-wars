
extends Node2D

@export var cloud_color: Color = Color(0.10, 0.20, 0.48, 1.0)
@export var opacity: float = 0.65
@export var cloud_scale: float = 3.0
@export var animation_speed: float = 0.025

var nebula_material: ShaderMaterial
var elapsed_time: float = 0.0


func _ready() -> void:
	var shader: Shader = Shader.new()

	shader.code = """
shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform vec4 cloud_color : source_color = vec4(0.10, 0.20, 0.48, 1.0);
uniform float opacity = 0.65;
uniform float cloud_scale = 3.0;
uniform float time_value = 0.0;

float hash_noise(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);

    f = f * f * (3.0 - 2.0 * f);

    float a = hash_noise(i);
    float b = hash_noise(i + vec2(1.0, 0.0));
    float c = hash_noise(i + vec2(0.0, 1.0));
    float d = hash_noise(i + vec2(1.0, 1.0));

    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
    float value = 0.0;
    float amplitude = 0.5;

    for (int i = 0; i < 6; i++) {
        value += noise(p) * amplitude;
        p *= 2.0;
        amplitude *= 0.5;
    }

    return value;
}

void fragment() {
    vec2 p = UV * cloud_scale;

    vec2 distortion = vec2(
        fbm(p + vec2(4.2, 8.1) + time_value),
        fbm(p + vec2(9.7, 2.3) - time_value * 0.7)
    );

    p += (distortion - 0.5) * 0.8;

    float large = fbm(p * 1.2);
    float medium = fbm(p * 2.5);
    float small = fbm(p * 5.0);

    float density = large * 0.65 + medium * 0.25 + small * 0.10;

    float clouds = smoothstep(0.40, 0.62, density);

    float detail = smoothstep(0.25, 0.75, medium);

    vec3 blue = cloud_color.rgb;
    vec3 violet = vec3(0.20, 0.12, 0.42);

    vec3 final_color = mix(blue, violet, detail * 0.45);

    final_color *= 0.65 + large * 0.8;

    COLOR = vec4(final_color, clouds * opacity);
}
"""

	nebula_material = ShaderMaterial.new()
	nebula_material.shader = shader

	nebula_material.set_shader_parameter("cloud_color", cloud_color)
	nebula_material.set_shader_parameter("opacity", opacity)
	nebula_material.set_shader_parameter("cloud_scale", cloud_scale)

	var rect: ColorRect = ColorRect.new()
	rect.name = "NebulaSurface"
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.color = Color.WHITE
	rect.material = nebula_material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(rect)


func _process(delta: float) -> void:
	if nebula_material == null:
		return

	elapsed_time += delta * animation_speed
	nebula_material.set_shader_parameter("time_value", elapsed_time)
