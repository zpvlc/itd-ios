#import "AppDelegate.h"
#import "ITD.h"

@implementation AppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
	[[UINavigationBar appearance] setBarTintColor:[ITDTheme barBackground]];
	[[UINavigationBar appearance] setTintColor:[ITDTheme tint]];
	[[UINavigationBar appearance] setTitleTextAttributes:@{
		NSForegroundColorAttributeName: [ITDTheme primaryText],
		NSFontAttributeName: [ITDTheme navFont]
	}];
	[[UITabBar appearance] setBarTintColor:[ITDTheme barBackground]];
	[[UITabBar appearance] setTintColor:[ITDTheme tint]];
	[[UITableView appearance] setBackgroundColor:[ITDTheme background]];

	self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
	self.window.backgroundColor = [ITDTheme background];

	[[NSNotificationCenter defaultCenter] addObserver:self
											 selector:@selector(handleLogout)
												 name:ITDLoggedOutNotification
											   object:nil];

	if ([[ITDClient shared] isLoggedIn]) {
		[self showMain];
	} else {
		[self showLogin];
	}
	[self.window makeKeyAndVisible];
	return YES;
}

- (void)showMain {
	[self.window.rootViewController dismissViewControllerAnimated:NO completion:nil];
	self.window.rootViewController = [[MainTabBarController alloc] init];
}

- (void)showLogin {
	UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[[LoginViewController alloc] init]];
	[ITDTheme styleNavigationBar:nav.navigationBar];
	[nav setNavigationBarHidden:YES animated:NO];
	self.window.rootViewController = nav;
}

- (void)handleLogout {
	dispatch_async(dispatch_get_main_queue(), ^{ [self showLogin]; });
}

@end