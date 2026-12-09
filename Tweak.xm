// Zep Lao - Mod by Chau Phong, goc ZolaRK by FadedRK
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
}
+ (instancetype)shared {
    static ZPManager *s = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [[ZPManager alloc] init]; });
    return s;
}
- (UIWindow *)mainWindow {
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
- (void)showBanner:(NSString *)msg {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *win = [self mainWindow];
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
        if (_fab) return;
        UIWindow *win = [self mainWindow];
        if (!win) return;
        _fab = [UIButton buttonWithType:UIButtonTypeCustom];
        _fab.frame = CGRectMake(win.bounds.size.width - 72, win.bounds.size.height/2, 58, 58);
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
        [_fab addGestureRecognizer:pan];
        [win addSubview:_fab];
        CABasicAnimation *pulse = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
        pulse.fromValue = @1.0; pulse.toValue = @1.12;
        pulse.duration = 0.8; pulse.autoreverses = YES; pulse.repeatCount = HUGE_VALF;
        [_fab.layer addAnimation:pulse forKey:@"pulse"];
        [self showBanner:@"Chao mung den voi Zep Lao"];
    });
}
- (void)panFab:(UIPanGestureRecognizer *)pan {
    UIView *v = pan.view;
    UIWindow *win = [self mainWindow];
    CGPoint p = [pan translationInView:win];
    v.center = CGPointMake(v.center.x + p.x, v.center.y + p.y);
    [pan setTranslation:CGPointZero inView:win];
}
- (void)showMenu {
    UIViewController *vc = [self topVC];
    if (!vc) return;
    NSString *gpsState = ZP_FakeEnabled ? @"TAT Fake GPS (dang BAT)" : @"BAT Fake GPS (dang TAT)";
    NSString *recState = ZP_recorder ? @"Dung ghi am" : @"Bat dau ghi am";
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"ZEP LAO"
        message:[NSString stringWithFormat:@"by Chau Phong (mod ZolaRK)\nFake: %@ | %.4f, %.4f", ZP_FakeEnabled?@"BAT":@"TAT", ZP_Lat, ZP_Lon]
        preferredStyle:UIAlertControllerStyleActionSheet];
    [alert addAction:[UIAlertAction actionWithTitle:gpsState style:UIAlertActionStyleDefault handler:^(id _) {
        ZP_FakeEnabled = !ZP_FakeEnabled;
        ZP_SavePrefs();
        [[ZPManager shared] showBanner:ZP_FakeEnabled?@"Da BAT Fake GPS - restart Zalo":@"Da TAT Fake GPS"];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Nhap toa do Fake..." style:UIAlertActionStyleDefault handler:^(id _) {
        [self showLatLonInput];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:recState style:UIAlertActionStyleDestructive handler:^(id _) {
        if (ZP_recorder) [self stopRecord];
        else [self askAndRecord];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"An nut 10s" style:UIAlertActionStyleDefault handler:^(id _) {
        self->_fab.hidden = YES;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 10*NSEC_PER_SEC), dispatch_get_main_queue(), ^{ self->_fab.hidden = NO; });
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
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Fake GPS" message:@"Nhap vi do / kinh do VD 21.0278, 105.8342" preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *t){ t.placeholder = @"Vi do (Lat)"; t.keyboardType = UIKeyboardTypeDecimalPad; t.text = [NSString stringWithFormat:@"%f", ZP_Lat]; }];
    [a addTextFieldWithConfigurationHandler:^(UITextField *t){ t.placeholder = @"Kinh do (Lon)"; t.keyboardType = UIKeyboardTypeDecimalPad; t.text = [NSString stringWithFormat:@"%f", ZP_Lon]; }];
    [a addAction:[UIAlertAction actionWithTitle:@"Huy" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Luu & Bat" style:UIAlertActionStyleDefault handler:^(id _) {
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
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Zep Lao - Ghi am?"
        message:@"Ban MUON ghi am? Ban PHAI bao cho nguoi kia va duoc dong y moi duoc ghi. Ghi len la vi pham phap luat."
        preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Huy" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Da duoc dong y, Ghi" style:UIAlertActionStyleDestructive handler:^(id _) {
        [self startRecord];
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
    [[ZPManager shared] setupFab];
}
%end

%ctor {
    %init;
    ZP_LoadPrefs();
}
