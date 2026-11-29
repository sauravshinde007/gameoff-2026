shader_type spatial;
// Bus ride scenery: ground, road and barrier stay still while the texture slides along +Z
// (`scroll` = metres driven), so the world seems to move past a parked bus.
// UVs come from the model-space position (top faces: XZ, side faces: ZY), so any box/plane works.

uniform sampler2D albedo_texture : source_color, filter_nearest_mipmap, repeat_enable;
uniform bool use_texture = true;
uniform vec4 tint : source_color = vec4(1.0);
// Metres per texture repeat.
uniform float tile_size = 4.0;
uniform float scroll = 0.0;
// Road markings: dashes `dash_fill` (0..1) of every `dash_period` metres; 0 = solid.
uniform float dash_period = 0.0;
uniform float dash_fill = 0.5;

varying vec3 v_pos;
varying vec3 v_normal;

void vertex() {
	v_pos = VERTEX;
	v_normal = NORMAL;
}

void fragment() {
	float z = v_pos.z - scroll;
	if (dash_period > 0.0 && fract(z / dash_period) > dash_fill) {
		discard;
	}
	vec2 uv = abs(v_normal.x) > 0.5 ? vec2(z, v_pos.y) : vec2(v_pos.x, z);
	vec3 col = tint.rgb;
	if (use_texture) {
		col *= texture(albedo_texture, uv / tile_size).rgb;
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
