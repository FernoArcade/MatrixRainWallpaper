- (ScreenSaverDefaults *)preferences {
    return [ScreenSaverDefaults defaultsForModuleWithName:@"com.fernoarcade.matrixrainmetal"];
}
- (void)loadOptions {
    NSDictionary *saved=[[self preferences] dictionaryForKey:@"Appearance3"];
    for(int i=0;i<10;i++){
        NSNumber *n=saved[@(controls[i].key)];
        values[i]=bounded(i,[n isKindOfClass:NSNumber.class]?n.doubleValue:controls[i].initial);
    }
    values[7]=MAX(values[5],values[7]);
    mode=MIN(3,MAX(0,[saved[@"mode"] intValue]));
    charset=MIN(4,MAX(0,[saved[@"glyphs"] intValue]));
    locked=[saved[@"lock"] boolValue];
    tint=([saved[@"tint"] unsignedIntValue]&0xffffff)?:0x09ff42;
}
- (void)startAnimation {
    [self loadOptions];
    start=NSProcessInfo.processInfo.systemUptime;
    [super startAnimation];
}
- (BOOL)hasConfigureSheet { return YES; }
- (void)refreshOptions {
    BOOL original=!charset&&tint==0x09ff42;
    [rateMenu selectItemAtIndex:mode];
    [glyphMenu selectItemAtIndex:charset];
    seedBox.state=locked;
    hexField.stringValue=[NSString stringWithFormat:@"#%06X",tint];
    for(int i=0;i<10;i++){
        sliders[i].integerValue=values[i];
        readouts[i].stringValue=[NSString stringWithFormat:@"%d%s",values[i],controls[i].unit];
        original &= values[i]==controls[i].initial;
    }
    preset.stringValue=original?@"Original 1999":@"Custom";
}
- (void)adjust:(NSSlider *)sender {
    int i=(int)sender.tag;
    values[i]=bounded(i,sender.doubleValue);
    if(i==5)values[7]=MAX(values[5],values[7]);
    if(i==7)values[5]=MIN(values[5],values[7]);
    [self refreshOptions];
}
- (BOOL)readColor {
    NSString *hex=hexField.stringValue;
    if([hex hasPrefix:@"#"])hex=[hex substringFromIndex:1];
    NSScanner *scan=[NSScanner scannerWithString:hex];
    unsigned value=0;
    if(hex.length!=6||![scan scanHexInt:&value]||!scan.isAtEnd||!value){
        NSBeep();[hexField selectText:nil];return NO;
    }
    tint=value;return YES;
}
- (void)selectOption:(id)sender {
    if(sender==hexField&&![self readColor])return;
    mode=(int)rateMenu.indexOfSelectedItem;
    charset=(int)glyphMenu.indexOfSelectedItem;
    locked=seedBox.state==NSControlStateValueOn;
    [self refreshOptions];
}
- (void)restorePreset:(id)sender {
    mode=charset=locked=0;tint=0x09ff42;
    for(int i=0;i<10;i++)values[i]=controls[i].initial;
    [self refreshOptions];
}
- (void)finishOptions:(NSButton *)sender {
    if(sender.tag){
        if(![self readColor])return;
        NSMutableDictionary *state=[@{@"mode":@(mode),@"glyphs":@(charset),@"lock":@(locked),@"tint":@(tint)} mutableCopy];
        for(int i=0;i<10;i++)state[@(controls[i].key)]=@(values[i]);
        ScreenSaverDefaults *prefs=[self preferences];
        [prefs setObject:state forKey:@"Appearance3"];
        [prefs synchronize];
    } else {memcpy(values,previous,sizeof values);mode=oldMode;charset=oldCharset;locked=oldLocked;tint=oldTint;}
    [sheet.sheetParent endSheet:sheet returnCode:sender.tag?NSModalResponseOK:NSModalResponseCancel];
}
- (NSWindow *)configureSheet {
    [self loadOptions];
    oldMode=mode;oldCharset=charset;oldLocked=locked;oldTint=tint;
    memcpy(previous,values,sizeof values);
    if(!sheet){
        sheet=[[NSWindow alloc]initWithContentRect:NSMakeRect(0,0,482,554)
            styleMask:NSWindowStyleMaskTitled backing:NSBackingStoreBuffered defer:NO];
        sheet.title=@"Matrix Rain Metal";
        NSView *root=sheet.contentView;
        NSTextField *heading=[NSTextField labelWithString:@"Matrix Rain Metal"];
        heading.font=[NSFont boldSystemFontOfSize:19];
        heading.frame=NSMakeRect(24,508,240,26);
        [root addSubview:heading];
        preset=[NSTextField labelWithString:@""];
        preset.frame=NSMakeRect(270,510,186,20);
        preset.alignment=NSTextAlignmentRight;
        preset.textColor=NSColor.secondaryLabelColor;
        [root addSubview:preset];
        for(int i=0;i<10;i++){
            int y=470-30*i;
            NSTextField *label=[NSTextField labelWithString:@(controls[i].name)];
            label.frame=NSMakeRect(24,y,118,21);
            [root addSubview:label];
            NSSlider *s=[NSSlider sliderWithValue:values[i] minValue:controls[i].lo maxValue:controls[i].hi target:self action:@selector(adjust:)];
            s.tag=i; s.continuous=YES; s.frame=NSMakeRect(146,y,234,23);
            [s setAccessibilityLabel:label.stringValue];
            [root addSubview:s]; sliders[i]=s;
            NSTextField *r=[NSTextField labelWithString:@""];
            r.font=[NSFont monospacedDigitSystemFontOfSize:12 weight:NSFontWeightMedium];
            r.alignment=NSTextAlignmentRight;
            r.frame=NSMakeRect(382,y,74,20);
            [root addSubview:r]; readouts[i]=r;
        }
        for(int j=0;j<2;j++){
            NSTextField *caption=[NSTextField labelWithString:j?@"Characters":@"Frame rate"];
            caption.frame=NSMakeRect(24,158-j*34,112,20);[root addSubview:caption];
            NSPopUpButton *menu=[[NSPopUpButton alloc]initWithFrame:NSMakeRect(142,155-j*34,165,27) pullsDown:NO];
            [menu addItemsWithTitles:j?@[@"Matrix Code",@"Katakana",@"ASCII",@"Binary",@"Hexadecimal"]:@[@"Automatic",@"30 FPS",@"60 FPS",@"45 FPS"]];
            menu.target=self;menu.action=@selector(selectOption:);
            [menu setAccessibilityLabel:caption.stringValue];
            [root addSubview:menu];if(j)glyphMenu=menu;else rateMenu=menu;
        }
        seedBox=[NSButton checkboxWithTitle:@"Repeat pattern" target:self action:@selector(selectOption:)];
        seedBox.frame=NSMakeRect(319,156,144,24);[root addSubview:seedBox];
        hexField=[[NSTextField alloc]initWithFrame:NSMakeRect(320,122,134,24)];
        hexField.target=self;hexField.action=@selector(selectOption:);
        [hexField setAccessibilityLabel:@"Rain color hex code"];[root addSubview:hexField];
        NSTextField *hint=[NSTextField labelWithString:@"Auto: 30 FPS on battery, in Low Power Mode or under thermal stress."];
        hint.font=[NSFont systemFontOfSize:11];hint.textColor=NSColor.secondaryLabelColor;
        hint.frame=NSMakeRect(24,84,443,20);[root addSubview:hint];
        NSBox *line=[NSBox new]; line.boxType=NSBoxSeparator;
        line.frame=NSMakeRect(24,69,434,1); [root addSubview:line];
        for(int j=0;j<3;j++){
            NSButton *b=[NSButton buttonWithTitle:@[@"Restore Original 1999",@"Cancel",@"Save"][j] target:self action:j?@selector(finishOptions:):@selector(restorePreset:)];
            b.frame=NSMakeRect(j?182+94*j:17,17,j?94:186,34);
            b.tag=j==2;
            if(j)b.keyEquivalent=j==2?@"\r":@"\033";
            [root addSubview:b];
        }
    }
    [self refreshOptions];
    return sheet;
}
