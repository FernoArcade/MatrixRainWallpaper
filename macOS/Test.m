#import <ScreenSaver/ScreenSaver.h>
#import <MetalKit/MetalKit.h>
@interface ScreenSaverView (Render)
- (id<MTLCommandBuffer>)render:(id<MTLTexture>)target drawable:(id<CAMetalDrawable>)d time:(double)time;
@end
int main(){@autoreleasepool{
    NSBundle *b=[NSBundle bundleWithPath:[NSFileManager.defaultManager.currentDirectoryPath stringByAppendingPathComponent:@"Matrix Rain Metal.saver"]];
    id<MTLDevice> gpu=MTLCreateSystemDefaultDevice();
    if(!gpu){NSLog(@"No Metal device available to this process.");return 4;} NSLog(@"%@",gpu.name);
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
                lit+=p[j+1]>32;
            }
            NSData *png=[r representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            NSLog(@"%d px, %d lit",w,lit);
            if(lit<w*h/100||[prev isEqual:png])return 3;
            prev=png;
            [png writeToFile:small?@"Small.png":@"Frame.png" atomically:YES];
        }
    }
}return 0;}
