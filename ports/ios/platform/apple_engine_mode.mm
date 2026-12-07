#include <TargetConditionals.h>
#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

extern "C" void KisakApple_PromptEngineRestart(const char *) {}
extern "C" void KisakApple_SetEngineMode(int) {}
