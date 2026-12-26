#import <ScreenSaver/ScreenSaver.h>
#import <MetalKit/MetalKit.h>
@interface ScreenSaverView (Render)
- (id<MTLCommandBuffer>)render:(id<MTLTexture>)target drawable:(id<CAMetalDrawable>)d time:(double)time;
@end
#include "Preview.inc"
int main(int argc,char **argv){@autoreleasepool{
    NSBundle *b=[NSBundle bundleWithPath:[NSFileManager.defaultManager.currentDirectoryPath stringByAppendingPathComponent:@"Matrix Rain Metal.saver"]];
    id<MTLDevice> gpu=MTLCreateSystemDefaultDevice();
    if(!gpu){NSLog(@"No Metal device available to this process.");return 4;} NSLog(@"%@",gpu.name);
    [NSApplication sharedApplication];
    if(argc>1&&!strcmp(argv[1],"--preview")){
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        [[RainPreview new] run:b.principalClass];return 0;
    }
    for(int small=0;small<2;small++){
        int w=small?480:2560,h=small?270:1600;
        ScreenSaverView *v=[[b.principalClass alloc]initWithFrame:NSMakeRect(0,0,w,h) isPreview:small];
        if(!v)return 1;
        id<MTLTexture> tex=[gpu newTextureWithDescriptor:({
            MTLTextureDescriptor *desc=[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm width:w height:h mipmapped:NO];
            desc.usage=MTLTextureUsageRenderTarget;
            desc.storageMode=MTLStorageModeShared;
            desc;
        })];
        if(!v.hasConfigureSheet||!v.configureSheet)return 5;
        NSData *prev=nil;
        for(int i=0;i<2;i++){
            id<MTLCommandBuffer> cmd=[v render:tex drawable:nil time:i*.5];
            [cmd waitUntilCompleted];
            if(cmd.status!=MTLCommandBufferStatusCompleted)return 2;
            NSBitmapImageRep *r=[[NSBitmapImageRep alloc]initWithBitmapDataPlanes:NULL pixelsWide:w pixelsHigh:h bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:w*4 bitsPerPixel:32];
            unsigned char *p=r.bitmapData;
            [tex getBytes:p bytesPerRow:w*4 fromRegion:MTLRegionMake2D(0,0,w,h) mipmapLevel:0];
            int lit=0;
            for(int j=0;j<w*h*4;j+=4){
                unsigned char blue=p[j];p[j]=p[j+2];p[j+2]=blue;
                lit+=MAX(p[j],MAX(p[j+1],p[j+2]))>8;
            }
            NSData *png=[r representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            NSLog(@"%d px, %d lit",w,lit);
            if(lit<5||[prev isEqual:png])return 3;
            prev=png;
            [png writeToFile:small?@"Small.png":@"Frame.png" atomically:YES];
        }
        if(!small)for(int cap=30;cap<=60;cap+=30){
            double begin=NSProcessInfo.processInfo.systemUptime,now=begin,gpuTime=0;
            int draws=0;
            while(now-begin<10){@autoreleasepool{
                double tick=NSProcessInfo.processInfo.systemUptime;
                id<MTLCommandBuffer> frame=[v render:tex drawable:nil time:tick-begin];
                [frame waitUntilCompleted];
                if(frame.status!=MTLCommandBufferStatusCompleted)return 6;
                gpuTime+=frame.GPUEndTime-frame.GPUStartTime;
                draws++;
                double delay=begin+draws/(double)cap-NSProcessInfo.processInfo.systemUptime;
                if(delay>0)[NSThread sleepForTimeInterval:delay];
                now=NSProcessInfo.processInfo.systemUptime;
            }}
            NSLog(@"Offscreen 2560x1600, 10 seconds, capped at %d FPS: %.1f FPS, %.2f ms GPU/frame, %.1f%% of elapsed time in GPU commands",cap,draws/(now-begin),1000*gpuTime/draws,100*gpuTime/(now-begin));
        }
    }
}return 0;}
