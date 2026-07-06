shader_type canvas_item;

uniform vec2 viewport_size = vec2(1920.0, 1080.0);
uniform vec2 center_px = vec2(960.0, 540.0);
uniform float radius_px = 360.0;
uniform vec4 fog_color : source_color = vec4(0.0, 0.0, 0.0, 0.58);
uniform float edge_softness = 22.0;

void fragment() {
	vec2 pixel_pos = UV * viewport_size;
	float dist = distance(pixel_pos, center_px);
	float alpha = smoothstep(radius_px - edge_softness, radius_px + 6.0, dist);
	COLOR = vec4(fog_color.rgb, fog_color.a * alpha);
}
