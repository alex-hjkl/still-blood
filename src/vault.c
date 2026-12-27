#include <stdint.h>
#include <stddef.h>

#ifdef __APPLE__
#include <TargetConditionals.h>
#endif

#if defined(__APPLE__) && TARGET_OS_OSX
#include <Security/Security.h>
#include <string.h>

static CFMutableDictionaryRef vault_query(void) {
    CFMutableDictionaryRef q = CFDictionaryCreateMutable(NULL, 0,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    if (!q) return NULL;
    CFDictionarySetValue(q, kSecClass, kSecClassGenericPassword);
    CFDictionarySetValue(q, kSecAttrService, CFSTR("still-blood"));
    CFDictionarySetValue(q, kSecAttrAccount, CFSTR("credentials"));
    return q;
}

uint64_t still_vault_load(uint8_t *out, size_t cap) {
    CFMutableDictionaryRef q = vault_query();
    if (!q) return 0;
    CFDictionarySetValue(q, kSecReturnData, kCFBooleanTrue);
    CFTypeRef data = NULL;
    OSStatus status = SecItemCopyMatching(q, &data);
    CFRelease(q);
    size_t len = 0;
    if (status == errSecSuccess && data && CFGetTypeID(data) == CFDataGetTypeID()) {
        size_t n = (size_t)CFDataGetLength(data);
        if (n && n <= cap) {
            memcpy(out, CFDataGetBytePtr(data), n);
            len = n;
        }
    }
    if (data) CFRelease(data);
    return len;
}

uint64_t still_vault_save(const uint8_t *value, size_t len) {
    CFMutableDictionaryRef q = vault_query();
    if (!q) return 0;
    CFDataRef data = CFDataCreate(NULL, value, (CFIndex)len);
    OSStatus status = errSecAllocate;
    if (data) {
        const void *keys[] = { kSecValueData };
        const void *values[] = { data };
        CFDictionaryRef changes = CFDictionaryCreate(NULL, keys, values, 1,
            &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
        if (changes) {
            status = SecItemUpdate(q, changes);
            if (status == errSecItemNotFound) {
                CFDictionarySetValue(q, kSecValueData, data);
                status = SecItemAdd(q, NULL);
            }
            CFRelease(changes);
        }
        CFRelease(data);
    }
    CFRelease(q);
    return status == errSecSuccess;
}

uint64_t still_vault_clear(void) {
    CFMutableDictionaryRef q = vault_query();
    if (!q) return 0;
    OSStatus status = SecItemDelete(q);
    CFRelease(q);
    return status == errSecSuccess || status == errSecItemNotFound;
}
#else
uint64_t still_vault_load(uint8_t *out, size_t cap) {
    (void)out;
    (void)cap;
    return 0;
}
uint64_t still_vault_save(const uint8_t *value, size_t len) {
    (void)value;
    (void)len;
    return 0;
}
uint64_t still_vault_clear(void) { return 0; }
#endif
