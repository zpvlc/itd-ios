#import "ITD.h"

@implementation MainTabBarController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.tabBar.tintColor = [ITDTheme tint];
	self.tabBar.unselectedItemTintColor = [ITDTheme tertiaryText];
	self.tabBar.translucent = NO;
	self.tabBar.barTintColor = [ITDTheme barBackground];
	self.tabBar.barStyle = [ITDTheme isDark] ? UIBarStyleBlack : UIBarStyleDefault;

	FeedViewController *feed = [[FeedViewController alloc] init];
	SearchViewController *search = [[SearchViewController alloc] init];
	NotificationsViewController *notifications = [[NotificationsViewController alloc] init];
	ChatsViewController *chats = [[ChatsViewController alloc] init];
	ProfileViewController *profile = [[ProfileViewController alloc] init];

	NSArray *roots = @[feed, search, notifications, chats, profile];
	NSArray *titles = @[@"Лента", @"Поиск", @"Уведомления", @"Чаты", @"Профиль"];
	NSArray *icons = @[@"house", @"search", @"bell", @"chat", @"person"];

	NSMutableArray *navs = [NSMutableArray array];
	for (NSUInteger i = 0; i < roots.count; i++) {
		UIViewController *vc = roots[i];
		vc.title = titles[i];
		vc.tabBarItem = [[UITabBarItem alloc] initWithTitle:titles[i]
													  image:[ITDTheme iconNamed:icons[i] size:26]
											  selectedImage:nil];
		UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
		[ITDTheme styleNavigationBar:nav.navigationBar];
		[navs addObject:nav];
	}
	self.viewControllers = navs;
}

@end