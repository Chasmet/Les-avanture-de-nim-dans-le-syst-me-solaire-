shader_type spatial;
render_mode unshaded, cull_front, blend_add, depth_draw_never;
uniform vec4 tint: source_color=vec4(.25,.55,1.,1.);
void fragment(){
 float f=pow(clamp(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),3.4);
 ALBEDO=tint.rgb;
 ALPHA=f*0.7;
}
