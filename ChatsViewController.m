#import "ITD.h"

@interface ITDChatCell : UITableViewCell
@property (nonatomic, strong) ITDAvatarView *avatar;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *messageLabel;
@property (nonatomic, strong) UILabel *timeLabel;
@property (nonatomic, strong) UILabel *badge;
@property (nonatomic, strong) NSLayoutConstraint *badgeWidth;
- (void)configureWithChat:(ITDChat *)c;
@end

@implementation ITDChatCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (!self) return nil;
	self.accessoryType = UITableViewCellAccessoryNone;
	self.backgroundColor = [ITDTheme background];
	self.avatar = [[ITDAvatarView alloc] initWithFrame:CGRectMake(0, 0, 50, 50)];
	self.avatar.translatesAutoresizingMaskIntoConstraints = NO;
	self.titleLabel = [UILabel new];
	self.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
	self.titleLabel.textColor = [ITDTheme primaryText];
	self.messageLabel = [UILabel new];
	self.messageLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
	self.messageLabel.textColor = [ITDTheme secondaryText];
	self.messageLabel.numberOfLines = 1;
	self.timeLabel = [UILabel new];
	self.timeLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
	self.timeLabel.textColor = [ITDTheme tertiaryText];
	self.timeLabel.textAlignment = NSTextAlignmentRight;
	[self.timeLabel setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

	self.badge = [UILabel new];
	self.badge.translatesAutoresizingMaskIntoConstraints = NO;
	self.badge.backgroundColor = [ITDTheme tint];
	self.badge.textColor = [UIColor whiteColor];
	self.badge.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
	self.badge.textAlignment = NSTextAlignmentCenter;
	self.badge.layer.cornerRadius = 9.0;
	self.badge.clipsToBounds = YES;
	[self.contentView addSubview:self.badge];

	UIStackView *titleRow = [[UIStackView alloc] initWithArrangedSubviews:@[self.titleLabel, self.timeLabel]];
	titleRow.axis = UILayoutConstraintAxisHorizontal;
	titleRow.spacing = 8;

	UIStackView *col = [[UIStackView alloc] initWithArrangedSubviews:@[titleRow, self.messageLabel]];
	col.axis = UILayoutConstraintAxisVertical;
	col.spacing = 3;

	UIStackView *root = [[UIStackView alloc] initWithArrangedSubviews:@[self.avatar, col]];
	root.axis = UILayoutConstraintAxisHorizontal;
	root.spacing = 12;
	root.alignment = UIStackViewAlignmentCenter;
	root.translatesAutoresizingMaskIntoConstraints = NO;
	[self.contentView addSubview:root];

	self.badgeWidth = [self.badge.widthAnchor constraintEqualToConstant:18];
	[NSLayoutConstraint activateConstraints:@[
		[self.avatar.widthAnchor constraintEqualToConstant:50],
		[self.avatar.heightAnchor constraintEqualToConstant:50],
		self.badgeWidth,
		[self.badge.heightAnchor constraintEqualToConstant:18],
		[self.badge.centerYAnchor constraintEqualToAnchor:self.avatar.centerYAnchor],
		[self.badge.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
		[root.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:8],
		[root.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
		[root.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-44],
		[root.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-8],
	]];
	return self;
}

- (void)configureWithChat:(ITDChat *)c {
	[self.avatar setAvatar:c.avatar name:c.title];
	self.titleLabel.text = c.title;
	NSString *uid = [ITDClient shared].currentUser.uid;
	NSString *prefix = (c.lastSenderId.length && [c.lastSenderId isEqualToString:uid]) ? @"Вы: " : @"";
	self.messageLabel.text = [prefix stringByAppendingString:c.lastText ?: @""];
	self.timeLabel.text = ITDTimeAgo(c.lastAt);
	if (c.unreadCount > 0) {
		self.badge.hidden = NO;
		self.badge.text = [NSString stringWithFormat:@"%ld", (long)MIN(c.unreadCount, 99)];
		self.badgeWidth.constant = MAX(18, 10 + self.badge.text.length * 8);
	} else {
		self.badge.hidden = YES;
	}
}

@end

@interface ChatsViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSArray<ITDChat *> *chats;
@property (nonatomic, strong) UILabel *emptyLabel;
@end

@implementation ChatsViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = @"Чаты";
	self.chats = @[];

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.rowHeight = 66;
	self.tableView.separatorInset = UIEdgeInsetsMake(0, 78, 0, 0);
	[ITDTheme styleTableView:self.tableView];
	[self.tableView registerClass:[ITDChatCell class] forCellReuseIdentifier:@"chat"];
	[self.view addSubview:self.tableView];

	UIRefreshControl *rc = [[UIRefreshControl alloc] init];
	[rc addTarget:self action:@selector(reload) forControlEvents:UIControlEventValueChanged];
	self.tableView.refreshControl = rc;

	self.emptyLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 260, 60)];
	self.emptyLabel.text = @"Диалогов пока нет";
	self.emptyLabel.textAlignment = NSTextAlignmentCenter;
	self.emptyLabel.textColor = [ITDTheme secondaryText];
	self.emptyLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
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
	[[ITDClient shared] loadChats:^(NSArray<ITDChat *> *chats, NSError *error) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_) return;
		[self_.tableView.refreshControl endRefreshing];
		if (error) return;
		self_.chats = chats ?: @[];
		self_.tableView.backgroundView = self_.chats.count ? nil : self_.emptyLabel;
		[self_.tableView reloadData];
	}];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return self.chats.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	ITDChatCell *cell = [tableView dequeueReusableCellWithIdentifier:@"chat" forIndexPath:indexPath];
	[cell configureWithChat:self.chats[indexPath.row]];
	return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	ChatViewController *vc = [[ChatViewController alloc] init];
	vc.chat = self.chats[indexPath.row];
	[self.navigationController pushViewController:vc animated:YES];
}

@end