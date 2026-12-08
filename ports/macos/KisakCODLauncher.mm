#import <Cocoa/Cocoa.h>

@interface LauncherDelegate : NSObject <NSApplicationDelegate>
@property (strong) NSWindow *window;
@property (strong) NSTextField *statusLabel;
@property (strong) NSTextField *pathField;
@property (strong) NSPopUpButton *modPopup;
@property (strong) NSTextView *botNamesView;
@property (strong) NSButton *botAutoCheck;
@end

@implementation LauncherDelegate

- (NSString *)homeSaveDir {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *dir = [NSHomeDirectory() stringByAppendingPathComponent:@"Documents/KisakCOD"];
    [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    [fm createDirectoryAtPath:[dir stringByAppendingPathComponent:@"Mods"] withIntermediateDirectories:YES attributes:nil error:nil];
    [fm createDirectoryAtPath:[dir stringByAppendingPathComponent:@"usermaps"] withIntermediateDirectories:YES attributes:nil error:nil];
    [fm createDirectoryAtPath:[dir stringByAppendingPathComponent:@"players"] withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *destBW = [dir stringByAppendingPathComponent:@"Mods/BotWarfare"];
    NSString *bundledBW = [[[NSBundle mainBundle] resourcePath] stringByAppendingPathComponent:@"Mods/BotWarfare"];
    if (![fm fileExistsAtPath:destBW] && [fm fileExistsAtPath:bundledBW]) {
        [fm copyItemAtPath:bundledBW toPath:destBW error:nil];
    }
    if ([fm fileExistsAtPath:destBW]) {
        NSString *sd = [destBW stringByAppendingPathComponent:@"scriptdata"];
        [fm createDirectoryAtPath:sd withIntermediateDirectories:YES attributes:nil error:nil];
        NSString *wpLink = [sd stringByAppendingPathComponent:@"waypoints"];
        NSString *wpReal = [destBW stringByAppendingPathComponent:@"waypoints"];
        if (![fm fileExistsAtPath:wpLink] && [fm fileExistsAtPath:wpReal]) {
            [fm createSymbolicLinkAtPath:wpLink withDestinationPath:wpReal error:nil];
        }
    }
    return dir;
}

- (NSString *)resolveGamePath:(NSString *)selected {
    if (selected.length == 0) return nil;
    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray *candidates = @[
        selected,
        [selected stringByAppendingPathComponent:@"Call of Duty 4 Data"],
        [selected stringByAppendingPathComponent:@"Contents/Resources/Call of Duty 4 Data"],
        [selected stringByAppendingPathComponent:@"GameData"]
    ];
    for (NSString *c in candidates) {
        if ([fm fileExistsAtPath:[c stringByAppendingPathComponent:@"main"]] &&
            [fm fileExistsAtPath:[c stringByAppendingPathComponent:@"zone"]]) {
            return c;
        }
    }
    return nil;
}

- (NSString *)autoDetectGamePath {
    NSString *bundled = [[[NSBundle mainBundle] resourcePath] stringByAppendingPathComponent:@"GameData"];
    if ([self resolveGamePath:bundled]) return [self resolveGamePath:bundled];
    NSArray *common = @[
        @"/Applications/Call of Duty 4",
        @"/Applications/Call of Duty 4/Call of Duty 4 Multiplayer.app",
        [NSHomeDirectory() stringByAppendingPathComponent:@"Applications/Call of Duty 4"],
        [NSHomeDirectory() stringByAppendingPathComponent:@"Desktop/Call of Duty 4"],
        [NSHomeDirectory() stringByAppendingPathComponent:@"Downloads/Call of Duty 4"]
    ];
    for (NSString *p in common) {
        NSString *r = [self resolveGamePath:p];
        if (r) return r;
    }
    return nil;
}

- (NSString *)botNamesPath {
    NSString *modDir = [[self homeSaveDir] stringByAppendingPathComponent:@"Mods/BotWarfare"];
    [[NSFileManager defaultManager] createDirectoryAtPath:modDir withIntermediateDirectories:YES attributes:nil error:nil];
    return [modDir stringByAppendingPathComponent:@"botnames.txt"];
}

- (void)updateStatus {
    if ([self resolveGamePath:self.pathField.stringValue]) {
        self.statusLabel.stringValue = @"Ready! CoD4 game files detected. Customize bot names below and click Launch.";
        self.statusLabel.textColor = [NSColor systemGreenColor];
    } else {
        self.statusLabel.stringValue = @"First-Time Setup: Click 'Choose Folder…' and select your Call of Duty 4 folder (Mac or PC).";
        self.statusLabel.textColor = [NSColor systemOrangeColor];
    }
}
- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
    NSString *homeDir = [self homeSaveDir];
    self.window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 580, 500)
                                              styleMask:(NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable)
                                                backing:NSBackingStoreBuffered defer:NO];
    [self.window setTitle:@"KisakCOD-MP — Native Apple Silicon Launcher"];
    [self.window center];
    NSView *cv = [self.window contentView];

    NSTextField *header = [NSTextField labelWithString:@"Call of Duty 4: Modern Warfare — Native macOS (arm64 + Metal)"];
    header.font = [NSFont boldSystemFontOfSize:14];
    header.frame = NSMakeRect(20, 458, 540, 22);
    [cv addSubview:header];

    self.statusLabel = [NSTextField labelWithString:@""];
    self.statusLabel.font = [NSFont systemFontOfSize:12];
    self.statusLabel.frame = NSMakeRect(20, 434, 540, 18);
    [cv addSubview:self.statusLabel];

    NSTextField *pathLbl = [NSTextField labelWithString:@"Step 1 — Call of Duty 4 Folder (supports 32-bit Mac & Windows PC installs):"];
    pathLbl.frame = NSMakeRect(20, 404, 540, 18);
    [cv addSubview:pathLbl];

    self.pathField = [[NSTextField alloc] initWithFrame:NSMakeRect(20, 374, 410, 24)];
    self.pathField.editable = NO;
    self.pathField.placeholderString = @"No CoD4 folder selected yet — click Choose Folder…";
    [cv addSubview:self.pathField];

    NSString *cfgFile = [homeDir stringByAppendingPathComponent:@"gamepath.txt"];
    NSString *saved = [[NSString stringWithContentsOfFile:cfgFile encoding:NSUTF8StringEncoding error:nil]
                       stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *initial = [self resolveGamePath:saved] ?: [self autoDetectGamePath];
    if (initial) {
        self.pathField.stringValue = initial;
        [initial writeToFile:cfgFile atomically:YES encoding:NSUTF8StringEncoding error:nil];
    }

    NSButton *browseBtn = [NSButton buttonWithTitle:@"Choose Folder…" target:self action:@selector(chooseFolder:)];
    browseBtn.frame = NSMakeRect(438, 371, 124, 30);
    [cv addSubview:browseBtn];

    NSTextField *modLbl = [NSTextField labelWithString:@"Step 2 — Launch Mode:"];
    modLbl.frame = NSMakeRect(20, 336, 155, 20);
    [cv addSubview:modLbl];

    self.modPopup = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(175, 332, 255, 26) pullsDown:NO];
    [self.modPopup addItemWithTitle:@"Bot Warfare (Mods/BotWarfare)"];
    [self.modPopup addItemWithTitle:@"Vanilla Multiplayer (No Mod)"];
    NSString *bwDir = [homeDir stringByAppendingPathComponent:@"Mods/BotWarfare"];
    [[NSFileManager defaultManager] createDirectoryAtPath:bwDir withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *persistIwd = [bwDir stringByAppendingPathComponent:@"zz_mac_persist.iwd"];
    NSData *iwdData = [[NSData alloc] initWithBase64EncodedString:@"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" options:0];
    [iwdData writeToFile:persistIwd atomically:YES];
    // Auto-install Level 55 + All Camos mpdata if profile has no mpdata yet
    {
        NSString *default_mpdata_b64 = @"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";
        NSData *mpBytes = [[NSData alloc] initWithBase64EncodedString:default_mpdata_b64 options:0];
        NSString *profilesDir = [homeDir stringByAppendingPathComponent:@"players/profiles"];
        NSArray *profs = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:profilesDir error:nil];
        if (!profs || profs.count == 0) {
            NSString *defProf = [profilesDir stringByAppendingPathComponent:@"Player"];
            [[NSFileManager defaultManager] createDirectoryAtPath:defProf withIntermediateDirectories:YES attributes:nil error:nil];
            [mpBytes writeToFile:[defProf stringByAppendingPathComponent:@"mpdata"] atomically:YES];
            [@"Player\n" writeToFile:[profilesDir stringByAppendingPathComponent:@"active.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
        } else {
            for (NSString *pName in profs) {
                NSString *pFile = [[profilesDir stringByAppendingPathComponent:pName] stringByAppendingPathComponent:@"mpdata"];
                if (![[NSFileManager defaultManager] fileExistsAtPath:pFile]) {
                    [mpBytes writeToFile:pFile atomically:YES];
                }
            }
        }
    }
    NSString *modsDir = [homeDir stringByAppendingPathComponent:@"Mods"];
    for (NSString *m in [[NSFileManager defaultManager] contentsOfDirectoryAtPath:modsDir error:nil]) {
        if (![m hasPrefix:@"."] && ![m isEqualToString:@"BotWarfare"]) {
            [self.modPopup addItemWithTitle:[NSString stringWithFormat:@"Mods/%@", m]];
        }
    }
    [cv addSubview:self.modPopup];

    self.botAutoCheck = [NSButton checkboxWithTitle:@"Auto-fill lobby with bots" target:nil action:nil];
    self.botAutoCheck.state = NSControlStateValueOn;
    self.botAutoCheck.frame = NSMakeRect(20, 302, 260, 20);
    [cv addSubview:self.botAutoCheck];

    NSTextField *botLbl = [NSTextField labelWithString:@"Step 3 — Custom Bot Names (one per line — saved automatically):"];
    botLbl.frame = NSMakeRect(20, 274, 540, 18);
    [cv addSubview:botLbl];

    NSScrollView *scroll = [[NSScrollView alloc] initWithFrame:NSMakeRect(20, 68, 540, 198)];
    scroll.hasVerticalScroller = YES;
    scroll.borderType = NSBezelBorder;
    self.botNamesView = [[NSTextView alloc] initWithFrame:NSMakeRect(0, 0, 520, 198)];
    self.botNamesView.font = [NSFont monospacedSystemFontOfSize:12 weight:NSFontWeightRegular];
    NSString *existingNames = [NSString stringWithContentsOfFile:[self botNamesPath] encoding:NSUTF8StringEncoding error:nil];
    if (existingNames.length == 0) {
        existingNames = @"Soap\nPrice\nGaz\nGhost\nRoach\nGriggs\nVasquez\nNikolai\nKamarov\nMacMillan\nWallcroft\nGriffen\nAl-Asad\nZakhaev\nMakarov\nYuri\nSandman\nFrost\n";
    }
    self.botNamesView.string = existingNames;
    scroll.documentView = self.botNamesView;
    [cv addSubview:scroll];

    NSButton *openSavesBtn = [NSButton buttonWithTitle:@"Open Saves & Usermaps Folder" target:self action:@selector(openSaves:)];
    openSavesBtn.frame = NSMakeRect(20, 20, 230, 32);
    [cv addSubview:openSavesBtn];

    NSButton *launchBtn = [NSButton buttonWithTitle:@"Launch KisakCOD-MP" target:self action:@selector(launchGame:)];
    launchBtn.bezelStyle = NSBezelStyleRounded;
    launchBtn.keyEquivalent = @"\r";
    launchBtn.frame = NSMakeRect(380, 20, 180, 32);
    [cv addSubview:launchBtn];

    [self updateStatus];
    [self.window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
}

- (void)chooseFolder:(id)sender {
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.canChooseFiles = YES;
    panel.canChooseDirectories = YES;
    panel.allowsMultipleSelection = NO;
    panel.message = @"Select your Call of Duty 4 folder (contains 'main' and 'zone') or Call of Duty 4.app";
    if ([panel runModal] == NSModalResponseOK) {
        NSString *resolved = [self resolveGamePath:panel.URL.path];
        if (resolved) {
            self.pathField.stringValue = resolved;
            [resolved writeToFile:[[self homeSaveDir] stringByAppendingPathComponent:@"gamepath.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
            [self updateStatus];
        } else {
            NSAlert *alert = [[NSAlert alloc] init];
            alert.messageText = @"Call of Duty 4 Files Not Found";
            alert.informativeText = @"Please select the folder containing 'main' and 'zone' (either the 32-bit Mac Call of Duty 4 folder or Windows PC install).";
            [alert runModal];
        }
    }
}

- (void)openSaves:(id)sender {
    [[NSWorkspace sharedWorkspace] openURL:[NSURL fileURLWithPath:[self homeSaveDir]]];
}

- (void)launchGame:(id)sender {
    NSString *gamePath = [self resolveGamePath:self.pathField.stringValue];
    if (!gamePath) {
        [self chooseFolder:nil];
        gamePath = [self resolveGamePath:self.pathField.stringValue];
        if (!gamePath) return;
    }
    NSMutableArray *cleanLines = [NSMutableArray array];
    for (NSString *line in [self.botNamesView.string componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
        NSString *t = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (t.length > 0) [cleanLines addObject:t];
    }
    NSString *finalNames = [[cleanLines componentsJoinedByString:@"\n"] stringByAppendingString:@"\n"];
    [finalNames writeToFile:[self botNamesPath] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    NSString *sdDir = [[self homeSaveDir] stringByAppendingPathComponent:@"Mods/BotWarfare/scriptdata"];
    [[NSFileManager defaultManager] createDirectoryAtPath:sdDir withIntermediateDirectories:YES attributes:nil error:nil];
    [finalNames writeToFile:[sdDir stringByAppendingPathComponent:@"botnames.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
    NSString *wpDir = [[self homeSaveDir] stringByAppendingPathComponent:@"Mods/BotWarfare/waypoints"];
    [[NSFileManager defaultManager] createDirectoryAtPath:wpDir withIntermediateDirectories:YES attributes:nil error:nil];
    [finalNames writeToFile:[wpDir stringByAppendingPathComponent:@"botnames.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];

    NSString *bin = [[[NSBundle mainBundle] executablePath].stringByDeletingLastPathComponent stringByAppendingPathComponent:@"kisakcod_mp_host"];
    setenv("KISAK_INSTALL_PATH", gamePath.UTF8String, 1);
    setenv("KISAK_HOME_PATH", [self homeSaveDir].UTF8String, 1);
    NSInteger hz = [NSScreen mainScreen].maximumFramesPerSecond;
    NSString *fpsStr = [NSString stringWithFormat:@"%ld", (long)(hz >= 120 ? 120 : 60)];
    setenv("KISAK_MAX_FPS", fpsStr.UTF8String, 1);

    NSMutableArray *args = [NSMutableArray arrayWithObjects:
        @"+set", @"dedicated", @"0", @"+set", @"onlinegame", @"1", @"+set", @"xblive_rankedmatch", @"1", @"+set", @"xblive_privatematch", @"0", @"+set", @"scr_forcerankedmatch", @"1",
        @"+set", @"sv_maxclients", @"18", @"+set", @"sv_fps", @"30",
        @"+set", @"com_maxfps", @"60", @"+set", @"cl_maxpackets", @"60", @"+set", @"r_dof_enable", @"0", @"+set", @"cg_drawFPS", @"0", @"+set", @"cg_drawSnapshot", @"0", nil];
    NSString *selMod = self.modPopup.titleOfSelectedItem;
    if ([selMod hasPrefix:@"Bot Warfare"]) {
        [args addObjectsFromArray:@[@"+set", @"fs_game", @"Mods/BotWarfare"]];
    } else if ([selMod hasPrefix:@"Mods/"]) {
        [args addObjectsFromArray:@[@"+set", @"fs_game", selMod]];
    }
    if (self.botAutoCheck.state == NSControlStateValueOn) {
        [args addObjectsFromArray:@[@"+set", @"bots_manage_fill", @"11", @"+set", @"bots_manage_fill_mode", @"0"]];
    }
    NSString *profDir = [[self homeSaveDir] stringByAppendingPathComponent:@"players/profiles"];
    NSString *prof = [[NSString stringWithContentsOfFile:[profDir stringByAppendingPathComponent:@"active.txt"] encoding:NSUTF8StringEncoding error:nil] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (prof.length == 0) {
        for (NSString *entry in [[NSFileManager defaultManager] contentsOfDirectoryAtPath:profDir error:nil]) {
            BOOL isDir = NO;
            if (![entry hasPrefix:@"."] && [[NSFileManager defaultManager] fileExistsAtPath:[profDir stringByAppendingPathComponent:entry] isDirectory:&isDir] && isDir) {
                prof = entry;
                break;
            }
        }
    }
    if (prof.length > 0) {
        setenv("KISAK_AUTO_PROFILE", prof.UTF8String, 1);
        [args addObjectsFromArray:@[@"+set", @"ui_playerProfileAlreadyChosen", @"1"]];
    }
    NSTask *task = [[NSTask alloc] init];
    task.executableURL = [NSURL fileURLWithPath:bin];
    task.arguments = args;
    [task launchAndReturnError:nil];
    [NSApp terminate:nil];
}

@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        LauncherDelegate *del = [[LauncherDelegate alloc] init];
        app.delegate = del;
        [app run];
    }
    return 0;
}
