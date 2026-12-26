#import <ScreenSaver/ScreenSaver.h>
#import <MetalKit/MetalKit.h>
#import <CoreText/CoreText.h>
@interface FAMetalRain : ScreenSaverView <MTKViewDelegate>
@end
@implementation FAMetalRain {
    MTKView *surface;
    id<MTLCommandQueue> queue;
    id<MTLRenderPipelineState> pipeline;
    id<MTLTexture> atlas;
    float count,seed;
    double start;
}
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
    for(int i=1;i<CTFontGetGlyphCount(font)&&count<256;i++){
        CGGlyph g=i;
        CGRect b=CTFontGetBoundingRectsForGlyphs(font,0,&g,NULL,1);
        if(b.size.height<2||b.size.width<1)continue;
        int n=count++;
        CGContextSaveGState(ctx);
        CGContextTranslateCTM(ctx,32+64*(n%16),992-64*(n/16));
        CGFloat scale=MIN(1.12,50/MAX(b.size.width,b.size.height));
        CGContextScaleCTM(ctx,scale,scale);
        CGPoint point={-CGRectGetMidX(b),-CGRectGetMidY(b)};
        CTFontDrawGlyphs(font,&g,&point,1,ctx);
        CGContextRestoreGState(ctx);
    }
    CFRelease(font);
    unsigned char *src=CGBitmapContextGetData(ctx);
    NSMutableData *pixels=[NSMutableData dataWithLength:1024*1024*2];
    unsigned char *dst=pixels.mutableBytes;
    for(int y=0;y<64*ceil(count/16.);y++)for(int x=0;x<1024;x++){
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
    queue=[gpu newCommandQueue];
    seed=arc4random_uniform(1000000);
    return queue&&pipeline&&atlas&&count>0;
}
- (instancetype)initWithFrame:(NSRect)frame isPreview:(BOOL)preview {
    if(!(self=[super initWithFrame:frame isPreview:preview]))return nil;
    id<MTLDevice> gpu=MTLCreateSystemDefaultDevice();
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
- (void)animateOneFrame { [surface draw]; }
- (void)mtkView:(MTKView *)view drawableSizeWillChange:(CGSize)size {}
- (void)drawInMTKView:(MTKView *)view {
    id<CAMetalDrawable> d=view.currentDrawable;
    if(d)[self render:d.texture drawable:d time:NSProcessInfo.processInfo.systemUptime-start];
}
- (id<MTLCommandBuffer>)render:(id<MTLTexture>)target drawable:(id<CAMetalDrawable>)d time:(double)time {
    MTLRenderPassDescriptor *pass=[MTLRenderPassDescriptor renderPassDescriptor];
    pass.colorAttachments[0].texture=target;
    pass.colorAttachments[0].loadAction=MTLLoadActionDontCare;
    pass.colorAttachments[0].storeAction=MTLStoreActionStore;
    id<MTLCommandBuffer> cmd=[queue commandBuffer];
    id<MTLRenderCommandEncoder> enc=[cmd renderCommandEncoderWithDescriptor:pass];
    [enc setRenderPipelineState:pipeline];
    float params[]={time,self.isPreview?MIN(1.,target.width/1600.):1.,count,seed};
    [enc setFragmentBytes:params length:sizeof(params) atIndex:0];
    [enc setFragmentTexture:atlas atIndex:0];
    [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3];
    [enc endEncoding];
    if(d)[cmd presentDrawable:d];
    [cmd commit];
    return cmd;
}
@end
