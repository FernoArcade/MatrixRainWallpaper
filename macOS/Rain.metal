#include <metal_stdlib>
using namespace metal;
vertex float4 screen(uint i [[vertex_id]]) {
    return float4(i==1?3.0:-1.0,i==2?3.0:-1.0,0,1);
}
uint hashRain(uint x) {
    x^=x>>16; x*=0x7feb352du; x^=x>>15; x*=0x846ca68bu;
    return x^(x>>16);
}
// Original 1999. Layer scales follow matrix_engine.h ComputeLayerSpec.
fragment float4 rain(float4 p [[position]], constant float4 &params [[buffer(0)]],
                     texture2d<float> atlas [[texture(0)]]) {
    constexpr sampler filterAtlas(filter::linear);
    float3 rgb=0;
    for(uint layer=0;layer<3;layer++){
        float t=float(layer)*0.5;
        float size=25.f*params.y*(.38+.80*pow(t,1.15f));
        float2 grid=p.xy/(size*float2(.78,1))+float2(fract(layer*.618034f),0);
        uint2 cell=uint2(grid);
        uint key=hashRain(cell.x+layer*100003u+uint(params.w));
        float speed=.85*(7.5+11.5*float(key%1000)/1000.)*(.35+1.05*pow(t,1.1f));
        float head=floor(params.x*speed+float(hashRain(key)%4096));
        float lengthRows=40.0f*(1.30-.46*t)*(.60+.82*float(hashRain(key+1)%1000)/1000.);
        float period=lengthRows*(2.3+t*1.7)/.84;
        float cycle=floor((head-cell.y)/period);
        float age=floor(head-cell.y-cycle*period);
        if(age>=lengthRows) continue;
        uint stream=hashRain(key+as_type<uint>(int(cycle)));
        uint id=hashRain(stream+cell.y*137u);
        uint tick=uint(params.x*(age<2?12.:.25+float(id%20)*.03)+float(id%101)*.01);
        uint glyph=hashRain(id+tick)%uint(params.z);
        float2 uv=(float2(glyph%16,glyph/16)+fract(grid))/16.;
        float2 ink=atlas.sample(filterAtlas,uv,level(0)).rg;
        float brightness=(.20+1.02*pow(t,1.25f))*(.70+.30*float(id%43)/42.);
        float3 color=float3(.035,1,.26)*brightness*pow(1.0f-age/lengthRows,1.45f);
        if(age==0) color=(stream%100<24?float3(.93,1,.96):float3(.24,1.24,.54))*(.55+.8*t);
        rgb+=color*(ink.r+.80*ink.g);
    }
    return float4(rgb/(1.0f+.24*rgb),1);
}
