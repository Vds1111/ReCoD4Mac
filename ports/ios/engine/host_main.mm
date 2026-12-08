#import <Cocoa/Cocoa.h>
#import <Metal/Metal.h>
#import <QuartzCore/CAMetalLayer.h>
#include <pthread.h>
#include <cstdio>
#include <cstdlib>
#include <string>
#include <unistd.h>
#include "../../../src/ui/keycodes.h"

int KisakApple_RunEngine(const char *commandLine);
void KisakApple_SetRenderWindow(void *view, int width, int height);
extern "C" void KisakApple_MacKeyEvent(int key, int down);
extern "C" void KisakApple_MacCharEvent(int ch);
extern "C" void Kisak_FlushStatsNow();
extern "C" void KisakApple_MacMouseMove(int x, int y, int dx, int dy);

static int MapMacKeyCode(unsigned short kc, NSString *chars) {
    switch (kc) {
        case 0x35: return K_ESCAPE;
        case 0x30: return K_TAB;
        case 0x24: case 0x4C: return K_ENTER;
        case 0x31: return K_SPACE;
        case 0x33: return K_BACKSPACE;
        case 0x75: return K_DEL;
        case 0x7E: return K_UPARROW;
        case 0x7D: return K_DOWNARROW;
        case 0x7B: return K_LEFTARROW;
        case 0x7C: return K_RIGHTARROW;
        case 0x7A: return K_F1;
        case 0x78: return K_F2;
        case 0x63: return K_F3;
        case 0x76: return K_F4;
        case 0x60: return K_F5;
        case 0x61: return K_F6;
        case 0x62: return K_F7;
        case 0x64: return K_F8;
        case 0x65: return K_F9;
        case 0x6D: return K_F10;
        case 0x67: return K_F11;
        case 0x6F: return K_F12;
        case 0x32: return '~';
        default: break;
    }
    if (chars.length > 0) {
        unichar c = [chars characterAtIndex:0];
        if (c >= 'A' && c <= 'Z') c = c - 'A' + 'a';
        if (c >= 32 && c < 127) return (int)c;
    }
    return 0;
}

@interface KISMacMetalView : NSView <NSWindowDelegate>
@property(nonatomic, assign) float virtX;
@property(nonatomic, assign) float virtY;
@end

@implementation KISMacMetalView
- (instancetype)initWithFrame:(NSRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.wantsLayer = YES;
        CAMetalLayer *layer = [CAMetalLayer layer];
        layer.displaySyncEnabled = NO;
    layer.device = MTLCreateSystemDefaultDevice();
        layer.pixelFormat = MTLPixelFormatBGRA8Unorm;
        layer.framebufferOnly = YES;
        layer.contentsScale = 1.0;
        self.layer = layer;
        _virtX = 720.0f;
        _virtY = 450.0f;
    }
    return self;
}
- (CALayer *)makeBackingLayer { return [CAMetalLayer layer]; }
- (BOOL)acceptsFirstResponder { return YES; }

- (void)hideSystemCursorForever {
    if (self.window.isKeyWindow) {
        CGAssociateMouseAndMouseCursorPosition(false);
        [NSCursor hide];
        NSRect wr = [self.window convertRectToScreen:self.bounds];
        CGDisplayMoveCursorToPoint(CGMainDisplayID(), CGPointMake(NSMidX(wr), NSScreen.screens.firstObject.frame.size.height - NSMidY(wr)));
    }
}
- (void)windowDidBecomeKey:(NSNotification *)note { [self hideSystemCursorForever]; }
- (void)windowDidResignKey:(NSNotification *)note {
    CGAssociateMouseAndMouseCursorPosition(true);
    [NSCursor unhide];
}

- (void)keyDown:(NSEvent *)event {
    if (event.isARepeat) return;
    NSString *chars = event.charactersIgnoringModifiers;
    int k = MapMacKeyCode(event.keyCode, chars);
    if (k > 0) KisakApple_MacKeyEvent(k, 1);
    if (k == K_ENTER) KisakApple_MacCharEvent(13);
    if (k == K_BACKSPACE) KisakApple_MacCharEvent(8);
    if (event.characters.length > 0) {
        unichar ch = [event.characters characterAtIndex:0];
        if (ch >= 32 && ch < 127) KisakApple_MacCharEvent((int)ch);
    }
}

- (void)keyUp:(NSEvent *)event {
    int k = MapMacKeyCode(event.keyCode, event.charactersIgnoringModifiers);
    if (k > 0) KisakApple_MacKeyEvent(k, 0);
}

- (void)flagsChanged:(NSEvent *)event {
    NSEventModifierFlags f = event.modifierFlags;
    KisakApple_MacKeyEvent(K_SHIFT, (f & NSEventModifierFlagShift) ? 1 : 0);
    KisakApple_MacKeyEvent(K_CTRL,  (f & NSEventModifierFlagControl) ? 1 : 0);
    KisakApple_MacKeyEvent(K_ALT,   (f & NSEventModifierFlagOption) ? 1 : 0);
}

- (void)mouseDown:(NSEvent *)event {
    [self hideSystemCursorForever];
    [self hideSystemCursorForever];
    KisakApple_MacKeyEvent(K_MOUSE1, 1);
}
- (void)mouseUp:(NSEvent *)event { KisakApple_MacKeyEvent(K_MOUSE1, 0); }
- (void)rightMouseDown:(NSEvent *)event { KisakApple_MacKeyEvent(K_MOUSE2, 1); }
- (void)rightMouseUp:(NSEvent *)event { KisakApple_MacKeyEvent(K_MOUSE2, 0); }
- (void)otherMouseDown:(NSEvent *)event { KisakApple_MacKeyEvent(K_MOUSE3, 1); }
- (void)otherMouseUp:(NSEvent *)event { KisakApple_MacKeyEvent(K_MOUSE3, 0); }

- (void)forwardMouseEvent:(NSEvent *)event {
    [self hideSystemCursorForever];
    float dx = (float)event.deltaX * 2.2f;
    float dy = (float)event.deltaY * 2.2f;
    _virtX += dx;
    _virtY += dy;
    float maxW = (float)self.bounds.size.width;
    float maxH = (float)self.bounds.size.height;
    if (maxW < 640.0f) maxW = 1440.0f;
    if (maxH < 480.0f) maxH = 900.0f;
    if (_virtX < 0.0f) _virtX = 0.0f;
    if (_virtX > maxW) _virtX = maxW;
    if (_virtY < 0.0f) _virtY = 0.0f;
    if (_virtY > maxH) _virtY = maxH;
    KisakApple_MacMouseMove((int)_virtX, (int)_virtY, (int)dx, (int)dy);
}
- (void)mouseMoved:(NSEvent *)event { [self forwardMouseEvent:event]; }
- (void)mouseDragged:(NSEvent *)event { [self forwardMouseEvent:event]; }
- (void)rightMouseDragged:(NSEvent *)event { [self forwardMouseEvent:event]; }
- (void)scrollWheel:(NSEvent *)event {
    if (event.scrollingDeltaY > 0) {
        KisakApple_MacKeyEvent(K_MWHEELUP, 1);
        KisakApple_MacKeyEvent(K_MWHEELUP, 0);
    } else if (event.scrollingDeltaY < 0) {
        KisakApple_MacKeyEvent(K_MWHEELDOWN, 1);
        KisakApple_MacKeyEvent(K_MWHEELDOWN, 0);
    }
}
- (void)applicationWillTerminate:(NSNotification *)n { Kisak_FlushStatsNow(); _exit(0); }
@end

static std::string gCmdLine;
static void *EngineThreadMain(void *) {
    KisakApple_RunEngine(gCmdLine.c_str());
    exit(0);
    return nullptr;
}

int main(int argc, char **argv) {
    if (argc >= 3 && strcmp(argv[1], "--gen-max-mpdata") == 0) {
        extern "C" void Kisak_WriteMaxRankMpdata(const char *osPath);
        Kisak_WriteMaxRankMpdata(argv[2]);
        _exit(0);
    }
    const char *installPath = getenv("KISAK_INSTALL_PATH");
    if (!installPath || !*installPath) {
        fprintf(stderr, "Set KISAK_INSTALL_PATH to your Call of Duty 4 folder.\n");
        return 2;
    }
    if (chdir(installPath) != 0) {
        perror("chdir KISAK_INSTALL_PATH");
        return 2;
    }
    for (int i = 1; i < argc; ++i) {
        if (!gCmdLine.empty()) gCmdLine += ' ';
        gCmdLine += argv[i];
    }

    @autoreleasepool {
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        [NSApp setPresentationOptions:(NSApplicationPresentationHideDock | NSApplicationPresentationHideMenuBar)];

        NSRect frame = NSScreen.mainScreen.frame;
        NSWindow *win = [[NSWindow alloc]
            initWithContentRect:frame
                      styleMask:(NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskResizable)
                        backing:NSBackingStoreBuffered
                          defer:NO];
        win.title = @"KisakCOD MP (Native arm64 Metal)";
        win.acceptsMouseMovedEvents = YES;
        [win center];

        KISMacMetalView *view = [[KISMacMetalView alloc] initWithFrame:frame];
        win.delegate = view;
        win.contentView = view;
        [win makeFirstResponder:view];
        [win makeKeyAndOrderFront:nil];
        [win toggleFullScreen:nil];
        [NSApp activateIgnoringOtherApps:YES];
        [view hideSystemCursorForever];

        KisakApple_SetRenderWindow((__bridge void *)view, (int)frame.size.width, (int)frame.size.height);

        pthread_t tid;
        pthread_create(&tid, nullptr, EngineThreadMain, nullptr);
        pthread_detach(tid);

        [NSApp run];
    }
    return 0;
}
