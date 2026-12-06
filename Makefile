TARGET := iphone:clang:12.4:12.0
ARCHS := arm64
INSTALL_TARGET_PROCESSES = ItdIOS

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = ItdIOS

ItdIOS_FILES = main.m AppDelegate.m ITDModels.m ITDTheme.m ITDClient.m ITDWebP.m ITDAudioPlayer.m ITDAvatarView.m ITDPostCell.m ITDImageViewController.m ITDWebLoginViewController.m LoginViewController.m MainTabBarController.m FeedViewController.m PostDetailViewController.m SearchViewController.m HashtagViewController.m NotificationsViewController.m ChatsViewController.m ChatViewController.m ProfileViewController.m SettingsViewController.m UserListViewController.m CreatePostViewController.m

ItdIOS_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore WebKit AVFoundation
ItdIOS_CFLAGS = -fobjc-arc -I$(THEOS_PROJECT_DIR)/vendor
ItdIOS_LDFLAGS = -L$(THEOS_PROJECT_DIR)/vendor -lwebp

include $(THEOS_MAKE_PATH)/application.mk