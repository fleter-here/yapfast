// Yapfast's desktop notifications, through UserNotifications.
#import <UserNotifications/UserNotifications.h>

typedef void (*YapfastStringCallback)(const char* value);

@interface YapfastNotificationDelegate : NSObject <UNUserNotificationCenterDelegate>
@property(nonatomic, copy) NSString* profile;
@property(nonatomic) YapfastStringCallback opened;
@end

@implementation YapfastNotificationDelegate
- (void)userNotificationCenter:(UNUserNotificationCenter*)center
       willPresentNotification:(UNNotification*)notification
         withCompletionHandler:(void (^)(UNNotificationPresentationOptions))completion {
    (void)center;
    (void)notification;
    // Yapfast already checks its window focus before sending desktop alerts.
    completion(UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionList);
}

- (void)userNotificationCenter:(UNUserNotificationCenter*)center
    didReceiveNotificationResponse:(UNNotificationResponse*)response
             withCompletionHandler:(void (^)(void))completion {
    (void)center;
    if ([response.actionIdentifier isEqualToString:UNNotificationDefaultActionIdentifier]) {
        NSDictionary* info = response.notification.request.content.userInfo;
        NSString* room = info[@"room"];
        if ([info[@"profile"] isEqual:self.profile] && [room isKindOfClass:NSString.class]) {
            const char* value = room.UTF8String;
            if (value) {
                self.opened(value);
            }
        }
    }
    completion();
}
@end

static YapfastNotificationDelegate* notifications;

bool yapfast_notifications_start(const char* profile, YapfastStringCallback opened) {
    // UserNotifications wants an application bundle. A bare Cargo binary
    // reaches no notification center, so it asks for nothing.
    if (![NSBundle.mainBundle.bundleURL.pathExtension isEqualToString:@"app"]) {
        return false;
    }
    notifications = [[YapfastNotificationDelegate alloc] init];
    notifications.profile = [NSString stringWithUTF8String:profile];
    if (!notifications.profile) {
        return false;
    }
    notifications.opened = opened;
    UNUserNotificationCenter.currentNotificationCenter.delegate = notifications;
    return true;
}

static void deliver_notification(UNUserNotificationCenter* center, UNNotificationRequest* request) {
    [center addNotificationRequest:request
             withCompletionHandler:^(NSError* error) {
               if (error) {
                   NSLog(@"Yapfast could not show a notification: %@", error.localizedDescription);
               }
             }];
}

void yapfast_notification_show(const char* title, const char* body, const char* room) {
    UNMutableNotificationContent* content = [[UNMutableNotificationContent alloc] init];
    content.title = [NSString stringWithUTF8String:title];
    content.body = [NSString stringWithUTF8String:body];
    content.userInfo =
        @{@"profile" : notifications.profile, @"room" : [NSString stringWithUTF8String:room]};
    // Yapfast plays its own message sounds and rings calls itself.
    UNNotificationRequest* request = [UNNotificationRequest requestWithIdentifier:NSUUID.UUID.UUIDString
                                                                          content:content
                                                                          trigger:nil];
    UNUserNotificationCenter* center = UNUserNotificationCenter.currentNotificationCenter;
    [center getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings* settings) {
      switch (settings.authorizationStatus) {
          case UNAuthorizationStatusAuthorized:
          case UNAuthorizationStatusProvisional:
              deliver_notification(center, request);
              break;
          case UNAuthorizationStatusNotDetermined: {
              dispatch_async(dispatch_get_main_queue(), ^{
                static UNNotificationRequest* pending;
                bool asking = pending != nil;
                // Keep the latest alert while the system permission prompt is open.
                pending = request;
                if (!asking) {
                    [center requestAuthorizationWithOptions:UNAuthorizationOptionAlert
                                          completionHandler:^(BOOL granted, NSError* error) {
                                            if (error) {
                                                NSLog(@"Yapfast could not request notification permission: %@",
                                                      error.localizedDescription);
                                            }
                                            dispatch_async(dispatch_get_main_queue(), ^{
                                              if (granted) {
                                                  deliver_notification(center, pending);
                                              }
                                              pending = nil;
                                            });
                                          }];
                }
              });
              break;
          }
          default:
              break;
      }
    }];
}
