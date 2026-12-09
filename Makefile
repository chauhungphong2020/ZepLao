ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:14.0
FINALPACKAGE = 1
THEOS_PACKAGE_SCHEME = rootless

TWEAK_NAME = ZepLao
ZepLao_FILES = Tweak.xm
ZepLao_FRAMEWORKS = UIKit CoreLocation AVFoundation CoreGraphics QuartzCore
ZepLao_CFLAGS = -fobjc-arc -Wno-deprecated-declarations

include $(THEOS)/makefiles/common.mk
include $(THEOS_MAKE_PATH)/tweak.mk
