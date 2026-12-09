// SwiftgramNoUpdate
// Removes the "Update Swiftgram / New version in App Store!" card at the top
// of the chat list.
//
// That card is a server-provided custom suggestion (help.promoData
// custom_pending_suggestion). TelegramCore stores it in
// ServerSuggestionInfo.items and the chat list turns it into
// ChatListNotice.link. Every read of the stored preference decodes a fresh
// ServerSuggestionInfo through init(from:), so we let the original decoder
// run and then swap `items` for an empty array. Legacy suggestions (password
// setup, birthdays, etc.) are left untouched.

#import <Foundation/Foundation.h>
#import <substrate.h>
#import <dlfcn.h>
#import <mach-o/dyld.h>

#define LOG(fmt, ...) NSLog(@"[SwiftgramNoUpdate] " fmt, ##__VA_ARGS__)

// ServerSuggestionInfo.init(from: Decoder) throws  (initializing entry)
static const char *kDecodeInitSymbol =
    "$s12TelegramCore20ServerSuggestionInfoC4fromACs7Decoder_p_tKcfc";
// Field offset of ServerSuggestionInfo.items
static const char *kItemsOffsetSymbol =
    "$s12TelegramCore20ServerSuggestionInfoC5itemsSayAC4ItemCGvpWvd";

__attribute__((used)) static void *sgnu_orig_decode = NULL;
static uintptr_t sgnu_items_offset = 0;
static void *sgnu_empty_array = NULL;
static void (*sgnu_swift_release)(void *) = NULL;
static void *(*sgnu_swift_retain)(void *) = NULL;
static BOOL sgnu_installed = NO;

// Called with the freshly decoded object. Callee-saved registers (x20, x21)
// survive per the C ABI, which keeps Swift's self/error registers intact.
__attribute__((used)) static void sgnu_clear_items(void *object) {
    if (!object || !sgnu_items_offset || !sgnu_empty_array) return;
    void **slot = (void **)((uint8_t *)object + sgnu_items_offset);
    void *old = *slot;
    if (old == sgnu_empty_array) return;
    sgnu_swift_retain(sgnu_empty_array);
    *slot = sgnu_empty_array;
    if (old) sgnu_swift_release(old);
}

// Swift: self in x20, Decoder existential in x0, error out in x21,
// returns self in x0.
__attribute__((naked)) static void sgnu_hook_decode(void) {
    __asm__ volatile(
        "stp x29, x30, [sp, #-16]!\n"
        "mov x29, sp\n"
        "adrp x16, _sgnu_orig_decode@PAGE\n"
        "ldr x16, [x16, _sgnu_orig_decode@PAGEOFF]\n"
#if __arm64e__
        "xpaci x16\n"
#endif
        "blr x16\n"
        "cbnz x21, 1f\n"
        "stp x0, x1, [sp, #-16]!\n"
        "bl _sgnu_clear_items\n"
        "ldp x0, x1, [sp], #16\n"
        "1:\n"
        "ldp x29, x30, [sp], #16\n"
        "ret\n"
    );
}

static void sgnu_install(void) {
    if (sgnu_installed) return;
    void *decode = dlsym(RTLD_DEFAULT, kDecodeInitSymbol);
    uintptr_t *offsetPtr = (uintptr_t *)dlsym(RTLD_DEFAULT, kItemsOffsetSymbol);
    if (!decode || !offsetPtr) return;
    sgnu_installed = YES;

    sgnu_items_offset = *offsetPtr;
    sgnu_empty_array = dlsym(RTLD_DEFAULT, "_swiftEmptyArrayStorage");
    sgnu_swift_release = (void (*)(void *))dlsym(RTLD_DEFAULT, "swift_release");
    sgnu_swift_retain = (void *(*)(void *))dlsym(RTLD_DEFAULT, "swift_retain");
    if (!sgnu_empty_array || !sgnu_swift_release || !sgnu_swift_retain ||
        sgnu_items_offset < 0x10 || sgnu_items_offset > 0x100) {
        LOG(@"runtime pieces missing (offset %lu), not hooking", (unsigned long)sgnu_items_offset);
        return;
    }
    MSHookFunction(decode, (void *)sgnu_hook_decode, &sgnu_orig_decode);
    LOG(@"hooked ServerSuggestionInfo.init(from:) at %p, items offset 0x%lx",
        decode, (unsigned long)sgnu_items_offset);
}

static void sgnu_image_added(const struct mach_header *mh, intptr_t slide) {
    sgnu_install();
}

%ctor {
    @autoreleasepool {
        sgnu_install();
        if (!sgnu_installed) {
            _dyld_register_func_for_add_image(sgnu_image_added);
        }
    }
}
