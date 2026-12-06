#import "ITD.h"
#import <math.h>

@interface ProfileViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIView *headerView;
@property (nonatomic, strong) ITDAvatarView *avatar;
@property (nonatomic, strong) UIImageView *bannerView;
@property (nonatomic, strong) CAGradientLayer *bannerFade;
@property (nonatomic, strong) UIView *onlineDot;
@property (nonatomic, strong) UIImageView *pinBadge;
@property (nonatomic, strong) UILabel *nicknameLabel;
@property (nonatomic, strong) UILabel *presenceLabel;
@property (nonatomic, strong) UILabel *registeredLabel;
@property (nonatomic, strong) UILabel *statPosts;
@property (nonatomic, strong) UILabel *statFollowers;
@property (nonatomic, strong) UILabel *statFollowing;
@property (nonatomic, strong) ITDGradientLabel *nameLabel;
@property (nonatomic, strong) UIImageView *verified;
@property (nonatomic, strong) UILabel *handleLabel;
@property (nonatomic, strong) UILabel *bioLabel;
@property (nonatomic, strong) UIButton *followButton;
@property (nonatomic, strong) UISegmentedControl *postsSegmented;
@property (nonatomic, strong) UIButton *plusButton;
@property (nonatomic, assign) BOOL showingLikes;
@property (nonatomic, strong) NSMutableArray<ITDPost *> *posts;
@property (nonatomic, copy) NSString *cursor;
@property (nonatomic, assign) BOOL hasMore;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, strong) ITDUser *user;
@end

@implementation ProfileViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.posts = [NSMutableArray array];
	self.hasMore = YES;

	if (self.username.length) {
		self.title = [@"@" stringByAppendingString:self.username];
	} else {
		self.title = @"Профиль";
		UIBarButtonItem *plus = [[UIBarButtonItem alloc] initWithImage:[ITDTheme iconNamed:@"plus" size:22]
																 style:UIBarButtonItemStylePlain
																target:self
																action:@selector(composeTapped)];
		UIBarButtonItem *settings = [[UIBarButtonItem alloc] initWithImage:[ITDTheme iconNamed:@"settings" size:22]
																	 style:UIBarButtonItemStylePlain
																	target:self
																	action:@selector(settingsTapped)];
		self.navigationItem.leftBarButtonItem = plus;
		self.navigationItem.rightBarButtonItem = settings;
	}

	self.postsSegmented = [[UISegmentedControl alloc] initWithItems:@[@"Посты", @"Лайки"]];
	self.postsSegmented.selectedSegmentIndex = 0;
	self.postsSegmented.tintColor = [ITDTheme tint];
	[self.postsSegmented setTitleTextAttributes:@{ NSFontAttributeName: [UIFont systemFontOfSize:13 weight:UIFontWeightMedium] }
									   forState:UIControlStateNormal];
	[self.postsSegmented addTarget:self action:@selector(postsSegmentChanged) forControlEvents:UIControlEventValueChanged];

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.rowHeight = UITableViewAutomaticDimension;
	self.tableView.estimatedRowHeight = 180;
	self.tableView.separatorInset = UIEdgeInsetsMake(0, 16, 0, 16);
	[ITDTheme styleTableView:self.tableView];
	[self.tableView registerClass:[ITDPostCell class] forCellReuseIdentifier:@"post"];
	[self.view addSubview:self.tableView];

	self.headerView = [self buildHeader];
	self.tableView.tableHeaderView = self.headerView;

	if (!self.username.length) {
		ITDUser *me = [ITDClient shared].currentUser;
		if (me) [self applyUser:me];
	}

	UIRefreshControl *rc = [[UIRefreshControl alloc] init];
	[rc addTarget:self action:@selector(reloadAll) forControlEvents:UIControlEventValueChanged];
	self.tableView.refreshControl = rc;

	[self reloadProfile];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	CGRect b = self.bannerView.bounds;
	self.bannerFade.frame = CGRectMake(0, b.size.height * 0.40, b.size.width, b.size.height * 0.60);
	[self sizeHeader];
}

- (void)sizeHeader {
	UIView *h = self.tableView.tableHeaderView;
	if (!h) return;
	CGFloat w = self.tableView.bounds.size.width;
	if (w <= 0) return;
	CGFloat nameW = MAX(60.0, w - 16.0 - 84.0 - 12.0 - 16.0 - 44.0);
	if (self.nameLabel && fabs(self.nameLabel.preferredMaxLayoutWidth - nameW) > 0.5) {
		self.nameLabel.preferredMaxLayoutWidth = nameW;
	}
	CGSize size = [h systemLayoutSizeFittingSize:CGSizeMake(w, 0)
				withHorizontalFittingPriority:UILayoutPriorityRequired
					  verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
	if (fabs(size.height - h.frame.size.height) > 0.5 || fabs(w - h.frame.size.width) > 0.5) {
		h.frame = CGRectMake(0, 0, w, MAX(size.height, 1));
		self.tableView.tableHeaderView = h;
	}
}

#pragma mark - Шапка

- (UIView *)buildHeader {
	UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 300)];

	self.bannerView = [[UIImageView alloc] init];
	self.bannerView.translatesAutoresizingMaskIntoConstraints = NO;
	self.bannerView.contentMode = UIViewContentModeScaleAspectFill;
	self.bannerView.clipsToBounds = YES;
	self.bannerView.backgroundColor = [ITDTheme fieldBackground];
	self.bannerView.userInteractionEnabled = YES;
	[self.bannerView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(bannerTapped)]];
	[header addSubview:self.bannerView];

	self.bannerFade = [CAGradientLayer layer];
	self.bannerFade.colors = @[ (id)[UIColor clearColor].CGColor, (id)[ITDTheme background].CGColor ];
	self.bannerFade.locations = @[ @0.0, @1.0 ];
	[self.bannerView.layer addSublayer:self.bannerFade];

	self.avatar = [[ITDAvatarView alloc] initWithFrame:CGRectMake(0, 0, 84, 84)];
	self.avatar.translatesAutoresizingMaskIntoConstraints = NO;
	self.avatar.layer.borderWidth = 3.0;
	self.avatar.layer.borderColor = [ITDTheme background].CGColor;
	[header addSubview:self.avatar];

	self.onlineDot = [[UIView alloc] init];
	self.onlineDot.translatesAutoresizingMaskIntoConstraints = NO;
	self.onlineDot.backgroundColor = [UIColor colorWithRed:0.20 green:0.78 blue:0.35 alpha:1.0];
	self.onlineDot.layer.cornerRadius = 7.0;
	self.onlineDot.layer.borderWidth = 2.0;
	self.onlineDot.layer.borderColor = [ITDTheme background].CGColor;
	self.onlineDot.hidden = YES;
	[header addSubview:self.onlineDot];

	self.nameLabel = [[ITDGradientLabel alloc] init];
	self.nameLabel.font = [UIFont systemFontOfSize:20 weight:UIFontWeightBold];
	self.nameLabel.textColor = [ITDTheme primaryText];
	self.nameLabel.numberOfLines = 2;
	self.nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;

	self.verified = [[UIImageView alloc] initWithImage:[ITDTheme verifiedBadge]];
	self.verified.translatesAutoresizingMaskIntoConstraints = NO;
	self.verified.hidden = YES;
	{
		NSLayoutConstraint *w = [self.verified.widthAnchor constraintEqualToConstant:18];
		NSLayoutConstraint *h = [self.verified.heightAnchor constraintEqualToConstant:18];
		w.priority = 998; h.priority = 998;
		[w setActive:YES]; [h setActive:YES];
	}

	self.pinBadge = [[UIImageView alloc] init];
	self.pinBadge.contentMode = UIViewContentModeScaleAspectFit;
	self.pinBadge.translatesAutoresizingMaskIntoConstraints = NO;
	self.pinBadge.hidden = YES;
	{
		NSLayoutConstraint *w = [self.pinBadge.widthAnchor constraintEqualToConstant:18];
		NSLayoutConstraint *h = [self.pinBadge.heightAnchor constraintEqualToConstant:18];
		w.priority = 998; h.priority = 998;
		[w setActive:YES]; [h setActive:YES];
	}

	self.nicknameLabel = [UILabel new];
	self.nicknameLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
	self.nicknameLabel.textColor = [ITDTheme secondaryText];
	self.nicknameLabel.hidden = YES;

	[self.nameLabel setContentHuggingPriority:UILayoutPriorityDefaultHigh forAxis:UILayoutConstraintAxisHorizontal];

	UIView *nameSpacer = [[UIView alloc] init];
	[nameSpacer setContentHuggingPriority:1 forAxis:UILayoutConstraintAxisHorizontal];

	UIStackView *nameRow = [[UIStackView alloc] initWithArrangedSubviews:@[self.nameLabel, self.verified, self.pinBadge, nameSpacer]];
	nameRow.axis = UILayoutConstraintAxisHorizontal;
	nameRow.spacing = 4;
	nameRow.alignment = UIStackViewAlignmentCenter;

	self.handleLabel = [UILabel new];
	self.handleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
	self.handleLabel.textColor = [ITDTheme secondaryText];

	UIStackView *rightStack = [[UIStackView alloc] initWithArrangedSubviews:@[nameRow, self.handleLabel, self.nicknameLabel]];
	rightStack.axis = UILayoutConstraintAxisVertical;
	rightStack.spacing = 2;
	rightStack.alignment = UIStackViewAlignmentFill;
	rightStack.translatesAutoresizingMaskIntoConstraints = NO;
	[header addSubview:rightStack];

	self.statPosts = [self statValueLabel];
	self.statFollowers = [self statValueLabel];
	self.statFollowing = [self statValueLabel];
	UIStackView *stats = [[UIStackView alloc] initWithArrangedSubviews:@[
		[self statColumn:self.statPosts title:@"Посты" tag:1],
		[self statColumn:self.statFollowers title:@"Подписчики" tag:2],
		[self statColumn:self.statFollowing title:@"Подписки" tag:3],
	]];
	stats.axis = UILayoutConstraintAxisHorizontal;
	stats.distribution = UIStackViewDistributionFillEqually;
	stats.alignment = UIStackViewAlignmentCenter;

	self.bioLabel = [UILabel new];
	self.bioLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
	self.bioLabel.textColor = [ITDTheme primaryText];
	self.bioLabel.numberOfLines = 0;

	self.presenceLabel = [UILabel new];
	self.presenceLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
	self.presenceLabel.textColor = [ITDTheme secondaryText];
	self.presenceLabel.hidden = YES;

	self.registeredLabel = [UILabel new];
	self.registeredLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
	self.registeredLabel.textColor = [ITDTheme secondaryText];
	self.registeredLabel.hidden = YES;

	self.followButton = [UIButton buttonWithType:UIButtonTypeSystem];
	self.followButton.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
	self.followButton.layer.cornerRadius = 8.0;
	self.followButton.hidden = YES;
	{
		NSLayoutConstraint *fh = [self.followButton.heightAnchor constraintEqualToConstant:38];
		fh.priority = 998;
		fh.active = YES;
	}
	[self.followButton addTarget:self action:@selector(followTapped) forControlEvents:UIControlEventTouchUpInside];

	UIStackView *lower = [[UIStackView alloc] initWithArrangedSubviews:@[stats, self.bioLabel, self.presenceLabel, self.registeredLabel, self.followButton]];
	lower.axis = UILayoutConstraintAxisVertical;
	lower.spacing = 8;
	lower.translatesAutoresizingMaskIntoConstraints = NO;
	[lower setCustomSpacing:12 afterView:self.bioLabel];
	[lower setCustomSpacing:4 afterView:self.presenceLabel];
	[lower setCustomSpacing:12 afterView:self.registeredLabel];
	[header addSubview:lower];

	[NSLayoutConstraint activateConstraints:@[
		[self.bannerView.topAnchor constraintEqualToAnchor:header.topAnchor],
		[self.bannerView.leadingAnchor constraintEqualToAnchor:header.leadingAnchor],
		[self.bannerView.trailingAnchor constraintEqualToAnchor:header.trailingAnchor],
		[self.bannerView.heightAnchor constraintEqualToAnchor:header.widthAnchor multiplier:380.0 / 1100.0],

		[self.avatar.leadingAnchor constraintEqualToAnchor:header.leadingAnchor constant:16],
		[self.avatar.widthAnchor constraintEqualToConstant:84],
		[self.avatar.heightAnchor constraintEqualToConstant:84],
		[self.avatar.centerYAnchor constraintEqualToAnchor:self.bannerView.bottomAnchor],

		[rightStack.leadingAnchor constraintEqualToAnchor:self.avatar.trailingAnchor constant:12],
		[rightStack.trailingAnchor constraintEqualToAnchor:header.trailingAnchor constant:-16],
		[rightStack.centerYAnchor constraintEqualToAnchor:self.avatar.centerYAnchor],

		[self.onlineDot.widthAnchor constraintEqualToConstant:14],
		[self.onlineDot.heightAnchor constraintEqualToConstant:14],
		[self.onlineDot.centerXAnchor constraintEqualToAnchor:self.avatar.centerXAnchor constant:30],
		[self.onlineDot.centerYAnchor constraintEqualToAnchor:self.avatar.centerYAnchor constant:30],

		[lower.topAnchor constraintEqualToAnchor:self.avatar.bottomAnchor constant:14],
		[lower.leadingAnchor constraintEqualToAnchor:header.leadingAnchor constant:16],
		[lower.trailingAnchor constraintEqualToAnchor:header.trailingAnchor constant:-16],
		[lower.bottomAnchor constraintEqualToAnchor:header.bottomAnchor constant:-16],
	]];
	return header;
}

- (UILabel *)statValueLabel {
	UILabel *l = [UILabel new];
	l.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
	l.textColor = [ITDTheme primaryText];
	l.textAlignment = NSTextAlignmentCenter;
	l.text = @"0";
	return l;
}

- (UIView *)statColumn:(UILabel *)value title:(NSString *)title tag:(NSInteger)tag {
	UILabel *t = [UILabel new];
	t.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
	t.textColor = [ITDTheme secondaryText];
	t.textAlignment = NSTextAlignmentCenter;
	t.text = title;
	UIStackView *s = [[UIStackView alloc] initWithArrangedSubviews:@[value, t]];
	s.axis = UILayoutConstraintAxisVertical;
	s.spacing = 2;
	s.tag = tag;
	s.userInteractionEnabled = YES;
	[s addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(statTapped:)]];
	return s;
}

- (void)statTapped:(UITapGestureRecognizer *)g {
	if (g.view.tag == 2) [self openUserList:ITDUserListModeFollowers];
	else if (g.view.tag == 3) [self openUserList:ITDUserListModeFollowing];
}

- (void)openUserList:(ITDUserListMode)mode {
	ITDUser *u = self.user ?: [ITDClient shared].currentUser;
	if (!u) return;
	UserListViewController *vc = [[UserListViewController alloc] init];
	vc.mode = mode;
	vc.user = u;
	[self.navigationController pushViewController:vc animated:YES];
}

- (void)applyUser:(ITDUser *)u {
	self.user = u;
	[self.avatar setAvatar:u.avatar name:u.displayName];
	self.nameLabel.text = u.displayName.length ? u.displayName : (u.username ?: @"");
	self.nameLabel.nuksta = u.hasNuksta;
	self.verified.hidden = !u.verified;

	self.pinBadge.image = u.pin ? [ITDTheme pinImageForPin:u.pin] : nil;
	self.pinBadge.hidden = (u.pin == nil);
	if (u.pin) {
		NSString *pinURL = ITDPinURL(u.pin);
		if (pinURL.length) [ITDImageLoader loadURL:pinURL into:self.pinBadge];
	}
	self.nicknameLabel.text = u.nickname;
	self.nicknameLabel.hidden = (u.nickname.length == 0);

	NSString *bannerURL = ITDMediaURLString(u.banner);
	self.bannerView.image = nil;
	if (bannerURL.length) [ITDImageLoader loadURL:bannerURL into:self.bannerView];

	self.handleLabel.text = u.username.length ? [@"@" stringByAppendingString:u.username] : @"";
	self.bioLabel.text = u.bio ?: @"";
	self.bioLabel.hidden = (u.bio.length == 0);

	self.onlineDot.hidden = !u.online;

	NSString *presence = u.online ? nil : ITDLastSeenText(u.lastSeenUnit, u.lastSeenValue, NO);
	self.presenceLabel.text = presence;
	self.presenceLabel.hidden = (presence.length == 0);
	self.presenceLabel.textColor = [ITDTheme secondaryText];

	NSString *registered = ITDRegistrationDate(u.createdAt);
	self.registeredLabel.text = registered;
	self.registeredLabel.hidden = (registered.length == 0);

	self.statPosts.text = ITDCompactCount(u.postsCount);
	self.statFollowers.text = ITDCompactCount(u.followersCount);
	self.statFollowing.text = ITDCompactCount(u.followingCount);

	BOOL isMe = (self.username.length == 0);
	self.followButton.hidden = isMe;
	if (!isMe) {
		BOOL following = u.isFollowing;
		[self.followButton setTitle:(following ? @"Вы подписаны" : @"Подписаться") forState:UIControlStateNormal];
		if (following) {
			self.followButton.backgroundColor = [ITDTheme background];
			[self.followButton setTitleColor:[ITDTheme primaryText] forState:UIControlStateNormal];
			self.followButton.layer.borderWidth = 1.0;
			self.followButton.layer.borderColor = [ITDTheme separator].CGColor;
		} else {
			self.followButton.backgroundColor = [ITDTheme tint];
			[self.followButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
			self.followButton.layer.borderWidth = 0.0;
		}
	}
	[self sizeHeader];
}

- (NSString *)formatCount:(NSInteger)n {
	if (n < 1000) return [NSString stringWithFormat:@"%ld", (long)n];
	if (n < 1000000) return [NSString stringWithFormat:@"%.1fK", n / 1000.0];
	return [NSString stringWithFormat:@"%.1fM", n / 1000000.0];
}

#pragma mark - Загрузка

- (void)reloadAll {
	[self reloadProfile];
}

- (void)reloadProfile {
	__weak typeof(self) weakSelf = self;
	if (self.username.length) {
		[[ITDClient shared] loadUser:self.username completion:^(ITDUser *user, NSError *error) {
			__strong typeof(weakSelf) self_ = weakSelf;
			if (!self_) return;
			if (user) [self_ applyUser:user];
			[self_ loadPosts:NO];
		}];
	} else {
		[[ITDClient shared] loadOwnProfile:^(ITDUser *user, NSError *error) {
			__strong typeof(weakSelf) self_ = weakSelf;
			if (!self_) return;
			if (user) [self_ applyUser:user];
			[self_ loadPosts:NO];
		}];
	}
}

- (void)loadPosts:(BOOL)append {
	if (self.loading) return;
	if (append && (!self.hasMore || !self.cursor.length)) return;
	self.loading = YES;
	NSString *uname = self.username.length ? self.username : ([ITDClient shared].currentUser.username ?: @"");
	if (!uname.length) { self.loading = NO; return; }
	__weak typeof(self) weakSelf = self;
	void (^handle)(NSArray<ITDPost *> *, NSString *, NSError *) = ^(NSArray<ITDPost *> *posts, NSString *nextCursor, NSError *error) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_) return;
		self_.loading = NO;
		[self_.tableView.refreshControl endRefreshing];
		if (error) return;
		if (!append) [self_.posts removeAllObjects];
		NSMutableSet *ids = [NSMutableSet set];
		for (ITDPost *p in self_.posts) if (p.postId) [ids addObject:p.postId];
		for (ITDPost *p in posts) {
			if (p.postId && [ids containsObject:p.postId]) continue;
			[self_.posts addObject:p];
		}
		self_.cursor = nextCursor;
		self_.hasMore = (nextCursor != nil);
		[self_.tableView reloadData];
		if (!append && posts.count && self_.user.username.length) {
			ITDPost *first = posts.firstObject;
			if (first.author.username.length && [first.author.username isEqualToString:self_.user.username]) {
				self_.user.hasNuksta = first.author.hasNuksta;
				self_.nameLabel.nuksta = first.author.hasNuksta;
			}
		}
	};
	if (self.showingLikes) {
		[[ITDClient shared] loadUserLikedPosts:uname cursor:(append ? self.cursor : nil) completion:handle];
	} else {
		[[ITDClient shared] loadUserPosts:uname cursor:(append ? self.cursor : nil) completion:handle];
	}
}

- (void)postsSegmentChanged {
	self.showingLikes = (self.postsSegmented.selectedSegmentIndex == 1);
	[self.posts removeAllObjects];
	self.cursor = nil;
	self.hasMore = YES;
	[self.tableView reloadData];
	[self loadPosts:NO];
}

- (void)composeTapped {
	BOOL isMe = (self.username.length == 0) || [self.username isEqualToString:[ITDClient shared].currentUser.username];
	CreatePostViewController *vc = [[CreatePostViewController alloc] init];
	vc.wallRecipientId = isMe ? nil : self.user.uid;
	__weak typeof(self) weakSelf = self;
	vc.onPosted = ^{
		__strong typeof(weakSelf) self_ = weakSelf;
		if (self_) [self_ loadPosts:NO];
	};
	UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
	[ITDTheme styleNavigationBar:nav.navigationBar];
	[self presentViewController:nav animated:YES completion:nil];
}

#pragma mark - Действия

- (void)followTapped {
	if (!self.user) return;
	BOOL follow = !self.user.isFollowing;
	self.followButton.enabled = NO;
	__weak typeof(self) weakSelf = self;
	[[ITDClient shared] followUser:self.user.uid follow:follow completion:^(BOOL ok) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_) return;
		self_.followButton.enabled = YES;
		if (!ok) return;
		self_.user.isFollowing = follow;
		self_.user.followersCount = MAX(0, self_.user.followersCount + (follow ? 1 : -1));
		[self_ applyUser:self_.user];
	}];
}

- (void)logoutTapped {
	UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Выйти из аккаунта?"
															  message:nil
													   preferredStyle:UIAlertControllerStyleActionSheet];
	[a addAction:[UIAlertAction actionWithTitle:@"Выйти" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
		[[ITDClient shared] logout];
	}]];
	[a addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
	a.popoverPresentationController.barButtonItem = self.navigationItem.rightBarButtonItem;
	[self presentViewController:a animated:YES completion:nil];
}

#pragma mark - UITableView

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	return 48.0;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	UIView *v = [[UIView alloc] initWithFrame:CGRectZero];
	v.backgroundColor = [ITDTheme background];
	[self.postsSegmented removeFromSuperview];
	self.postsSegmented.translatesAutoresizingMaskIntoConstraints = NO;
	[v addSubview:self.postsSegmented];
	[NSLayoutConstraint activateConstraints:@[
		[self.postsSegmented.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:16],
		[self.postsSegmented.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-16],
		[self.postsSegmented.centerYAnchor constraintEqualToAnchor:v.centerYAnchor],
	]];
	return v;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return self.posts.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	ITDPostCell *cell = [tableView dequeueReusableCellWithIdentifier:@"post" forIndexPath:indexPath];
	ITDPost *post = self.posts[indexPath.row];
	[cell configureWithPost:post];
	__weak typeof(self) weakSelf = self;
	cell.onLike = ^(ITDPost *p) { [weakSelf handleLike:p]; };
	cell.onComment = ^(ITDPost *p) { [weakSelf openPost:p]; };
	cell.onAuthor = ^(ITDAuthor *a) { [weakSelf openUser:a]; };
	cell.onImage = ^(NSString *u) { [weakSelf openImage:u]; };
	return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	[self openPost:self.posts[indexPath.row]];
}

- (void)openPost:(ITDPost *)post {
	PostDetailViewController *vc = [[PostDetailViewController alloc] init];
	vc.post = post;
	[self.navigationController pushViewController:vc animated:YES];
}

- (void)openUser:(ITDAuthor *)author {
	if (!author.username.length) return;
	ProfileViewController *vc = [[ProfileViewController alloc] init];
	vc.username = author.username;
	[self.navigationController pushViewController:vc animated:YES];
}

- (void)openImage:(NSString *)url {
	if (!url.length) return;
	ITDImageViewController *vc = [[ITDImageViewController alloc] initWithURL:url];
	[self presentViewController:vc animated:YES completion:nil];
}

- (void)bannerTapped {
	if (!self.user) return;
	NSString *url = ITDMediaURLString(self.user.banner);
	if (url.length) [self openImage:url];
}

- (void)settingsTapped {
	SettingsViewController *vc = [[SettingsViewController alloc] init];
	[self.navigationController pushViewController:vc animated:YES];
}

- (void)handleLike:(ITDPost *)post {
	BOOL oldLiked = post.isLiked;
	NSInteger oldCount = post.likesCount;
	post.isLiked = !oldLiked;
	post.likesCount = MAX(0, oldCount + (post.isLiked ? 1 : -1));
	NSInteger idx = [self.posts indexOfObject:post];
	if (idx != NSNotFound) {
		[self.tableView reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:idx inSection:0]]
							  withRowAnimation:UITableViewRowAnimationNone];
	}
	[[ITDClient shared] toggleLikePost:post.postId liked:post.isLiked completion:^(BOOL ok, BOOL liked, NSInteger count) {
		if (ok) { post.isLiked = liked; post.likesCount = count; }
		else { post.isLiked = oldLiked; post.likesCount = oldCount; }
		NSInteger i = [self.posts indexOfObject:post];
		if (i != NSNotFound) {
			[self.tableView reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:i inSection:0]]
								  withRowAnimation:UITableViewRowAnimationNone];
		}
	}];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	if (scrollView.contentOffset.y < scrollView.contentSize.height - scrollView.bounds.size.height - 400) return;
	[self loadPosts:YES];
}

@end