#import "ITD.h"

@interface ITDNotifCell : UITableViewCell
@property (nonatomic, strong) ITDAvatarView *avatar;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *previewLabel;
@property (nonatomic, strong) UILabel *timeLabel;
@property (nonatomic, strong) UIView *dot;
- (void)configureWithNotification:(ITDNotification *)n;
@end

@implementation ITDNotifCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (!self) return nil;
	self.avatar = [[ITDAvatarView alloc] initWithFrame:CGRectMake(0, 0, 42, 42)];
	self.avatar.translatesAutoresizingMaskIntoConstraints = NO;
	self.backgroundColor = [ITDTheme background];
	self.titleLabel = [UILabel new];
	self.titleLabel.numberOfLines = 0;
	self.previewLabel = [UILabel new];
	self.previewLabel.numberOfLines = 2;
	self.previewLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
	self.previewLabel.textColor = [ITDTheme secondaryText];
	self.timeLabel = [UILabel new];
	self.timeLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
	self.timeLabel.textColor = [ITDTheme tertiaryText];
	self.dot = [[UIView alloc] init];
	self.dot.translatesAutoresizingMaskIntoConstraints = NO;
	self.dot.backgroundColor = [ITDTheme tint];
	self.dot.layer.cornerRadius = 4.0;
	[self.contentView addSubview:self.dot];

	UIStackView *col = [[UIStackView alloc] initWithArrangedSubviews:@[self.titleLabel, self.previewLabel, self.timeLabel]];
	col.axis = UILayoutConstraintAxisVertical;
	col.spacing = 4;

	UIStackView *root = [[UIStackView alloc] initWithArrangedSubviews:@[self.avatar, col]];
	root.axis = UILayoutConstraintAxisHorizontal;
	root.spacing = 12;
	root.alignment = UIStackViewAlignmentTop;
	root.translatesAutoresizingMaskIntoConstraints = NO;
	[self.contentView addSubview:root];

	[NSLayoutConstraint activateConstraints:@[
		[self.avatar.widthAnchor constraintEqualToConstant:42],
		[self.avatar.heightAnchor constraintEqualToConstant:42],
		[self.dot.widthAnchor constraintEqualToConstant:8],
		[self.dot.heightAnchor constraintEqualToConstant:8],
		[self.dot.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:14],
		[self.dot.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
		[root.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:10],
		[root.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
		[root.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-30],
		[root.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-10],
	]];
	return self;
}

- (void)configureWithNotification:(ITDNotification *)n {
	[self.avatar setAvatar:n.actor.avatar name:n.actor.displayName];
	NSString *name = n.actor.displayName.length ? n.actor.displayName : (n.actor.username ?: @"Кто-то");
	NSString *action = [self actionForType:n.type];
	NSMutableAttributedString *t = [[NSMutableAttributedString alloc] initWithString:name
		attributes:@{ NSFontAttributeName: [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold],
					  NSForegroundColorAttributeName: [ITDTheme primaryText] }];
	[t appendAttributedString:[[NSAttributedString alloc] initWithString:[@" " stringByAppendingString:action]
		attributes:@{ NSFontAttributeName: [UIFont systemFontOfSize:14 weight:UIFontWeightRegular],
					  NSForegroundColorAttributeName: [ITDTheme primaryText] }]];
	self.titleLabel.attributedText = t;
	self.previewLabel.text = n.preview.length ? n.preview : @"";
	self.previewLabel.hidden = (n.preview.length == 0);
	self.timeLabel.text = ITDTimeAgo(n.createdAt);
	self.dot.hidden = n.read;
}

- (NSString *)actionForType:(NSString *)type {
	if ([type isEqualToString:@"like"]) return @"оценил(а) ваш пост";
	if ([type isEqualToString:@"comment"]) return @"прокомментировал(а) ваш пост";
	if ([type isEqualToString:@"reply"]) return @"ответил(а) на комментарий";
	if ([type isEqualToString:@"follow"]) return @"подписался(-ась) на вас";
	if ([type isEqualToString:@"repost"]) return @"сделал(а) репост";
	if ([type isEqualToString:@"mention"]) return @"упомянул(а) вас";
	return type ?: @"";
}

@end

@interface NotificationsViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSArray<ITDNotification *> *items;
@property (nonatomic, strong) UILabel *emptyLabel;
@end

@implementation NotificationsViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = @"Уведомления";
	self.items = @[];

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.rowHeight = UITableViewAutomaticDimension;
	self.tableView.estimatedRowHeight = 80;
	self.tableView.separatorInset = UIEdgeInsetsMake(0, 70, 0, 0);
	[ITDTheme styleTableView:self.tableView];
	[self.tableView registerClass:[ITDNotifCell class] forCellReuseIdentifier:@"notif"];
	[self.view addSubview:self.tableView];

	UIRefreshControl *rc = [[UIRefreshControl alloc] init];
	[rc addTarget:self action:@selector(reload) forControlEvents:UIControlEventValueChanged];
	self.tableView.refreshControl = rc;

	self.emptyLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 260, 60)];
	self.emptyLabel.text = @"Уведомлений пока нет";
	self.emptyLabel.textAlignment = NSTextAlignmentCenter;
	self.emptyLabel.textColor = [ITDTheme secondaryText];
	self.emptyLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];

	[self reload];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self reload];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	self.emptyLabel.center = CGPointMake(CGRectGetMidX(self.tableView.bounds),
										 CGRectGetMidY(self.tableView.bounds) - 30);
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[[ITDClient shared] loadNotifications:^(NSArray<ITDNotification *> *items, NSError *error) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_) return;
		[self_.tableView.refreshControl endRefreshing];
		if (error) return;
		self_.items = items ?: @[];
		self_.tableView.backgroundView = self_.items.count ? nil : self_.emptyLabel;
		[self_.tableView reloadData];
		[[ITDClient shared] markNotificationsRead];
	}];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return self.items.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	ITDNotifCell *cell = [tableView dequeueReusableCellWithIdentifier:@"notif" forIndexPath:indexPath];
	[cell configureWithNotification:self.items[indexPath.row]];
	return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	ITDNotification *n = self.items[indexPath.row];
	if (n.actor.username.length) {
		ProfileViewController *vc = [[ProfileViewController alloc] init];
		vc.username = n.actor.username;
		[self.navigationController pushViewController:vc animated:YES];
	}
}

@end