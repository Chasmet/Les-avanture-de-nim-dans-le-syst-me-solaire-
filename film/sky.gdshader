shader_type sky;
float hash(vec3 p) { return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453); }
float stars(vec3 d, float scale, float threshold) {
 vec3 p=d*scale; vec3 c=floor(p); vec3 f=fract(p)-0.5;
 float h=hash(c);
 return smoothstep(0.13,0.015,length(f))*step(threshold,h)*(0.35+0.65*h);
}
void sky(){
 vec3 d=EYEDIR;
 float band=exp(-pow(abs(d.y+d.x*0.32)*3.8,2.0));
 float g=0.5+0.5*sin(d.x*12.0+d.z*7.0+sin(d.y*11.0)*2.0);
 vec3 c=vec3(0.004,0.007,0.021)+band*vec3(0.026,0.021,0.061)*(0.3+0.7*g);
 c+=stars(d,173.0,0.985)*vec3(0.55,0.73,1.0)*2.5;
 c+=stars(d,89.0,0.985)*vec3(1.0,0.78,0.55)*3.0;
 COLOR=c;
}
