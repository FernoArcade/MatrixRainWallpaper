#import <ScreenSaver/ScreenSaver.h>
#import <MetalKit/MetalKit.h>
#import <CoreText/CoreText.h>
#import <IOKit/ps/IOPowerSources.h>
#include "Preset.h"
#include "Themes.h"
@interface FACodefall99View : ScreenSaverView <MTKViewDelegate>
@end
@implementation FACodefall99View {
    MTKView *surface;
    id<MTLCommandQueue> queue;
    id<MTLRenderPipelineState> pipeline;
    id<MTLTexture> atlas;
    id<MTLComputePipelineState> cellPass;
    id<MTLRenderPipelineState> cached;
    id<MTLBuffer> cells;
    BOOL reference,onBattery,usedCache;
    double powerCheck;
    float count,seed;
    double start,nextFrame;
    NSUInteger submitted;
    id<MTLRenderPipelineState> extract,blur,combine;
    id<MTLTexture> scene,bright,temp;
    int mode,charset,locked,oldMode,oldCharset,oldLocked;
    NSPopUpButton *rateMenu,*glyphMenu;
    NSButton *seedBox;
    NSTextField *hexField;
    unsigned tint,oldTint;
    int theme,oldTheme;
    NSPopUpButton *themeMenu;
    NSTextField *themeNote;
    int values[10],previous[10];
    NSWindow *sheet;
    NSSlider *sliders[10];
    NSTextField *readouts[10],*preset;
}
#include "Options.inc"
// Cache coverage and a soft halo together so the GPU needs one sample per cell.
- (BOOL)prepare:(id<MTLDevice>)gpu {
    NSBundle *bundle=[NSBundle bundleForClass:self.class];
    NSURL *url=[bundle URLForResource:@"Matrix-Code" withExtension:@"ttf"];
    if(!gpu || !url)return NO;
    CGDataProviderRef data=CGDataProviderCreateWithURL((__bridge CFURLRef)url);
    if(!data)return NO;
    CGFontRef face=CGFontCreateWithDataProvider(data);
    CGDataProviderRelease(data);
    if(!face)return NO;
    CTFontRef font=CTFontCreateWithGraphicsFont(face,48,NULL,NULL);
    CGFontRelease(face);
    CGColorSpaceRef gray=CGColorSpaceCreateDeviceGray();
    CGContextRef ctx=CGBitmapContextCreate(NULL,1024,1024,8,1024,gray,(CGBitmapInfo)kCGImageAlphaNone);
    CGColorSpaceRelease(gray);
    if(!ctx){CFRelease(font);return NO;}
    CGContextSetGrayFillColor(ctx,1,1);
    for(int group=0;group<3;group++){
    if(group)font=CTFontCreateWithName(group==1?CFSTR("Menlo"):CFSTR("HiraginoSans-W3"),48,NULL);
    int first=group==1?33:group==2?0x30A1:1;
    int limit=group==1?127:group==2?0x30A1+66:CTFontGetGlyphCount(font);
    for(int i=first;i<limit&&(group||count<96);i++){
        CGGlyph g=i;
        if(group){UniChar u=i;CTFontGetGlyphsForCharacters(font,&u,&g,1);}
        CGRect b=CTFontGetBoundingRectsForGlyphs(font,0,&g,NULL,1);
        if(b.size.height<2||b.size.width<1)continue;
        int n=group==1?96+i-first:group==2?190+i-first:(int)count++;
        CGContextSaveGState(ctx);
        CGContextTranslateCTM(ctx,32+64*(n%16),992-64*(n/16));
        CGFloat scale=MIN(1.12,50/MAX(b.size.width,b.size.height));
        CGContextScaleCTM(ctx,scale,scale);
        CGPoint point={-CGRectGetMidX(b),-CGRectGetMidY(b)};
        CTFontDrawGlyphs(font,&g,&point,1,ctx);
        CGContextRestoreGState(ctx);
    }
    CFRelease(font);
    }
    unsigned char *src=CGBitmapContextGetData(ctx);
    NSMutableData *pixels=[NSMutableData dataWithLength:1024*1024*2];
    unsigned char *dst=pixels.mutableBytes;
    for(int y=0;y<1024;y++)for(int x=0;x<1024;x++){
        int i=y*1024+x,sum=0;
        for(int a=-6;a<=6;a+=2)for(int b=-6;b<=6;b+=2)
            if(((x+a)>>6)==(x>>6)&&((y+b)>>6)==(y>>6))sum+=src[i+a+b*1024];
        dst[i*2]=src[i]; dst[i*2+1]=sum/49;
    }
    CGContextRelease(ctx);
    atlas=[gpu newTextureWithDescriptor:[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRG8Unorm width:1024 height:1024 mipmapped:NO]];
    [atlas replaceRegion:MTLRegionMake2D(0,0,1024,1024) mipmapLevel:0 withBytes:dst bytesPerRow:2048];
    NSError *error=nil;
    NSString *code=[NSString stringWithContentsOfURL:[bundle URLForResource:@"Rain" withExtension:@"metal"] encoding:NSUTF8StringEncoding error:&error];
    id<MTLLibrary> lib=code?[gpu newLibraryWithSource:code options:nil error:&error]:nil;
    if(!lib){NSLog(@"Rain shader %@",error);return NO;}
    MTLRenderPipelineDescriptor *desc=[MTLRenderPipelineDescriptor new];
    desc.vertexFunction=[lib newFunctionWithName:@"screen"];
    desc.fragmentFunction=[lib newFunctionWithName:@"rain"];
    desc.colorAttachments[0].pixelFormat=MTLPixelFormatBGRA8Unorm;
    pipeline=[gpu newRenderPipelineStateWithDescriptor:desc error:&error];
    if(!pipeline)NSLog(@"Rain pipeline %@",error);
    desc.fragmentFunction=[lib newFunctionWithName:@"cachedRain"];
    cached=[gpu newRenderPipelineStateWithDescriptor:desc error:&error];
    cellPass=[gpu newComputePipelineStateWithFunction:[lib newFunctionWithName:@"makeCells"] error:&error];
    if(!cached||!cellPass)NSLog(@"Reference fallback: %@",error);
    desc.fragmentFunction=[lib newFunctionWithName:@"highlights"];
    extract=[gpu newRenderPipelineStateWithDescriptor:desc error:&error];
    desc.fragmentFunction=[lib newFunctionWithName:@"soften"];
    blur=[gpu newRenderPipelineStateWithDescriptor:desc error:&error];
    desc.fragmentFunction=[lib newFunctionWithName:@"finishRain"];
    combine=[gpu newRenderPipelineStateWithDescriptor:desc error:&error];
    if(!extract||!blur||!combine){NSLog(@"Bloom unavailable %@",error);return NO;}
    queue=[gpu newCommandQueue];
    seed=arc4random_uniform(1000000);
    return queue&&pipeline&&atlas&&count>0;
}
- (instancetype)initWithFrame:(NSRect)frame isPreview:(BOOL)preview {
    if(!(self=[super initWithFrame:frame isPreview:preview]))return nil;
    id<MTLDevice> gpu=MTLCreateSystemDefaultDevice();
    [self loadOptions];
    if(![self prepare:gpu])return nil;
    start=NSProcessInfo.processInfo.systemUptime;
    self.animationTimeInterval=1./60;
    surface=[[MTKView alloc]initWithFrame:self.bounds device:gpu];
    surface.paused=YES;
    surface.autoresizingMask=NSViewWidthSizable|NSViewHeightSizable;
    surface.delegate=self;
    [self addSubview:surface];
    return self;
}
- (int)targetFPS {
    NSProcessInfo *info=NSProcessInfo.processInfo;
    if(!mode && info.systemUptime>=powerCheck){
        powerCheck=info.systemUptime+5;
        CFTypeRef ps=IOPSCopyPowerSourcesInfo();
        if(ps){
            CFStringRef source=IOPSGetProvidingPowerSourceType(ps);
            onBattery=source&&CFEqual(source,CFSTR("Battery Power"));
            CFRelease(ps);
        }
    }
    return fpsFor(mode,onBattery||info.isLowPowerModeEnabled,info.thermalState>=NSProcessInfoThermalStateSerious,self.isPreview);
}
- (void)useReference:(BOOL)value {reference=value;locked=1;}
- (BOOL)usedCache {return usedCache;}
- (NSUInteger)submittedFrames {return submitted;}
- (void)animateOneFrame {
    double now=NSProcessInfo.processInfo.systemUptime;
    double dt=1./self.targetFPS;
    if(now+.002<nextFrame)return;
    nextFrame=(now-nextFrame>dt ? now : nextFrame)+dt;
    [surface draw];
}
- (id<MTLTexture>)bufferWidth:(NSUInteger)w height:(NSUInteger)h {
    MTLTextureDescriptor *desc=[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm width:w height:h mipmapped:NO];
    desc.usage=MTLTextureUsageShaderRead|MTLTextureUsageRenderTarget;
    desc.storageMode=MTLStorageModePrivate;
    return [queue.device newTextureWithDescriptor:desc];
}
- (void)drawPass:(id<MTLRenderPipelineState>)state command:(id<MTLCommandBuffer>)cmd
       into:(id<MTLTexture>)dst source:(id<MTLTexture>)src second:(id<MTLTexture>)other
       data:(const void *)data length:(NSUInteger)length {
    MTLRenderPassDescriptor *pass=[MTLRenderPassDescriptor renderPassDescriptor];
    pass.colorAttachments[0].texture=dst;
    pass.colorAttachments[0].loadAction=MTLLoadActionDontCare;
    pass.colorAttachments[0].storeAction=MTLStoreActionStore;
    id<MTLRenderCommandEncoder> enc=[cmd renderCommandEncoderWithDescriptor:pass];
    [enc setRenderPipelineState:state];
    if(state==cached)[enc setFragmentBuffer:cells offset:0 atIndex:1];
    if(length)[enc setFragmentBytes:data length:length atIndex:0];
    [enc setFragmentTexture:src atIndex:0];
    if(other)[enc setFragmentTexture:other atIndex:1];
    [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3];
    [enc endEncoding];
}
- (void)mtkView:(MTKView *)view drawableSizeWillChange:(CGSize)size {}
- (void)drawInMTKView:(MTKView *)view {
    id<CAMetalDrawable> d=view.currentDrawable;
    if(d)[self render:d.texture drawable:d time:NSProcessInfo.processInfo.systemUptime-start];
}
- (id<MTLCommandBuffer>)render:(id<MTLTexture>)target drawable:(id<CAMetalDrawable>)d time:(double)time {
    NSUInteger w=target.width,h=target.height;
    BOOL glow=values[4]>0;
    if(glow&&(scene.width!=w||scene.height!=h)){
        scene=[self bufferWidth:w height:h];
        bright=[self bufferWidth:(w+3)/4 height:(h+3)/4];
        temp=[self bufferWidth:(w+3)/4 height:(h+3)/4];
    }
    glow=glow&&scene&&bright&&temp;
    int offsets[]={0,190,96,111,111},counts[]={(int)count,66,94,2,16};
    float params[40]={time,self.isPreview?MIN(1.,w/1600.):1.,counts[charset],locked?1999:seed,
        values[0]*.01f,values[1]*.01f,values[2]*.01f,values[3],
        values[4]*.01f,values[5],values[6]*.01f,values[7],
        values[8],values[9]*.01f,offsets[charset],0,
        (tint>>16)/255.f,((tint>>8)&255)/255.f,(tint&255)/255.f,0};
    id<MTLCommandBuffer> cmd=[queue commandBuffer];
    // Indices 5–7 hold grid dimensions. Two extra vectors carry the palette.
    unsigned colors[]={themes[theme].accent,themes[theme].head};
    for(int c=0;c<2;c++)for(int ch=0;ch<3;ch++)
        params[32+c*4+ch]=((colors[c]>>(16-ch*8))&255)/255.f;
    params[35]=theme;
    // Reserve two border cells for the stagger and subpixel rounding.
    NSUInteger total=0;
    for(int i=0;i<3;i++){
        double step=params[7]*params[1]*(.38+.80*pow(.5*i,1.15));
        NSUInteger cols=ceil(w/(.78*step))+2,rows=ceil(h/step)+2;
        params[20+i*4]=total;params[21+i*4]=cols;params[22+i*4]=rows;
        total+=cols*rows;
    }
    usedCache=!reference&&cellPass&&cached&&total<=4194304;
    if(usedCache&&cells.length<total*16)
        cells=[queue.device newBufferWithLength:total*16 options:MTLResourceStorageModePrivate];
    usedCache=usedCache&&cells!=nil;
    if(usedCache){
        id<MTLComputeCommandEncoder> compute=[cmd computeCommandEncoder];
        [compute setComputePipelineState:cellPass];
        [compute setBytes:params length:sizeof params atIndex:0];
        [compute setBuffer:cells offset:0 atIndex:1];
        for(unsigned i=0;i<3;i++){
            [compute setBytes:&i length:sizeof i atIndex:2];
            [compute dispatchThreads:MTLSizeMake(params[21+4*i],params[22+4*i],1)
                threadsPerThreadgroup:MTLSizeMake(16,8,1)];
        }
        [compute endEncoding];
    }
    [self drawPass:usedCache?cached:pipeline command:cmd into:glow?scene:target source:atlas second:nil data:params length:sizeof params];
    if(glow){
        float x[]={1,0},y[]={0,1};
        [self drawPass:extract command:cmd into:bright source:scene second:nil data:NULL length:0];
        [self drawPass:blur command:cmd into:temp source:bright second:nil data:x length:sizeof x];
        [self drawPass:blur command:cmd into:bright source:temp second:nil data:y length:sizeof y];
        [self drawPass:combine command:cmd into:target source:scene second:bright data:params+8 length:sizeof(float)];
    }
    if(d)submitted++;
    if(d)[cmd presentDrawable:d];
    [cmd commit];
    return cmd;
}
@end
