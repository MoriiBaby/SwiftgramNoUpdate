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

%hook NSJSONSerialization
+ (id)JSONObjectWithData:(NSData *)data options:(NSJSONReadingOptions)opt error:(NSError **)error {
    return sgnu_filter(%orig);
}
%end

%ctor {
    @autoreleasepool {
        %init;
        LOG(@"loaded");
    }
}
