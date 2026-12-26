#include <metal_stdlib>
using namespace metal;
vertex float4 screen(uint i [[vertex_id]]) {
    return float4(i==1?3.0:-1.0,i==2?3.0:-1.0,0,1);
}
uint hashRain(uint x) {
    x^=x>>16; x*=0x7feb352du; x^=x>>15; x*=0x846ca68bu;
    return x^(x>>16);
}
// Dual-color themes use stable stream IDs so colors do not flicker on mutation.
inline float3 themedColor(float3 primary, float3 accent, uint theme, uint stream,
                          float layerDepth, float tail, uint column) {
    float chance=float(hashRain(stream+331u)%1000u)*.001f;
    float weight=0.f;
    switch(theme){
        case 1: weight=layerDepth<.25f||chance<.21f?1.f:0.f; break;
        case 2: weight=chance<.44f?1.f:.08f; break;
        case 3: weight=layerDepth<.25f?.95f:.5f*tail; break;
        case 4: weight=smoothstep(.04f,.80f,tail); break;
        case 5: weight=tail*.85f; break;
        case 6: weight=.7f*(1.f-layerDepth)+.25f*tail; break;
        case 7: weight=smoothstep(.0f,.68f,tail); break;
        case 8: weight=.65f*tail; break;
        case 9: weight=layerDepth<.25f||hashRain(column/2u)%5u==0u?1.f:smoothstep(.15f,.76f,tail); break;
    }
    return mix(primary,accent,weight);
}
// Original 1999. Layer scales follow matrix_engine.h ComputeLayerSpec.
fragment float4 rain(float4 p [[position]], constant float4 *uniforms [[buffer(0)]],
                     texture2d<float> atlas [[texture(0)]]) {
    constexpr sampler filterAtlas(filter::linear);
    float4 params=uniforms[0];
    float4 style=uniforms[1]; // speed, density, exposure, pixel size
    float4 detail=uniforms[2]; // glow, trail length, mutation, maximum length
    float4 tuning=uniforms[3]; // head fade, gap variation, atlas offset, reserved
    float3 tint=uniforms[4].rgb;
    float3 rgb=0;
    for(uint layer=0;layer<3;layer++){
        float t=float(layer)*0.5;
        float size=style.w*params.y*(.38+.80*pow(t,1.15f));
        float2 grid=p.xy/(size*float2(.78,1))+float2(fract(layer*.618034f),0);
        uint2 cell=uint2(grid);
        uint key=hashRain(cell.x+layer*100003u+uint(params.w));
        float speed=style.x*(7.5+11.5*float(key%1000)/1000.)*(.35+1.05*pow(t,1.1f));
        float head=floor(params.x*speed+float(hashRain(key)%4096));
        // Displace each launch inside a bounded time slot. Check the previous
        // slot when its trail crosses the boundary into the current one.
        float period=max(detail.w+3.f,(detail.y+detail.w)*.5f*(2.3f+t*1.7f)/style.y);
        float distance=head-float(cell.y);
        int cycle=int(floor(distance/period));
        uint stream=hashRain(key+uint(cycle));
        float spread=(period-detail.w-2.f)*tuning.y;
        float age=distance-floor(float(cycle)*period)-floor(spread*float(hashRain(stream+7)%1024)/1024.f);
        if(age<0){
            cycle--;
            stream=hashRain(key+uint(cycle));
            age=distance-floor(float(cycle)*period)-floor(spread*float(hashRain(stream+7)%1024)/1024.f);
        }
        float lengthRows=mix(detail.y,detail.w,float(hashRain(stream+1)%1024)/1023.f);
        if(age>=lengthRows || age<0) continue;
        uint id=hashRain(stream+cell.y*137u);
        float phase=params.x*detail.z;
        uint tick=uint(phase*(age<2?12.:.25+float(id%20)*.03)+float(id%101)*.01);
        uint glyph=uint(tuning.z)+hashRain(id+tick)%uint(params.z);
        if(params.z==16.f && tuning.z==111.f && glyph>=121u)glyph+=7u;
        float2 uv=(float2(glyph%16,glyph/16)+fract(grid))/16.;
        float2 ink=atlas.sample(filterAtlas,uv,level(0)).rg;
        float brightness=(.20+1.02*pow(t,1.25f))*(.70+.30*float(id%43)/42.);
        float3 color=tint*brightness*pow(1.0f-age/lengthRows,1.45f);
        float3 leader=stream%100<24?mix(tint,float3(1.35f),.87f):tint+.22f;
        uint theme=uint(uniforms[8].w);
        if(theme!=0u){
            float3 body=themedColor(tint,uniforms[8].rgb,theme,stream,t,age/lengthRows,cell.x);
            color=body*brightness*pow(1.f-age/lengthRows,1.45f);
            leader=mix(body,uniforms[9].rgb,stream%100u<24u?.94f:.54f)+.12f;
        }
        float fade=max(0.f,1.f-age/(1.f+tuning.x));
        color=mix(color,leader*(.65f+.95f*t),fade*fade);
        float pulse=1.0f+.09f*sin(phase*(1.7f+float(id%19)*.22f)+float(id%97));
        float halo=ink.g*(age==0?1.65f:1.05f);
        rgb+=color*pulse*(ink.r+detail.x*.42f*halo);
    }
    rgb*=style.z;
    return float4(rgb/(1.0f+.24*rgb),1);
}

// Four bilinear taps cover a 4x4 block. Keep the dark gaps black.
fragment float4 highlights(float4 p [[position]],texture2d<float> scene [[texture(0)]]) {
    constexpr sampler s(filter::linear,address::clamp_to_edge);
    float2 dim=float2(scene.get_width(),scene.get_height());
    float3 light=0;
    for(int y=-1;y<=1;y+=2)for(int x=-1;x<=1;x+=2){
        float3 c=scene.sample(s,(p.xy*4.f+float2(x,y))/dim).rgb;
        light+=c*smoothstep(.09f,.62f,max(c.r,max(c.g,c.b)));
    }
    return float4(light*.25f,1);
}
fragment float4 soften(float4 p [[position]],texture2d<float> inputImage [[texture(0)]],
                       constant float2 &axis [[buffer(0)]]) {
    constexpr sampler s(filter::linear,address::clamp_to_edge);
    float2 dim=float2(inputImage.get_width(),inputImage.get_height());
    float4 c=inputImage.sample(s,p.xy/dim)*.227027f;
    for(int i=-1;i<=1;i+=2){
        c+=inputImage.sample(s,(p.xy+axis*(float(i)*1.384615f))/dim)*.316216f;
        c+=inputImage.sample(s,(p.xy+axis*(float(i)*3.230769f))/dim)*.070270f;
    }
    return c;
}
fragment float4 finishRain(float4 p [[position]],texture2d<float> scene [[texture(0)]],
                           texture2d<float> haze [[texture(1)]], constant float &gain [[buffer(0)]]) {
    constexpr sampler s(filter::linear,address::clamp_to_edge);
    float3 base=scene.read(uint2(p.xy)).rgb;
    float3 glow=haze.sample(s,p.xy/(4.f*float2(haze.get_width(),haze.get_height()))).rgb;
    return float4(base+gain*1.65f*glow*(1.f-base),1);
}

// Alpha 4. Each layer owns a packed rectangle in a private GPU buffer.
// The fourth component encodes glyph+1 and the head flag, with zero for empty.
kernel void makeCells(constant float4 *uniforms [[buffer(0)]],
                      device float4 *cells [[buffer(1)]],
                      constant uint &layer [[buffer(2)]],
                      uint2 cell [[thread_position_in_grid]]) {
    uint index=uint(uniforms[5+layer].x)+cell.y*uint(uniforms[5+layer].y)+cell.x;
    float t=float(layer)*0.5;
    float4 params=uniforms[0];
    float4 style=uniforms[1]; // speed, density, exposure, pixel size
    float4 detail=uniforms[2]; // glow, trail length, mutation, maximum length
    float4 tuning=uniforms[3]; // head fade, gap variation, atlas offset, reserved
    float3 tint=uniforms[4].rgb;
        uint key=hashRain(cell.x+layer*100003u+uint(params.w));
        float speed=style.x*(7.5+11.5*float(key%1000)/1000.)*(.35+1.05*pow(t,1.1f));
        float head=floor(params.x*speed+float(hashRain(key)%4096));
        // Displace each launch inside a bounded time slot. Check the previous
        // slot when its trail crosses the boundary into the current one.
        float period=max(detail.w+3.f,(detail.y+detail.w)*.5f*(2.3f+t*1.7f)/style.y);
        float distance=head-float(cell.y);
        int cycle=int(floor(distance/period));
        uint stream=hashRain(key+uint(cycle));
        float spread=(period-detail.w-2.f)*tuning.y;
        float age=distance-floor(float(cycle)*period)-floor(spread*float(hashRain(stream+7)%1024)/1024.f);
        if(age<0){
            cycle--;
            stream=hashRain(key+uint(cycle));
            age=distance-floor(float(cycle)*period)-floor(spread*float(hashRain(stream+7)%1024)/1024.f);
        }
        float lengthRows=mix(detail.y,detail.w,float(hashRain(stream+1)%1024)/1023.f);
        if(age>=lengthRows || age<0){cells[index]=float4(0);return;}
        uint id=hashRain(stream+cell.y*137u);
        float phase=params.x*detail.z;
        uint tick=uint(phase*(age<2?12.:.25+float(id%20)*.03)+float(id%101)*.01);
        uint glyph=uint(tuning.z)+hashRain(id+tick)%uint(params.z);
        if(params.z==16.f && tuning.z==111.f && glyph>=121u)glyph+=7u;
        float brightness=(.20+1.02*pow(t,1.25f))*(.70+.30*float(id%43)/42.);
        float3 color=tint*brightness*pow(1.0f-age/lengthRows,1.45f);
        float3 leader=stream%100<24?mix(tint,float3(1.35f),.87f):tint+.22f;
        uint theme=uint(uniforms[8].w);
        if(theme!=0u){
            float3 body=themedColor(tint,uniforms[8].rgb,theme,stream,t,age/lengthRows,cell.x);
            color=body*brightness*pow(1.f-age/lengthRows,1.45f);
            leader=mix(body,uniforms[9].rgb,stream%100u<24u?.94f:.54f)+.12f;
        }
        float fade=max(0.f,1.f-age/(1.f+tuning.x));
        color=mix(color,leader*(.65f+.95f*t),fade*fade);
        float pulse=1.0f+.09f*sin(phase*(1.7f+float(id%19)*.22f)+float(id%97));

    cells[index]=float4(color*pulse,(age==0?-1.f:1.f)*float(glyph+1));
}
fragment float4 cachedRain(float4 p [[position]],constant float4 *uniforms [[buffer(0)]],
                          const device float4 *cells [[buffer(1)]],
                          texture2d<float> atlas [[texture(0)]]) {
    constexpr sampler filterAtlas(filter::linear);
    float4 params=uniforms[0],style=uniforms[1],detail=uniforms[2];
    float3 rgb=0;
    for(uint layer=0;layer<3;layer++){
        float t=float(layer)*0.5;
        float size=style.w*params.y*(.38+.80*pow(t,1.15f));
        float2 grid=p.xy/(size*float2(.78,1))+float2(fract(layer*.618034f),0);
        uint2 cell=uint2(grid);

        float4 layoutInfo=uniforms[5+layer];
        if(cell.x>=uint(layoutInfo.y)||cell.y>=uint(layoutInfo.z))continue;
        float4 info=cells[uint(layoutInfo.x)+cell.y*uint(layoutInfo.y)+cell.x];
        if(info.w==0.f)continue;
        uint glyph=uint(abs(info.w))-1u;
        float2 uv=(float2(glyph%16,glyph/16)+fract(grid))/16.;
        float2 ink=atlas.sample(filterAtlas,uv,level(0)).rg;

        float halo=ink.g*(info.w<0.f?1.65f:1.05f);
        rgb+=info.rgb*(ink.r+detail.x*.42f*halo);
    }
    rgb*=style.z;
    return float4(rgb/(1.0f+.24*rgb),1);
}
