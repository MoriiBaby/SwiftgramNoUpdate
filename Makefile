TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e
INSTALL_TARGET_PROCESSES = Swiftgram

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = SwiftgramNoUpdate
SwiftgramNoUpdate_FILES = Tweak.x
SwiftgramNoUpdate_CFLAGS = -fobjc-arc -Wno-unused-function
SwiftgramNoUpdate_FRAMEWORKS = Foundation

include $(THEOS_MAKE_PATH)/tweak.mk
