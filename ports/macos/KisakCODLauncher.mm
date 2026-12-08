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
