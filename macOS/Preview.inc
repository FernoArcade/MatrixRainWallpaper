@interface RainPreview : NSObject <NSWindowDelegate>
@property(strong) ScreenSaverView *rain;
@property(strong) NSWindow *window;
@property(strong) NSTextField *stats;
@end
@implementation RainPreview
- (void)options:(id)sender {
    [self.window beginSheet:self.rain.configureSheet completionHandler:nil];
}
- (void)windowWillClose:(NSNotification *)note { [NSApp terminate:nil]; }
- (void)run:(Class)cls {
    self.window=[[NSWindow alloc]initWithContentRect:NSMakeRect(0,0,920,566) styleMask:NSWindowStyleMaskTitled|NSWindowStyleMaskClosable|NSWindowStyleMaskResizable backing:NSBackingStoreBuffered defer:NO];
    self.window.title=@"CODEFALL // 99   •   1999 nostalgia. 2077 attitude.   •   Beta 1";
    self.window.minSize=NSMakeSize(520,360);
    self.window.releasedWhenClosed=NO;
    self.window.delegate=self;
    self.rain=[[cls alloc]initWithFrame:NSMakeRect(0,48,920,518) isPreview:NO];
    if(!self.rain){NSLog(@"Renderer failed to load");exit(1);}
    self.rain.autoresizingMask=NSViewWidthSizable|NSViewHeightSizable;
    [self.window.contentView addSubview:self.rain];
    NSButton *button=[NSButton buttonWithTitle:@"Settings…" target:self action:@selector(options:)];
    button.frame=NSMakeRect(796,7,112,34);
    button.autoresizingMask=NSViewMinXMargin;
    button.keyEquivalent=@",";
    [self.window.contentView addSubview:button];
    self.stats=[NSTextField labelWithString:@"Measuring preview…"];
    self.stats.frame=NSMakeRect(18,13,380,21);
    self.stats.font=[NSFont monospacedDigitSystemFontOfSize:12 weight:NSFontWeightMedium];
    [self.window.contentView addSubview:self.stats];
    [self.window center]; [self.window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
    __block double last=NSProcessInfo.processInfo.systemUptime;
    __block NSUInteger frames=0;
    NSTimer *timer=[NSTimer timerWithTimeInterval:1./60 repeats:YES block:^(NSTimer *timer){
        [self.rain animateOneFrame];
        double now=NSProcessInfo.processInfo.systemUptime;

        if(now-last>=1){
            NSUInteger current=[[self.rain valueForKey:@"submittedFrames"] unsignedIntegerValue];
            self.stats.stringValue=[NSString stringWithFormat:@"Preview   %.1f draws/s   •   Target %@",(current-frames)/(now-last),[self.rain valueForKey:@"targetFPS"]];
            frames=current;last=now;
        }
    }];
    [NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];
    [NSApp run];
}
@end
