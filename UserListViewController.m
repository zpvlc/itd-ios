#import "ITD.h"

@interface ITDListUserCell : UITableViewCell
@property (nonatomic, strong) ITDAvatarView *avatar;
@property (nonatomic, strong) ITDGradientLabel *nameLabel;
@property (nonatomic, strong) UILabel *handleLabel;
@property (nonatomic, strong) UIImageView *verified;
- (void)configureWithAuthor:(ITDAuthor *)a;
@end

@implementation ITDListUserCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (!self) return nil;
	self.backgroundColor = [ITDTheme background];

	self.avatar = [[ITDAvatarView alloc] initWithFrame:CGRectMake(0, 0, 40, 40)];
	self.avatar.translatesAutoresizingMaskIntoConstraints = NO;

	self.nameLabel = [[ITDGradientLabel alloc] init];
	self.nameLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
	self.nameLabel.textColor = [ITDTheme primaryText];
	self.nameLabel.numberOfLines = 1;
	self.nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;

	self.handleLabel = [UILabel new];
	self.handleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
	self.handleLabel.textColor = [ITDTheme secondaryText];

	self.verified = [[UIImageView alloc] initWithImage:[ITDTheme verifiedBadge]];
	self.verified.translatesAutoresizingMaskIntoConstraints = NO;

	UIStackView *nameRow = [[UIStackView alloc] initWithArrangedSubviews:@[self.nameLabel, self.verified]];
	nameRow.axis = UILayoutConstraintAxisHorizontal;
	nameRow.spacing = 4;
	nameRow.alignment = UIStackViewAlignmentCenter;

	UIStackView *col = [[UIStackView alloc] initWithArrangedSubviews:@[nameRow, self.handleLabel]];
	col.axis = UILayoutConstraintAxisVertical;
	col.spacing = 2;

	UIStackView *root = [[UIStackView alloc] initWithArrangedSubviews:@[self.avatar, col]];
	root.axis = UILayoutConstraintAxisHorizontal;
	root.spacing = 12;
	root.alignment = UIStackViewAlignmentCenter;
	root.translatesAutoresizingMaskIntoConstraints = NO;
	[self.contentView addSubview:root];

	[NSLayoutConstraint activateConstraints:@[
		[self.avatar.widthAnchor constraintEqualToConstant:40],
		[self.avatar.heightAnchor constraintEqualToConstant:40],
		[root.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:8],
		[root.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
		[root.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
		[root.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-8],
	]];
	return self;
}

- (void)configureWithAuthor:(ITDAuthor *)a {
	[self.avatar setAvatar:a.avatar name:a.displayName];
	self.nameLabel.text = a.displayName.length ? a.displayName : (a.username ?: @"");
	self.nameLabel.nuksta = a.hasNuksta;
	self.handleLabel.text = a.username.length ? [@"@" stringByAppendingString:a.username] : @"";
	self.verified.hidden = !a.verified;
}

@end

@interface UserListViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSMutableArray<ITDAuthor *> *users;
@property (nonatomic, assign) NSInteger page;
@property (nonatomic, assign) BOOL hasMore;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, strong) UILabel *emptyLabel;
@end

@implementation UserListViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = (self.mode == ITDUserListModeFollowers) ? @"Подписчики" : @"Подписки";
	self.users = [NSMutableArray array];
	self.page = 1;
	self.hasMore = YES;

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.rowHeight = 56;
	self.tableView.separatorInset = UIEdgeInsetsMake(0, 68, 0, 0);
	[ITDTheme styleTableView:self.tableView];
	[self.tableView registerClass:[ITDListUserCell class] forCellReuseIdentifier:@"listUser"];
	[self.view addSubview:self.tableView];

	UIRefreshControl *rc = [[UIRefreshControl alloc] init];
	[rc addTarget:self action:@selector(reload) forControlEvents:UIControlEventValueChanged];
	self.tableView.refreshControl = rc;

	self.emptyLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 260, 60)];
	self.emptyLabel.textAlignment = NSTextAlignmentCenter;
	self.emptyLabel.textColor = [ITDTheme secondaryText];
	self.emptyLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];

	[self reload];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	self.emptyLabel.center = CGPointMake(CGRectGetMidX(self.tableView.bounds), CGRectGetMidY(self.tableView.bounds) - 40);
}

- (void)reload {
	self.page = 1;
	self.hasMore = YES;
	[self loadPage:1 replace:YES];
}

- (void)loadPage:(NSInteger)page replace:(BOOL)replace {
	if (self.loading) return;
	self.loading = YES;
	NSString *userId = self.user.uid ?: [ITDClient shared].currentUser.uid;
	if (!userId.length) { self.loading = NO; [self.tableView.refreshControl endRefreshing]; return; }

	__weak typeof(self) weakSelf = self;
	void (^handle)(NSArray<ITDAuthor *> *, BOOL, NSError *) = ^(NSArray<ITDAuthor *> *users, BOOL hasMore, NSError *error) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_) return;
		self_.loading = NO;
		[self_.tableView.refreshControl endRefreshing];
		if (error) return;
		if (replace) [self_.users removeAllObjects];
		NSMutableSet *ids = [NSMutableSet set];
		for (ITDAuthor *a in self_.users) if (a.uid) [ids addObject:a.uid];
		for (ITDAuthor *a in users) {
			if (a.uid && [ids containsObject:a.uid]) continue;
			[self_.users addObject:a];
			if (a.uid) [ids addObject:a.uid];
		}
		self_.hasMore = hasMore;
		self_.tableView.backgroundView = self_.users.count ? nil : self_.emptyLabel;
		[self_.tableView reloadData];
	};

	if (self.mode == ITDUserListModeFollowers) {
		[[ITDClient shared] loadFollowersForUser:userId page:page completion:handle];
	} else {
		[[ITDClient shared] loadFollowingForUser:userId page:page completion:handle];
	}
}

- (void)loadMore {
	if (!self.hasMore) return;
	self.page += 1;
	[self loadPage:self.page replace:NO];
}

#pragma mark - UITableView

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return self.users.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	ITDListUserCell *cell = [tableView dequeueReusableCellWithIdentifier:@"listUser" forIndexPath:indexPath];
	[cell configureWithAuthor:self.users[indexPath.row]];
	return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	ITDAuthor *a = self.users[indexPath.row];
	if (!a.username.length) return;
	ProfileViewController *vc = [[ProfileViewController alloc] init];
	vc.username = a.username;
	[self.navigationController pushViewController:vc animated:YES];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	if (scrollView.contentOffset.y < scrollView.contentSize.height - scrollView.bounds.size.height - 300) return;
	if (self.hasMore && !self.loading) [self loadMore];
}

@end