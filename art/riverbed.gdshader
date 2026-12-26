shader_type spatial;
#include "res://art/ground_blend.gdshaderinc"
uniform sampler2D silt : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D gravel : source_color,filter_linear_mipmap,repeat_enable;
varying vec3 world;
void vertex(){
    world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    vec2 p=world.xz;
    float depth=smoothstep(.0,1.72,-world.y);
    vec3 bed=ground_blend(silt,p,.72);
    float channels=sin(p.x*2.3+p.y*.73+sin(p.y*2.))+cos(p.y*3.1);
    float pebbles=smoothstep(-.24,1.57,channels);
    vec3 grain=texture(gravel,p*.64).rgb;
    vec3 substrate=mix(bed*vec3(.93,.84,.67),grain*vec3(.67,.79,.74),pebbles*.76);
    vec2 ripple=p*3.5+sin(p.yx*2.1+TIME*.69)+sin(p*1.72-TIME*.43);
    vec2 wave=abs(sin(ripple+sin(ripple.yx*1.37+TIME*.58)));
    float light=pow(max(wave.x,wave.y),16.)*.14;
    ALBEDO=substrate*mix(vec3(1.),vec3(.36,.67,.67),depth)+vec3(.67,.97,.9)*light*(1.-.54*depth);
    ROUGHNESS=.88;
}
