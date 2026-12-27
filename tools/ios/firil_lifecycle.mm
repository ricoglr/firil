// Godot 4.6 hatası (godotengine/godot#115936): SwiftUI yaşam döngüsüne geçişten beri iOS'ta
// APPLICATION_PAUSED / FOCUS_OUT bildirimleri oyuna ulaşmaz; oyun arka planda durmaz ve kaydetmez.
// UIKit bu olayları UIApplication bildirimi olarak yayımlamayı sürdürür; burada Godot'nun hizmetlerine iletilir.
// tools/ios/patch.sh her dışa aktarmada projeye ekler. Godot 4.7+ sürümüne geçince bu dosyayı ve patch.sh'ı kaldırın.
#import <UIKit/UIKit.h>

@interface FirilLifecycle : NSObject
@end

@implementation FirilLifecycle
+ (void)load {
	NSDictionary<NSNotificationName, NSString *> *map = @{
		UIApplicationWillResignActiveNotification : @"applicationWillResignActive:",
		UIApplicationDidEnterBackgroundNotification : @"applicationDidEnterBackground:",
		UIApplicationWillEnterForegroundNotification : @"applicationWillEnterForeground:",
		UIApplicationDidBecomeActiveNotification : @"applicationDidBecomeActive:",
	};
	for (NSNotificationName n in map) {
		SEL sel = NSSelectorFromString(map[n]);
		[NSNotificationCenter.defaultCenter addObserverForName:n object:nil queue:nil usingBlock:^(NSNotification *) {
			Class c = NSClassFromString(@"GDTApplicationDelegate");
			SEL list = NSSelectorFromString(@"services");
			if (![c respondsToSelector:list]) return;
			NSArray *services = ((NSArray * (*)(id, SEL))[c methodForSelector:list])(c, list);
			for (id s in services) {
				if ([s respondsToSelector:sel]) {
					((void (*)(id, SEL, UIApplication *))[s methodForSelector:sel])(s, sel, UIApplication.sharedApplication);
				}
			}
		}];
	}
}
@end
