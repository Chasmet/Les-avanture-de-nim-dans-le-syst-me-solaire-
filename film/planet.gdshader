shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D surface_tex: source_color, filter_linear_mipmap,repeat_enable;
uniform float glow = 0.0;
uniform float haze = 0.0;
uniform vec4 haze_color: source_color=vec4(0.25,0.55,1.0,1.0);
void fragment(){
 vec3 tex=texture(surface_tex,UV).rgb;
 float limb=pow(1.0-max(dot(normalize(NORMAL),normalize(VIEW)),0.0),3.0);
 ALBEDO=tex;
 ROUGHNESS=0.92;
 EMISSION=tex*glow+haze_color.rgb*limb*haze;
}
