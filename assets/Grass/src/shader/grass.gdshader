shader_type spatial;
render_mode blend_mix, depth_prepass_alpha;

uniform bool billboard = false;
uniform bool upright_billboard = true;

uniform sampler2D shape_texture;
uniform sampler2D shape_atlas;
uniform bool use_atlas = false;

group_uniforms Colors;
uniform sampler2D noise_texture;
uniform sampler2D color_gradient;
uniform float random_variation : hint_range(0.0, 1.0, 0.001) = 0.002;

group_uniforms Wind;
uniform sampler2D wind_texture;
uniform vec2 wind_velocity;

group_uniforms Transparency;
uniform float fade_alpha : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float root_softness : hint_range(0.0, 0.5, 0.01) = 0.03;
uniform float root_alpha_floor : hint_range(0.0, 1.0, 0.01) = 0.85;
uniform float alpha_cut_start : hint_range(0.0, 1.0, 0.05) = 0.1;
uniform float alpha_cut_end : hint_range(0.0, 1.0, 0.05) = 0.9;
uniform int alpha_mode : hint_enum("Smooth", "Dithered", "Cut") = 0;

varying flat int id;
varying vec3 world_pos;

#include "util/dither.gdshaderinc"

vec2 atlas_uv(vec2 uv, int index, int size){
	int tile_count = size * size;
	int i = index % tile_count;
	float x = float(i % size);
	float y = float(i / size);
	vec2 tile_size = 1.0 / vec2(float(size));
	return uv* tile_size + (vec2(x, y) * tile_size);
}

float randomf(int index, int seed){
	float value = sin(float(index + seed)) * 0.5 + 0.5;
	return value;
}

float wind_noise(){
	float value = texture(wind_texture, (world_pos.xz*0.03) - (vec2(TIME * 0.01) * wind_velocity)).r;
	return value;
}

vec3 wind(vec2 uv){
	float wind_noise = wind_noise();
	float wind_affect = pow(1.0 - uv.y, 2.0);
	vec3 value = vec3(
		wind_noise * (wind_velocity.x),
		0.0,
		wind_noise * (wind_velocity.y)) * 0.25;
	value *= wind_affect;
	return value;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	id = INSTANCE_ID;

	if(billboard){
		vec3 instance_scale = vec3(
			length(MODEL_MATRIX[0].xyz),
			length(MODEL_MATRIX[1].xyz),
			length(MODEL_MATRIX[2].xyz)
		);

		mat4 billboard_matrix;
		if(upright_billboard){
			vec3 up = vec3(0.0, 1.0, 0.0);
			vec3 to_camera = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
			vec3 forward = normalize(vec3(to_camera.x, 0.0, to_camera.z));
			vec3 right = normalize(cross(up, forward));
			billboard_matrix = mat4(
					vec4(right * instance_scale.x, 0.0),
					vec4(up * instance_scale.y, 0.0),
					vec4(forward * instance_scale.z, 0.0),
					MODEL_MATRIX[3]);
		} else {
			billboard_matrix = mat4(
					vec4(MAIN_CAM_INV_VIEW_MATRIX[0].xyz * instance_scale.x, 0.0),
					vec4(MAIN_CAM_INV_VIEW_MATRIX[1].xyz * instance_scale.y, 0.0),
					vec4(MAIN_CAM_INV_VIEW_MATRIX[2].xyz * instance_scale.z, 0.0),
					MODEL_MATRIX[3]);
		}
		MODELVIEW_MATRIX = VIEW_MATRIX * billboard_matrix;

		VERTEX += (VIEW_MATRIX * vec4(wind(UV), 0.0)).xyz;
	} else {
		VERTEX += wind(UV);
	}
	NORMAL = vec3(0.0,1.0,0.0);
}

void fragment() {
	float shape_value = texture(shape_texture, UV).r;
	if(use_atlas){
		vec2 atlas_uv = atlas_uv(UV, id, 2);
		shape_value = texture(shape_atlas, atlas_uv).r;
	}

	float noise_value = texture(noise_texture, world_pos.xz * 0.1).r;
	if(randomf(id,1) < random_variation) noise_value += 0.4;
	vec4 color = texture(color_gradient, vec2(noise_value, 0.0));

	ALBEDO = color.rgb;

	float alpha = shape_value;
	float root_fade = mix(root_alpha_floor, 1.0, smoothstep(0.0, root_softness, UV.y));
	alpha *= root_fade;
	if(alpha_mode == 0){
		ALPHA = alpha * fade_alpha;
	} else {
		alpha = clamp((alpha - alpha_cut_start) / (alpha_cut_end - alpha_cut_start), 0.0, 1.0);
		alpha *= fade_alpha;
		if(alpha_mode == 1){
			alpha = step(bayer4(FRAGCOORD.xy) + 0.01, alpha);
		}
		if(alpha < 0.1) discard;
	}

}

void light(){
	float ndotl = dot(LIGHT, NORMAL) * ATTENUATION;
	DIFFUSE_LIGHT += ndotl;
}
