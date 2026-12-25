// SwiftgramNoUpdate
// Removes the "Update Swiftgram / New version in App Store!" card at the top
// of the Swiftgram chat list.
//
// That card is a Swiftgram announcement (not a Telegram one). Swiftgram keeps
// announcements as a JSON string in AppConfiguration (sgWebSettings /
// sgGHSettings .announcementsData) and the chat list parses it with
// JSONSerialization, showing the first entry whose "type" is "SG_URL" as
// ChatListNotice.sgUrl. Swift's JSONSerialization bridges to
// +[NSJSONSerialization JSONObjectWithData:options:error:], so we drop every
// {"type": "SG_URL", ...} dictionary from top-level arrays it returns.
// Everything else that goes through the parser is returned untouched.

#import <Foundation/Foundation.h>
#include <string.h>

#define LOG(fmt, ...) NSLog(@"[SwiftgramNoUpdate] " fmt, ##__VA_ARGS__)

static BOOL sgnu_is_announcement(id obj) {
    if (![obj isKindOfClass:[NSDictionary class]]) return NO;
    id type = ((NSDictionary *)obj)[@"type"];
    return [type isKindOfClass:[NSString class]] && [(NSString *)type isEqualToString:@"SG_URL"];
}

static id sgnu_filter(id result) {
    if (![result isKindOfClass:[NSArray class]]) return result;
    NSArray *array = (NSArray *)result;
    if (array.count == 0 || array.count > 64) return result;
    BOOL found = NO;
    for (id item in array) {
        if (sgnu_is_announcement(item)) { found = YES; break; }
    }
    if (!found) return result;
    NSMutableArray *kept = [NSMutableArray arrayWithCapacity:array.count];
    for (id item in array) {
        if (!sgnu_is_announcement(item)) [kept addObject:item];
    }
    LOG(@"removed %lu Swiftgram announcement(s)", (unsigned long)(array.count - kept.count));
    if ([result isKindOfClass:[NSMutableArray class]]) return kept;
    return [kept copy];
}

// Only payloads that literally contain "SG_URL" are inspected at all.
static BOOL sgnu_data_mentions_sgurl(NSData *data) {
    if (![data isKindOfClass:[NSData class]] || data.length < 6) return NO;
    return memmem(data.bytes, data.length, "SG_URL", 6) != NULL;
}

%hook NSJSONSerialization
+ (id)JSONObjectWithData:(NSData *)data options:(NSJSONReadingOptions)opt error:(NSError **)error {
    id result = %orig;
    if (!result || !sgnu_data_mentions_sgurl(data)) return result;
    return sgnu_filter(result);
}
%end

// v1.0.2: never run inside app extensions (NotificationService, Widget, Share...).
// The old Bundles filter could match extensions too, because
// CFBundleGetBundleWithIdentifier("app.swiftgram.ios") can resolve the
// containing app from inside an .appex, and the tweak running in the
// memory-limited NotificationService extension broke push notifications.
static BOOL sgnu_is_main_app(void) {
    NSBundle *main = [NSBundle mainBundle];
    if ([main.bundlePath hasSuffix:@".appex"]) return NO;
    if (![main.bundleIdentifier isEqualToString:@"app.swiftgram.ios"]) return NO;
    return YES;
}

%ctor {
    @autoreleasepool {
        if (!sgnu_is_main_app()) return;
        %init;
        LOG(@"loaded");
    }
}
