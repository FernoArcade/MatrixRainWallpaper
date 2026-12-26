#import <ScreenSaver/ScreenSaver.h>
#import <MetalKit/MetalKit.h>
@interface ScreenSaverView (Render)
- (void)useReference:(BOOL)value;
- (BOOL)usedCache;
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
    BOOL extended=argc>1&&!strcmp(argv[1],"--thermal");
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
            [v useReference:YES];
            id<MTLCommandBuffer> baseline=[v render:tex drawable:nil time:i*.5];
            [baseline waitUntilCompleted];
            if(baseline.status!=MTLCommandBufferStatusCompleted)return 7;
            NSMutableData *ref=[NSMutableData dataWithLength:w*h*4];
            [tex getBytes:ref.mutableBytes bytesPerRow:w*4 fromRegion:MTLRegionMake2D(0,0,w,h) mipmapLevel:0];
            [v useReference:NO];
            id<MTLCommandBuffer> cmd=[v render:tex drawable:nil time:i*.5];
            [cmd waitUntilCompleted];
            if(cmd.status!=MTLCommandBufferStatusCompleted)return 2;
            NSBitmapImageRep *r=[[NSBitmapImageRep alloc]initWithBitmapDataPlanes:NULL pixelsWide:w pixelsHigh:h bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:w*4 bitsPerPixel:32];
            unsigned char *p=r.bitmapData;
            [tex getBytes:p bytesPerRow:w*4 fromRegion:MTLRegionMake2D(0,0,w,h) mipmapLevel:0];
            if(!v.usedCache){NSLog(@"Optimized renderer unavailable");return 8;}
            const unsigned char *q=ref.bytes;
            long long errorSum=0;
            int changed=0;
            for(int k=0;k<w*h*4;k++){
                int delta=abs((int)p[k]-q[k]);
                errorSum+=delta;
                changed+=delta>3;
            }
            NSLog(@"Alpha 3 vs 4, %dx%d t=%.1f: mean RGB difference %.5f/255, %d channels over 3",w,h,i*.5,errorSum/(3.*w*h),changed);
            if(changed>w*h*3/1000||errorSum>0.05*w*h*3){
                NSLog(@"Visual tolerance exceeded");return 9;
            }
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
        if(small)continue;
        // Alternate order to reduce warm-up bias. Use identical animation times.
        double ms[2]={0,0};
        for(int sample=0;sample<48;sample++)for(int pass=0;pass<2;pass++){@autoreleasepool{
            int version=(pass+sample)%2;
            [v useReference:version==0];
            id<MTLCommandBuffer> frame=[v render:tex drawable:nil time:sample/12.];
            [frame waitUntilCompleted];
            if(frame.status!=MTLCommandBufferStatusCompleted)return 10;
            if(sample>=8)ms[version]+=(frame.GPUEndTime-frame.GPUStartTime)*1000./40.;
        }}
        NSLog(@"Matched frames: Alpha 3 %.2f ms, Alpha 4 %.2f ms GPU/frame",ms[0],ms[1]);
        [v useReference:NO];
        NSProcessInfo *info=NSProcessInfo.processInfo;
        for(int cap=extended?60:30;cap<=60;cap+=15){
            double begin=info.systemUptime,now=begin,gpuTime=0,report=begin,windowGPU=0;
            int draws=0,windowDraws=0;
            while(now-begin<(extended?180:10)){@autoreleasepool{
                if(extended&&info.thermalState>=NSProcessInfoThermalStateSerious){
                    NSLog(@"Stopped early at thermal state %ld",(long)info.thermalState);return 11;
                }
                id<MTLCommandBuffer> frame=[v render:tex drawable:nil time:now-begin];
                [frame waitUntilCompleted];
                if(frame.status!=MTLCommandBufferStatusCompleted)return 6;
                double dt=frame.GPUEndTime-frame.GPUStartTime;
                gpuTime+=dt;windowGPU+=dt;draws++;windowDraws++;
                double delay=begin+draws/(double)cap-info.systemUptime;
                if(delay>0)[NSThread sleepForTimeInterval:delay];
                now=info.systemUptime;
                if(extended&&now-report>=15){
                    NSLog(@"%.0fs  %.1f FPS  %.2f ms GPU/frame  thermal state %ld",now-begin,windowDraws/(now-report),1000*windowGPU/windowDraws,(long)info.thermalState);
                    report=now;windowGPU=0;windowDraws=0;
                }
            }}
            NSLog(@"Alpha 4 offscreen 2560x1600, %d FPS cap: %.1f FPS, %.2f ms GPU/frame, %.1f%% GPU command time",cap,draws/(now-begin),1000*gpuTime/draws,100*gpuTime/(now-begin));
        }
    }
}return 0;}
