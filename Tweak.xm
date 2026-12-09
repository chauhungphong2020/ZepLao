// Zép Lào - Mod by Châu Phong, gốc ZolaRK by FadedRK
#import <UIKit/UIKit.h>
#import <CoreLocation/CoreLocation.h>
#import <AVFoundation/AVFoundation.h>
#import <QuartzCore/QuartzCore.h>

#define ZP_PLIST @"/var/mobile/Library/Preferences/com.chauphong.zeplao.plist"

static BOOL ZP_FakeEnabled = NO;
static double ZP_Lat = 21.0278;
static double ZP_Lon = 105.8342;
static AVAudioRecorder *ZP_recorder = nil;

static void ZP_LoadPrefs() {
    NSDictionary *d = [NSDictionary dictionaryWithContentsOfFile:ZP_PLIST];
    if (d) {
        ZP_FakeEnabled = [d[@"FakeGPSEnabled"] boolValue];
        if (d[@"FakeLat"]) ZP_Lat = [d[@"FakeLat"] doubleValue];
        if (d[@"FakeLon"]) ZP_Lon = [d[@"FakeLon"] doubleValue];
    }
}
static void ZP_SavePrefs() {
    NSDictionary *d = @{
        @"FakeGPSEnabled": @(ZP_FakeEnabled),
        @"FakeLat": @(ZP_Lat),
        @"FakeLon": @(ZP_Lon)
    };
    [d writeToFile:ZP_PLIST atomically:YES];
}

@interface ZPManager : NSObject
+ (instancetype)shared;
- (void)attachToWindow:(UIWindow *)w;
- (void)windowVisible:(NSNotification *)n;
- (void)handleOpenTap;
- (void)showMenu;
- (void)showBanner:(NSString *)msg;
- (void)showLatLonInput;
- (void)askAndRecord;
- (void)startRecord;
- (void)stopRecord;
- (void)showHelp;
@end

@implementation ZPManager

+ (instancetype)shared {
    static ZPManager *s = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [[ZPManager alloc] init]; });
    return s;
}

- (UIWindow *)mainWindow {
    if (@available(iOS 13.0, *)) {
        for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
            if ([s isKindOfClass:[UIWindowScene class]]) {
                for (UIWindow *w in ((UIWindowScene *)s).windows) {
                    if (w.isKeyWindow) return w;
                }
            }
        }
    }
    UIWindow *win = [UIApplication sharedApplication].keyWindow;
    if (!win) win = [[UIApplication sharedApplication].windows firstObject];
    return win;
}

- (UIViewController *)topVC {
    UIWindow *win = [self mainWindow];
    UIViewController *vc = win.rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    while ([vc isKindOfClass:[UINavigationController class]]) vc = [(UINavigationController*)vc topViewController];
    while ([vc isKindOfClass:[UITabBarController class]]) vc = [(UITabBarController*)vc selectedViewController];
    return vc;
}

- (void)attachToWindow:(UIWindow *)w {
    if (!w) return;
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self attachToWindow:w]; });
        return;
    }
    for (UIGestureRecognizer *g in w.gestureRecognizers) {
        if ([g isKindOfClass:[UITapGestureRecognizer class]]) {
            UITapGestureRecognizer *t = (UITapGestureRecognizer*)g;
            if (t.numberOfTouchesRequired == 2 && t.numberOfTapsRequired == 2) return;
        }
    }
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleOpenTap)];
    tap.numberOfTouchesRequired = 2;
    tap.numberOfTapsRequired = 2;
    tap.cancelsTouchesInView = NO;
    [w addGestureRecognizer:tap];
}

- (void)windowVisible:(NSNotification *)n {
    if ([n.object isKindOfClass:[UIWindow class]]) {
        [self attachToWindow:(UIWindow *)n.object];
    }
}

- (void)handleOpenTap {
    [self showMenu];
}

- (void)showBanner:(NSString *)msg {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *win = [self mainWindow];
        if (!win) return;
        CGFloat w = win.frame.size.width - 40;
        if (w <= 0) w = [UIScreen mainScreen].bounds.size.width - 40;
        UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
        blur.frame = CGRectMake(20, 60, w, 84);
        blur.layer.cornerRadius = 20;
        blur.clipsToBounds = YES;
        blur.layer.borderWidth = 1.5;
        blur.layer.borderColor = [UIColor colorWithRed:0.2 green:0.9 blue:1.0 alpha:1.0].CGColor;
        UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 8, w, 22)];
        title.text = @"ZÉP LÀO • CHÂU PHONG";
        title.textAlignment = NSTextAlignmentCenter;
        title.font = [UIFont boldSystemFontOfSize:14];
        title.textColor = [UIColor colorWithRed:0.2 green:0.9 blue:1.0 alpha:1.0];
        UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(8, 32, w-16, 44)];
        sub.text = msg;
        sub.textAlignment = NSTextAlignmentCenter;
        sub.font = [UIFont systemFontOfSize:13];
        sub.textColor = [UIColor whiteColor];
        sub.numberOfLines = 3;
        [blur.contentView addSubview:title];
        [blur.contentView addSubview:sub];
        blur.alpha = 0;
        [win addSubview:blur];
        [UIView animateWithDuration:0.4 animations:^{ blur.alpha = 1; } completion:^(BOOL f){
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [UIView animateWithDuration:0.3 animations:^{ blur.alpha = 0; } completion:^(BOOL d){ [blur removeFromSuperview]; }];
            });
        }];
    });
}

- (void)showMenu {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *vc = [self topVC];
        if (!vc) return;
        NSString *gpsState = ZP_FakeEnabled ? @"Tắt Fake GPS (đang Bật)" : @"Bật Fake GPS (đang Tắt)";
        NSString *recState = ZP_recorder ? @"Dừng ghi âm" : @"Bắt đầu ghi âm";
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"ZÉP LÀO"
            message:[NSString stringWithFormat:@"by Châu Phong (mod ZolaRK)\nFake: %@ | %.4f, %.4f", ZP_FakeEnabled?@"Bật":@"Tắt", ZP_Lat, ZP_Lon]
            preferredStyle:UIAlertControllerStyleActionSheet];
        [alert addAction:[UIAlertAction actionWithTitle:gpsState style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull a) {
            ZP_FakeEnabled = !ZP_FakeEnabled;
            ZP_SavePrefs();
            [[ZPManager shared] showBanner:ZP_FakeEnabled?@"Đã Bật Fake GPS - tắt hẳn Zalo mở lại để áp dụng":@"Đã Tắt Fake GPS"];
        }]];
        [alert addAction:[UIAlertAction actionWithTitle:@"Nhập tọa độ Fake..." style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull a) {
            [[ZPManager shared] showLatLonInput];
        }]];
        [alert addAction:[UIAlertAction actionWithTitle:recState style:UIAlertActionStyleDestructive handler:^(UIAlertAction * _Nonnull a) {
            if (ZP_recorder) [[ZPManager shared] stopRecord];
            else [[ZPManager shared] askAndRecord];
        }]];
        [alert addAction:[UIAlertAction actionWithTitle:@"Hướng dẫn sử dụng" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull a) {
            [[ZPManager shared] showHelp];
        }]];
        [alert addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
        if (alert.popoverPresentationController) {
            alert.popoverPresentationController.sourceView = vc.view;
            alert.popoverPresentationController.sourceRect = CGRectMake(vc.view.bounds.size.width/2, vc.view.bounds.size.height/2, 1, 1);
        }
        [vc presentViewController:alert animated:YES completion:nil];
    });
}

- (void)showLatLonInput {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *vc = [self topVC];
        if (!vc) return;
        UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Fake GPS" message:@"Nhập vĩ độ / kinh độ. Ví dụ Hà Nội 21.0278, 105.8342" preferredStyle:UIAlertControllerStyleAlert];
        [a addTextFieldWithConfigurationHandler:^(UITextField *t){ t.placeholder = @"Vĩ độ (Lat)"; t.keyboardType = UIKeyboardTypeDecimalPad; t.text = [NSString stringWithFormat:@"%f", ZP_Lat]; }];
        [a addTextFieldWithConfigurationHandler:^(UITextField *t){ t.placeholder = @"Kinh độ (Lon)"; t.keyboardType = UIKeyboardTypeDecimalPad; t.text = [NSString stringWithFormat:@"%f", ZP_Lon]; }];
        [a addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
        [a addAction:[UIAlertAction actionWithTitle:@"Lưu & Bật" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull act) {
            double lat = [a.textFields[0].text doubleValue];
            double lon = [a.textFields[1].text doubleValue];
            if (lat != 0 && lon != 0) { ZP_Lat = lat; ZP_Lon = lon; }
            ZP_FakeEnabled = YES;
            ZP_SavePrefs();
            [[ZPManager shared] showBanner:@"Đã lưu vị trí giả - tắt hẳn Zalo mở lại"];
        }]];
        [vc presentViewController:a animated:YES completion:nil];
    });
}

- (void)showHelp {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *vc = [self topVC];
        if (!vc) return;
        UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Hướng dẫn Zép Lào"
        message:@"• Lắc máy hoặc chạm 2 ngón 2 lần để mở menu này\n• Fake GPS xong phải tắt hẳn Zalo mở lại\n• Ghi âm phải được bên kia đồng ý mới được ghi"
        preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"Đã hiểu" style:UIAlertActionStyleDefault handler:nil]];
        [vc presentViewController:a animated:YES completion:nil];
    });
}

- (void)askAndRecord {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *vc = [self topVC];
        if (!vc) return;
        UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Zép Lào - Ghi âm?"
            message:@"Bạn muốn ghi âm? Bạn PHẢI báo cho người kia và được đồng ý mới được ghi. Ghi lén là vi phạm pháp luật."
            preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"Hủy" style:UIAlertActionStyleCancel handler:nil]];
        [a addAction:[UIAlertAction actionWithTitle:@"Đã được đồng ý, Ghi" style:UIAlertActionStyleDestructive handler:^(UIAlertAction * _Nonnull act) {
            [[ZPManager shared] startRecord];
        }]];
        [vc presentViewController:a animated:YES completion:nil];
    });
}

- (void)startRecord {
    [[AVAudioSession sharedInstance] requestRecordPermission:^(BOOL granted){
        if (!granted) { [[ZPManager shared] showBanner:@"Chưa cấp quyền Micro"]; return; }
        dispatch_async(dispatch_get_main_queue(), ^{
            NSError *err = nil;
            [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayAndRecord error:&err];
            [[AVAudioSession sharedInstance] overrideOutputAudioPort:AVAudioSessionPortOverrideSpeaker error:nil];
            [[AVAudioSession sharedInstance] setActive:YES error:nil];
            NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
            NSString *fname = [NSString stringWithFormat:@"ZepLao_%@.m4a", [[NSUUID UUID] UUIDString]];
            NSString *path = [docs stringByAppendingPathComponent:fname];
            NSDictionary *set = @{AVFormatIDKey:@(kAudioFormatMPEG4AAC), AVSampleRateKey:@44100, AVNumberOfChannelsKey:@1};
            ZP_recorder = [[AVAudioRecorder alloc] initWithURL:[NSURL fileURLWithPath:path] settings:set error:&err];
            if (ZP_recorder) { [ZP_recorder record]; [[ZPManager shared] showBanner:@"● ĐANG GHI ÂM - Hai bên đã biết"]; }
            else [[ZPManager shared] showBanner:@"Không ghi được, thử lại"];
        });
    }];
}

- (void)stopRecord {
    [ZP_recorder stop]; ZP_recorder = nil;
    [[AVAudioSession sharedInstance] setActive:NO error:nil];
    [self showBanner:@"Đã lưu ghi âm vào Documents của Zalo"];
}
@end

%hook CLLocationManager
- (CLLocation *)location {
    if (ZP_FakeEnabled) {
        return [[CLLocation alloc] initWithLatitude:ZP_Lat longitude:ZP_Lon];
    }
    return %orig;
}
- (void)startUpdatingLocation {
    %orig;
    if (ZP_FakeEnabled && self.delegate && [self.delegate respondsToSelector:@selector(locationManager:didUpdateLocations:)]) {
        CLLocation *fake = [[CLLocation alloc] initWithLatitude:ZP_Lat longitude:ZP_Lon];
        [self.delegate locationManager:self didUpdateLocations:@[fake]];
    }
}
- (void)requestLocation {
    if (ZP_FakeEnabled && self.delegate && [self.delegate respondsToSelector:@selector(locationManager:didUpdateLocations:)]) {
        CLLocation *fake = [[CLLocation alloc] initWithLatitude:ZP_Lat longitude:ZP_Lon];
        [self.delegate locationManager:self didUpdateLocations:@[fake]];
        return;
    }
    %orig;
}
%end

%hook UIWindow
- (void)makeKeyAndVisible {
    %orig;
    [[ZPManager shared] attachToWindow:self];
}
- (void)motionEnded:(UIEventSubtype)motion withEvent:(UIEvent *)event {
    if (motion == UIEventSubtypeMotionShake) {
        [[ZPManager shared] showMenu];
    } else {
        %orig;
    }
}
%end

%hook UIViewController
- (BOOL)canBecomeFirstResponder {
    return YES;
}
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    [self becomeFirstResponder];
}
- (void)motionEnded:(UIEventSubtype)motion withEvent:(UIEvent *)event {
    if (motion == UIEventSubtypeMotionShake) {
        [[ZPManager shared] showMenu];
    } else {
        %orig;
    }
}
%end

%ctor {
    %init;
    ZP_LoadPrefs();
    [[NSNotificationCenter defaultCenter] addObserver:[ZPManager shared] selector:@selector(windowVisible:) name:UIWindowDidBecomeVisibleNotification object:nil];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        [[ZPManager shared] showBanner:@"Chào mừng đến với Zép Lào!\nLắc máy hoặc chạm 2 ngón 2 lần để mở cài đặt"];
    });
}
