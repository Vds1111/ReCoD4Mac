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
