#import "ITD.h"

@interface ITDUserCell : UITableViewCell
@property (nonatomic, strong) ITDAvatarView *avatar;
@property (nonatomic, strong) ITDGradientLabel *nameLabel;
@property (nonatomic, strong) UILabel *handleLabel;
@property (nonatomic, strong) UIImageView *verified;
- (void)configureWithAuthor:(ITDAuthor *)a;
@end

@implementation ITDUserCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (!self) return nil;
	self.backgroundColor = [ITDTheme background];
	self.avatar = [[ITDAvatarView alloc] initWithFrame:CGRectMake(0, 0, 40, 40)];
	self.avatar.translatesAutoresizingMaskIntoConstraints = NO;
	self.nameLabel = [ITDGradientLabel new];
	self.nameLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
	self.nameLabel.textColor = [ITDTheme primaryText];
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

@interface ITDHashtagRowCell : UITableViewCell
@property (nonatomic, strong) UILabel *indexLabel;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *countLabel;
- (void)configureWithIndex:(NSInteger)index hashtag:(ITDHashtag *)h;
@end

@implementation ITDHashtagRowCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (!self) return nil;
	self.selectionStyle = UITableViewCellSelectionStyleNone;
	self.backgroundColor = [ITDTheme background];

	self.indexLabel = [UILabel new];
	self.indexLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightHeavy];
	self.indexLabel.textColor = [ITDTheme tint];
	[self.indexLabel.widthAnchor constraintEqualToConstant:32].active = YES;

	self.nameLabel = [UILabel new];
	self.nameLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightBold];
	self.nameLabel.textColor = [ITDTheme primaryText];

	self.countLabel = [UILabel new];
	self.countLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
	self.countLabel.textColor = [ITDTheme secondaryText];

	UIStackView *col = [[UIStackView alloc] initWithArrangedSubviews:@[self.nameLabel, self.countLabel]];
	col.axis = UILayoutConstraintAxisVertical;
	col.spacing = 2;

	UIStackView *root = [[UIStackView alloc] initWithArrangedSubviews:@[self.indexLabel, col]];
	root.axis = UILayoutConstraintAxisHorizontal;
	root.spacing = 12;
	root.alignment = UIStackViewAlignmentCenter;
	root.translatesAutoresizingMaskIntoConstraints = NO;
	[self.contentView addSubview:root];

	[NSLayoutConstraint activateConstraints:@[
		[root.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:10],
		[root.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
		[root.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
		[root.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-10],
	]];
	return self;
}

- (void)configureWithIndex:(NSInteger)index hashtag:(ITDHashtag *)h {
	self.indexLabel.text = [NSString stringWithFormat:@"%ld", (long)index + 1];
	self.nameLabel.text = [@"#" stringByAppendingString:h.name ?: @""];
	NSInteger n = h.postsCount;
	NSString *plural = @"постов";
	if (n % 10 == 1 && n % 100 != 11) plural = @"пост";
	else if (n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 10 || n % 100 >= 20)) plural = @"поста";
	self.countLabel.text = [NSString stringWithFormat:@"%@ %@", ITDCompactCount(n), plural];
}

@end

@interface ITDClansRowCell : UITableViewCell
@property (nonatomic, strong) UIStackView *outerStack;
- (void)configureWithClans:(NSArray<ITDClan *> *)clans width:(CGFloat)width;
@end

@implementation ITDClansRowCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (!self) return nil;
	self.selectionStyle = UITableViewCellSelectionStyleNone;
	self.backgroundColor = [ITDTheme background];

	self.outerStack = [[UIStackView alloc] init];
	self.outerStack.axis = UILayoutConstraintAxisVertical;
	self.outerStack.spacing = 8;
	self.outerStack.alignment = UIStackViewAlignmentFill;
	self.outerStack.translatesAutoresizingMaskIntoConstraints = NO;
	[self.contentView addSubview:self.outerStack];

	[NSLayoutConstraint activateConstraints:@[
		[self.outerStack.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:4],
		[self.outerStack.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
		[self.outerStack.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
		[self.outerStack.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-8],
	]];
	return self;
}

- (UIView *)pillForClan:(ITDClan *)c {
	UIView *pill = [[UIView alloc] init];
	pill.layer.cornerRadius = 16.0;
	pill.backgroundColor = [ITDTheme fieldBackground];
	pill.layer.borderWidth = 1.0;
	pill.layer.borderColor = [ITDTheme separator].CGColor;
	[pill setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
	[pill setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

	UILabel *emoji = [[UILabel alloc] init];
	emoji.text = c.avatar.length ? c.avatar : @"❔";
	emoji.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];

	UILabel *count = [[UILabel alloc] init];
	count.text = ITDCompactCount(c.memberCount);
	count.font = [UIFont systemFontOfSize:12 weight:UIFontWeightBold];
	count.textColor = [ITDTheme primaryText];

	UIStackView *inner = [[UIStackView alloc] initWithArrangedSubviews:@[emoji, count]];
	inner.axis = UILayoutConstraintAxisHorizontal;
	inner.spacing = 6;
	inner.alignment = UIStackViewAlignmentCenter;
	inner.translatesAutoresizingMaskIntoConstraints = NO;
	[pill addSubview:inner];
	[NSLayoutConstraint activateConstraints:@[
		[inner.topAnchor constraintEqualToAnchor:pill.topAnchor constant:7],
		[inner.bottomAnchor constraintEqualToAnchor:pill.bottomAnchor constant:-7],
		[inner.leadingAnchor constraintEqualToAnchor:pill.leadingAnchor constant:12],
		[inner.trailingAnchor constraintEqualToAnchor:pill.trailingAnchor constant:-12],
	]];
	return pill;
}

- (void)configureWithClans:(NSArray<ITDClan *> *)clans width:(CGFloat)width {
	for (UIView *v in [self.outerStack.arrangedSubviews copy]) {
		[self.outerStack removeArrangedSubview:v];
		[v removeFromSuperview];
	}

	NSMutableArray<UIView *> *pills = [NSMutableArray array];
	for (ITDClan *c in clans) {
		[pills addObject:[self pillForClan:c]];
	}

	CGFloat available = MAX(80.0, width - 8.0);
	NSMutableArray<NSArray<UIView *> *> *rowViews = [NSMutableArray array];
	NSMutableArray<UIView *> *currentRow = [NSMutableArray array];
	CGFloat currentWidth = 0;
	NSInteger maxPerRow = 8;

	for (UIView *pill in pills) {
		CGFloat w = [pill systemLayoutSizeFittingSize:CGSizeMake(CGFLOAT_MAX, 34)
				  withHorizontalFittingPriority:UILayoutPriorityFittingSizeLevel
						verticalFittingPriority:UILayoutPriorityRequired].width;
		if (currentRow.count > 0 && (currentWidth + 8 + w > available || currentRow.count >= maxPerRow)) {
			[rowViews addObject:currentRow];
			currentRow = [NSMutableArray array];
			currentWidth = 0;
		}
		[currentRow addObject:pill];
		currentWidth += w;
		if (currentRow.count > 1) currentWidth += 8;
	}
	if (currentRow.count > 0) [rowViews addObject:currentRow];

	for (NSArray<UIView *> *row in rowViews) {
		UIStackView *rowStack = [[UIStackView alloc] initWithArrangedSubviews:row];
		rowStack.axis = UILayoutConstraintAxisHorizontal;
		rowStack.spacing = 8;
		rowStack.alignment = UIStackViewAlignmentCenter;
		[self.outerStack addArrangedSubview:rowStack];
	}
}

@end

@interface SearchViewController () <UISearchResultsUpdating, UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UISearchController *searchController;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, strong) NSArray<ITDAuthor *> *users;
@property (nonatomic, strong) NSArray<ITDHashtag *> *hashtags;
@property (nonatomic, strong) NSArray<ITDHashtag *> *trendingHashtags;
@property (nonatomic, strong) NSArray<ITDClan *> *topClans;
@property (nonatomic, strong) NSTimer *debounce;
@property (nonatomic, copy) NSString *pendingQuery;
- (BOOL)isDiscovery;
- (void)loadDiscovery;
@end

@implementation SearchViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = @"Поиск";
	self.users = @[];
	self.hashtags = @[];

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.rowHeight = UITableViewAutomaticDimension;
	self.tableView.estimatedRowHeight = 60;
	[ITDTheme styleTableView:self.tableView];
	[self.tableView registerClass:[ITDUserCell class] forCellReuseIdentifier:@"user"];
	[self.tableView registerClass:[ITDHashtagRowCell class] forCellReuseIdentifier:@"hrow"];
	[self.tableView registerClass:[ITDClansRowCell class] forCellReuseIdentifier:@"crow"];
	[self.view addSubview:self.tableView];

	self.searchController = [[UISearchController alloc] initWithSearchResultsController:nil];
	self.searchController.searchResultsUpdater = self;
	self.searchController.obscuresBackgroundDuringPresentation = NO;
	self.searchController.searchBar.placeholder = @"Люди и хэштеги";
	self.searchController.searchBar.tintColor = [ITDTheme tint];
	self.definesPresentationContext = YES;
	self.navigationItem.searchController = self.searchController;
	self.navigationItem.hidesSearchBarWhenScrolling = NO;

	self.emptyLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 280, 60)];
	self.emptyLabel.text = @"Найдите людей и теги";
	self.emptyLabel.textAlignment = NSTextAlignmentCenter;
	self.emptyLabel.textColor = [ITDTheme secondaryText];
	self.emptyLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
	self.tableView.backgroundView = self.emptyLabel;

	[self loadDiscovery];
}

- (BOOL)isDiscovery { return self.pendingQuery.length == 0; }

- (void)loadDiscovery {
	self.trendingHashtags = @[];
	self.topClans = @[];
	__weak typeof(self) weakSelf = self;
	[[ITDClient shared] loadTrendingHashtags:^(NSArray<ITDHashtag *> *tags, NSError *error) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_ || !self_.isDiscovery) return;
		self_.trendingHashtags = tags ?: @[];
		self_.tableView.backgroundView = (self_.trendingHashtags.count + self_.topClans.count == 0) ? self_.emptyLabel : nil;
		[self_.tableView reloadData];
	}];
	[[ITDClient shared] loadTopClans:^(NSArray<ITDClan *> *clans, NSError *error) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_ || !self_.isDiscovery) return;
		self_.topClans = clans ?: @[];
		self_.tableView.backgroundView = (self_.trendingHashtags.count + self_.topClans.count == 0) ? self_.emptyLabel : nil;
		[self_.tableView reloadData];
	}];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	self.emptyLabel.center = CGPointMake(CGRectGetMidX(self.tableView.bounds),
										 CGRectGetMidY(self.tableView.bounds) - 40);
}

#pragma mark - Поиск

- (void)updateSearchResultsForSearchController:(UISearchController *)searchController {
	[self.debounce invalidate];
	NSString *q = [searchController.searchBar.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	self.pendingQuery = q;
	if (!q.length) {
		self.users = @[];
		self.hashtags = @[];
		[self loadDiscovery];
		self.tableView.backgroundView = (self.trendingHashtags.count + self.topClans.count == 0) ? self.emptyLabel : nil;
		[self.tableView reloadData];
		return;
	}
	self.debounce = [NSTimer scheduledTimerWithTimeInterval:0.35 target:self selector:@selector(runSearch) userInfo:nil repeats:NO];
}

- (void)runSearch {
	NSString *q = self.pendingQuery;
	if (!q.length) return;
	__weak typeof(self) weakSelf = self;
	[[ITDClient shared] search:q completion:^(NSArray<ITDAuthor *> *users, NSArray<ITDHashtag *> *hashtags, NSError *error) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_ || ![q isEqualToString:self_.pendingQuery]) return;
		self_.users = users ?: @[];
		self_.hashtags = hashtags ?: @[];
		self_.tableView.backgroundView = (self_.users.count + self_.hashtags.count == 0)
			? [self_ emptyViewForQuery:q] : nil;
		[self_.tableView reloadData];
	}];
}

- (UIView *)emptyViewForQuery:(NSString *)q {
	UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 280, 60)];
	l.text = [NSString stringWithFormat:@"Ничего не найдено по «%@»", q];
	l.textAlignment = NSTextAlignmentCenter;
	l.textColor = [ITDTheme secondaryText];
	l.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
	return l;
}

#pragma mark - UITableView

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	if ([self isDiscovery]) {
		return (self.trendingHashtags.count > 0 ? 1 : 0) + (self.topClans.count > 0 ? 1 : 0);
	}
	return (self.users.count > 0) + (self.hashtags.count > 0);
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if ([self isDiscovery]) {
		if (self.trendingHashtags.count > 0 && section == 0) return self.trendingHashtags.count;
		return 1;
	}
	if (self.users.count > 0 && section == 0) return self.users.count;
	return self.hashtags.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	if ([self isDiscovery]) return nil;
	if (self.users.count > 0) {
		return section == 0 ? @"Люди" : (self.hashtags.count ? @"Хэштеги" : nil);
	}
	return self.hashtags.count ? @"Хэштеги" : nil;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	if ([self isDiscovery]) return 44.0;
	return UITableViewAutomaticDimension;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	if (![self isDiscovery]) return nil;
	NSString *title = nil;
	if (self.trendingHashtags.count > 0) {
		title = (section == 0) ? @"Популярные хэштеги" : @"Топ кланов";
	} else {
		title = @"Топ кланов";
	}
	UIView *v = [[UIView alloc] initWithFrame:CGRectZero];
	v.backgroundColor = [ITDTheme background];
	UILabel *l = [[UILabel alloc] init];
	l.translatesAutoresizingMaskIntoConstraints = NO;
	l.text = title;
	l.font = [UIFont systemFontOfSize:18 weight:UIFontWeightBold];
	l.textColor = [ITDTheme primaryText];
	[v addSubview:l];
	[NSLayoutConstraint activateConstraints:@[
		[l.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:16],
		[l.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-16],
		[l.bottomAnchor constraintEqualToAnchor:v.bottomAnchor constant:-8],
	]];
	return v;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if ([self isDiscovery]) {
		if (self.trendingHashtags.count > 0 && indexPath.section == 0) {
			ITDHashtagRowCell *cell = [tableView dequeueReusableCellWithIdentifier:@"hrow" forIndexPath:indexPath];
			[cell configureWithIndex:indexPath.row hashtag:self.trendingHashtags[indexPath.row]];
			return cell;
		}
		ITDClansRowCell *cell = [tableView dequeueReusableCellWithIdentifier:@"crow" forIndexPath:indexPath];
		CGFloat w = CGRectGetWidth(tableView.bounds);
		if (w <= 0) w = CGRectGetWidth([UIScreen mainScreen].bounds);
		[cell configureWithClans:self.topClans width:w - 32.0];
		return cell;
	}
	BOOL usersSection = (self.users.count > 0 && indexPath.section == 0);
	if (usersSection) {
		ITDUserCell *cell = [tableView dequeueReusableCellWithIdentifier:@"user" forIndexPath:indexPath];
		[cell configureWithAuthor:self.users[indexPath.row]];
		return cell;
	}
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"tag"];
	if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"tag"];
	ITDHashtag *h = self.hashtags[indexPath.row];
	cell.backgroundColor = [ITDTheme background];
	cell.textLabel.textColor = [ITDTheme primaryText];
	cell.textLabel.text = [@"#" stringByAppendingString:h.name ?: @""];
	cell.textLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
	cell.detailTextLabel.text = [NSString stringWithFormat:@"%ld", (long)h.postsCount];
	cell.detailTextLabel.textColor = [ITDTheme secondaryText];
	return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	if ([self isDiscovery]) {
		if (self.trendingHashtags.count > 0 && indexPath.section == 0) {
			ITDHashtag *h = self.trendingHashtags[indexPath.row];
			HashtagViewController *vc = [[HashtagViewController alloc] init];
			vc.tag = h.name;
			[self.navigationController pushViewController:vc animated:YES];
		}
		return;
	}
	BOOL usersSection = (self.users.count > 0 && indexPath.section == 0);
	if (usersSection) {
		ITDAuthor *a = self.users[indexPath.row];
		ProfileViewController *vc = [[ProfileViewController alloc] init];
		vc.username = a.username;
		[self.navigationController pushViewController:vc animated:YES];
	} else {
		ITDHashtag *h = self.hashtags[indexPath.row];
		HashtagViewController *vc = [[HashtagViewController alloc] init];
		vc.tag = h.name;
		[self.navigationController pushViewController:vc animated:YES];
	}
}

@end