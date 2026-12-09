// Zep Lao - Mod by Chau Phong, goc ZolaRK by FadedRK
// https://github.com/FadedRK/ZolaRK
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
- (void)setupFab;
- (void)showMenu;
- (void)showBanner:(NSString *)msg;
@end

@implementation ZPManager {
    UIButton *_fab;
    UIWindow *_fabWindow;
}

+ (instancetype)shared {
    static ZPManager *s = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [[ZPManager alloc] init]; });
    return s;
}

- (UIWindowScene *)activeScene {
    if (@available(iOS 13.0, *)) {
        for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
            if ([s isKindOfClass:[UIWindowScene class]] && s.activationState == UISceneActivationStateForegroundActive)
                return (UIWindowScene *)s;
        }
        for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
            if ([s isKindOfClass:[UIWindowScene class]]) return (UIWindowScene *)s;
        }
    }
    return nil;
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
    if (!vc && _fabWindow) vc = _fabWindow.rootViewController;
    return vc;
}

- (void)showBanner:(NSString *)msg {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *win = [self mainWindow];
        if (!win) win = _fabWindow;
        if (!win) return;
        CGFloat w = win.frame.size.width - 40;
        UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
        blur.frame = CGRectMake(20, 60, w, 72);
        blur.layer.cornerRadius = 20;
        blur.clipsToBounds = YES;
        blur.layer.borderWidth = 1.5;
        blur.layer.borderColor = [UIColor colorWithRed:0.2 green:0.9 blue:1.0 alpha:1.0].CGColor;
        UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 8, w, 22)];
        title.text = @"ZEP LAO - CHAU PHONG";
        title.textAlignment = NSTextAlignmentCenter;
        title.font = [UIFont boldSystemFontOfSize:14];
        title.textColor = [UIColor colorWithRed:0.2 green:0.9 blue:1.0 alpha:1.0];
        UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(8, 32, w-16, 30)];
        sub.text = msg;
        sub.textAlignment = NSTextAlignmentCenter;
        sub.font = [UIFont systemFontOfSize:13];
        sub.textColor = [UIColor whiteColor];
        sub.numberOfLines = 2;
        [blur.contentView addSubview:title];
        [blur.contentView addSubview:sub];
        blur.transform = CGAffineTransformMakeScale(0.7, 0.7);
        blur.alpha = 0;
        [win addSubview:blur];
        [UIView animateWithDuration:0.4 delay:0 usingSpringWithDamping:0.6 initialSpringVelocity:0.8 options:0 animations:^{
            blur.alpha = 1;
            blur.transform = CGAffineTransformIdentity;
        } completion:^(BOOL f){
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [UIView animateWithDuration:0.3 animations:^{ blur.alpha = 0; } completion:^(BOOL d){ [blur removeFromSuperview]; }];
            });
        }];
    });
}

- (void)setupFab {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (_fabWindow && _fab) { _fabWindow.hidden = NO; return; }
        CGRect screen = [UIScreen mainScreen].bounds;
        CGRect btnFrame = CGRectMake(screen.size.width - 72, screen.size.height/2, 58, 58);
        UIWindowScene *scene = [self activeScene];
        if (@available(iOS 13.0, *)) {
            if (scene) _fabWindow = [[UIWindow alloc] initWithWindowScene:scene];
            else _fabWindow = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
        } else {
            _fabWindow = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
        }
        _fabWindow.frame = btnFrame;
        _fabWindow.windowLevel = UIWindowLevelAlert + 100;
        _fabWindow.backgroundColor = [UIColor clearColor];
        _fabWindow.hidden = NO;
        _fabWindow.userInteractionEnabled = YES;
        UIViewController *root = [[UIViewController alloc] init];
        root.view.backgroundColor = [UIColor clearColor];
        _fabWindow.rootViewController = root;

        _fab = [UIButton buttonWithType:UIButtonTypeCustom];
        _fab.frame = CGRectMake(0, 0, 58, 58);
        _fab.layer.cornerRadius = 29;
        _fab.clipsToBounds = YES;
        _fab.backgroundColor = [UIColor blackColor];
        _fab.layer.borderWidth = 2;
        _fab.layer.borderColor = [UIColor colorWithRed:0.7 green:0.2 blue:1.0 alpha:1.0].CGColor;
        [_fab setTitle:@"ZL" forState:UIControlStateNormal];
        [_fab setTitleColor:[UIColor cyanColor] forState:UIControlStateNormal];
        _fab.titleLabel.font = [UIFont boldSystemFontOfSize:18];
        [_fab addTarget:self action:@selector(showMenu) forControlEvents:UIControlEventTouchUpInside];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(panFab:)];
        pan.cancelsTouchesInView = NO;
        [_fab addGestureRecognizer:pan];
        [root.view addSubview:_fab];

        CABasicAnimation *pulse = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
        pulse.fromValue = @1.0; pulse.toValue = @1.12;
        pulse.duration = 0.8; pulse.autoreverses = YES; pulse.repeatCount = HUGE_VALF;
        [_fab.layer addAnimation:pulse forKey:@"pulse"];
    });
}

- (void)panFab:(UIPanGestureRecognizer *)pan {
    static CGPoint startCenter;
    static CGPoint startTouch;
    if (!_fabWindow) return;
    if (pan.state == UIGestureRecognizerStateBegan) {
        startCenter = _fabWindow.center;
        startTouch = [pan locationInView:nil];
    } else if (pan.state == UIGestureRecognizerStateChanged) {
        CGPoint cur = [pan locationInView:nil];
        _fabWindow.center = CGPointMake(startCenter.x + (cur.x - startTouch.x), startCenter.y + (cur.y - startTouch.y));
    }
}

- (void)showMenu {
    UIViewController *vc = [self topVC];
    if (!vc) return;
    NSString *gpsState = ZP_FakeEnabled ? @"TAT Fake GPS (dang BAT)" : @"BAT Fake GPS (dang TAT)";
    NSString *recState = ZP_recorder ? @"Dung ghi am" : @"Bat dau ghi am";
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"ZEP LAO"
        message:[NSString stringWithFormat:@"by Chau Phong (mod ZolaRK)\nFake: %@ | %.4f, %.4f", ZP_FakeEnabled?@"BAT":@"TAT", ZP_Lat, ZP_Lon]
        preferredStyle:UIAlertControllerStyleActionSheet];
    [alert addAction:[UIAlertAction actionWithTitle:gpsState style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        ZP_FakeEnabled = !ZP_FakeEnabled;
        ZP_SavePrefs();
        [[ZPManager shared] showBanner:ZP_FakeEnabled?@"Da BAT Fake GPS - restart Zalo":@"Da TAT Fake GPS"];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Nhap toa do Fake..." style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        [[ZPManager shared] showLatLonInput];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:recState style:UIAlertActionStyleDestructive handler:^(UIAlertAction * _Nonnull action) {
        if (ZP_recorder) [[ZPManager shared] stopRecord];
        else [[ZPManager shared] askAndRecord];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"An nut 10s" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        self->_fabWindow.hidden = YES;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 10*NSEC_PER_SEC), dispatch_get_main_queue(), ^{ self->_fabWindow.hidden = NO; });
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Dong" style:UIAlertActionStyleCancel handler:nil]];
    if (alert.popoverPresentationController) {
        alert.popoverPresentationController.sourceView = vc.view;
        alert.popoverPresentationController.sourceRect = CGRectMake(vc.view.bounds.size.width/2, vc.view.bounds.size.height/2, 1, 1);
    }
    [vc presentViewController:alert animated:YES completion:nil];
}

- (void)showLatLonInput {
    UIViewController *vc = [self topVC];
    if (!vc) return;
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Fake GPS" message:@"Nhap vi do / kinh do VD 21.0278, 105.8342" preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *t){ t.placeholder = @"Vi do (Lat)"; t.keyboardType = UIKeyboardTypeDecimalPad; t.text = [NSString stringWithFormat:@"%f", ZP_Lat]; }];
    [a addTextFieldWithConfigurationHandler:^(UITextField *t){ t.placeholder = @"Kinh do (Lon)"; t.keyboardType = UIKeyboardTypeDecimalPad; t.text = [NSString stringWithFormat:@"%f", ZP_Lon]; }];
    [a addAction:[UIAlertAction actionWithTitle:@"Huy" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Luu & Bat" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        double lat = [a.textFields[0].text doubleValue];
        double lon = [a.textFields[1].text doubleValue];
        if (lat != 0 && lon != 0) { ZP_Lat = lat; ZP_Lon = lon; }
        ZP_FakeEnabled = YES;
        ZP_SavePrefs();
        [[ZPManager shared] showBanner:@"Da luu vi tri gia"];
    }]];
    [vc presentViewController:a animated:YES completion:nil];
}

- (void)askAndRecord {
    UIViewController *vc = [self topVC];
    if (!vc) return;
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Zep Lao - Ghi am?"
        message:@"Ban MUON ghi am? Ban PHAI bao cho nguoi kia va duoc dong y moi duoc ghi."
        preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Huy" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Da duoc dong y, Ghi" style:UIAlertActionStyleDestructive handler:^(UIAlertAction * _Nonnull action) {
        [[ZPManager shared] startRecord];
    }]];
    [vc presentViewController:a animated:YES completion:nil];
}

- (void)startRecord {
    [[AVAudioSession sharedInstance] requestRecordPermission:^(BOOL granted){
        if (!granted) { [[ZPManager shared] showBanner:@"Chua cap quyen Micro"]; return; }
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
            if (ZP_recorder) { [ZP_recorder record]; [[ZPManager shared] showBanner:@"DANG GHI AM - Hai ben da biet"]; }
            else [[ZPManager shared] showBanner:@"Khong ghi duoc"];
        });
    }];
}

- (void)stopRecord {
    [ZP_recorder stop]; ZP_recorder = nil;
    [[AVAudioSession sharedInstance] setActive:NO error:nil];
    [self showBanner:@"Da luu ghi am vao Documents"];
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
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 1 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        [[ZPManager shared] setupFab];
    });
}
%end

%ctor {
    %init;
    ZP_LoadPrefs();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        [[ZPManager shared] setupFab];
        [[ZPManager shared] showBanner:@"Chao mung den voi Zep Lao"];
    });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        [[ZPManager shared] setupFab];
    });
    [[NSNotificationCenter defaultCenter] addObserver:[ZPManager shared] selector:@selector(setupFab) name:UIApplicationDidBecomeActiveNotification object:nil];
}
