#import "ITD.h"

static NSArray<NSString *> *FeedTabKeys(void) {
	return @[@"popular", @"following", @"clan"];
}

@interface FeedViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UISegmentedControl *segmented;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, strong) NSMutableArray<NSMutableArray<ITDPost *> *> *tabPosts;
@property (nonatomic, strong) NSMutableArray *tabCursors;
@property (nonatomic, strong) NSMutableArray<NSNumber *> *tabHasMore;
@property (nonatomic, strong) NSMutableArray<NSNumber *> *tabLoading;
@property (nonatomic, assign) NSInteger currentTab;
@end

@implementation FeedViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = @"Лента";

	self.tabPosts = [NSMutableArray array];
	self.tabCursors = [NSMutableArray array];
	self.tabHasMore = [NSMutableArray array];
	self.tabLoading = [NSMutableArray array];
	for (int i = 0; i < 3; i++) {
		[self.tabPosts addObject:[NSMutableArray array]];
		[self.tabCursors addObject:[NSNull null]];
		[self.tabHasMore addObject:@YES];
		[self.tabLoading addObject:@NO];
	}

	self.segmented = [[UISegmentedControl alloc] initWithItems:@[@"Популярное", @"Подписки", @"Кланы"]];
	self.segmented.selectedSegmentIndex = 0;
	self.segmented.tintColor = [ITDTheme tint];
	[self.segmented setTitleTextAttributes:@{ NSFontAttributeName: [UIFont systemFontOfSize:13 weight:UIFontWeightMedium] }
								  forState:UIControlStateNormal];
	[self.segmented addTarget:self action:@selector(tabChanged) forControlEvents:UIControlEventValueChanged];
	self.navigationItem.titleView = self.segmented;

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.rowHeight = UITableViewAutomaticDimension;
	self.tableView.estimatedRowHeight = 180;
	self.tableView.separatorInset = UIEdgeInsetsMake(0, 16, 0, 16);
	self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
	[ITDTheme styleTableView:self.tableView];
	[self.tableView registerClass:[ITDPostCell class] forCellReuseIdentifier:@"post"];
	[self.view addSubview:self.tableView];

	UIRefreshControl *rc = [[UIRefreshControl alloc] init];
	[rc addTarget:self action:@selector(refreshPulled) forControlEvents:UIControlEventValueChanged];
	self.tableView.refreshControl = rc;

	self.emptyLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 260, 80)];
	self.emptyLabel.text = @"Здесь пока пусто";
	self.emptyLabel.textColor = [ITDTheme secondaryText];
	self.emptyLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
	self.emptyLabel.textAlignment = NSTextAlignmentCenter;
	self.emptyLabel.hidden = YES;
	[self.view addSubview:self.emptyLabel];

	[self loadTab:self.currentTab refresh:YES];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	self.emptyLabel.center = CGPointMake(CGRectGetMidX(self.tableView.bounds),
										 CGRectGetMidY(self.tableView.bounds) - 30);
}

- (NSMutableArray<ITDPost *> *)postsForCurrent {
	return self.tabPosts[self.currentTab];
}

#pragma mark - Загрузка

- (void)loadTab:(NSInteger)idx refresh:(BOOL)refresh {
	if (self.tabLoading[idx].boolValue) return;
	NSString *cursor = nil;
	if (!refresh) {
		id c = self.tabCursors[idx];
		if ([c isKindOfClass:[NSString class]] && [c length]) cursor = c;
		else return;
	}
	self.tabLoading[idx] = @YES;

	__weak typeof(self) weakSelf = self;
	NSString *tab = FeedTabKeys()[idx];
	[[ITDClient shared] loadFeedTab:tab cursor:cursor completion:^(NSArray<ITDPost *> *posts, NSString *nextCursor, NSError *error) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_) return;
		self_.tabLoading[idx] = @NO;
		if (error) {
			[self_.tableView.refreshControl endRefreshing];
			if (refresh) [self_ showError:error];
			return;
		}
		NSMutableArray *arr = self_.tabPosts[idx];
		if (refresh) [arr removeAllObjects];
		NSMutableSet *ids = [NSMutableSet set];
		for (ITDPost *p in arr) if (p.postId) [ids addObject:p.postId];
		for (ITDPost *p in posts) {
			if (p.postId && [ids containsObject:p.postId]) continue;
			[arr addObject:p];
			if (p.postId) [ids addObject:p.postId];
		}
		self_.tabCursors[idx] = nextCursor ?: [NSNull null];
		self_.tabHasMore[idx] = @(nextCursor != nil);
		[self_.tableView.refreshControl endRefreshing];
		if (idx == self_.currentTab) {
			[self_.tableView reloadData];
			[self_ updateEmptyState];
		}
	}];
}

- (void)updateEmptyState {
	BOOL empty = (self.postsForCurrent.count == 0) && !self.tabLoading[self.currentTab].boolValue;
	self.emptyLabel.hidden = !empty;
}

- (void)refreshPulled {
	[self loadTab:self.currentTab refresh:YES];
}

- (void)tabChanged {
	self.currentTab = self.segmented.selectedSegmentIndex;
	[self.tableView reloadData];
	[self updateEmptyState];
	if (self.postsForCurrent.count == 0) [self loadTab:self.currentTab refresh:YES];
}

- (void)showError:(NSError *)error {
	if (self.presentedViewController) return;
	NSString *msg = error.localizedDescription.length ? error.localizedDescription : @"Проверьте соединение";
	UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Не удалось загрузить"
															  message:msg
													   preferredStyle:UIAlertControllerStyleAlert];
	[a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
	[self presentViewController:a animated:YES completion:nil];
}

#pragma mark - UITableView

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return self.postsForCurrent.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	ITDPostCell *cell = [tableView dequeueReusableCellWithIdentifier:@"post" forIndexPath:indexPath];
	ITDPost *post = self.postsForCurrent[indexPath.row];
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
	ITDPost *post = self.postsForCurrent[indexPath.row];
	[self openPost:post];
}

- (void)openPost:(ITDPost *)post {
	if (!post) return;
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

- (void)handleLike:(ITDPost *)post {
	BOOL oldLiked = post.isLiked;
	NSInteger oldCount = post.likesCount;
	post.isLiked = !oldLiked;
	post.likesCount = MAX(0, oldCount + (post.isLiked ? 1 : -1));
	[self reloadPost:post];

	[[ITDClient shared] toggleLikePost:post.postId liked:post.isLiked completion:^(BOOL ok, BOOL liked, NSInteger count) {
		if (ok) {
			post.isLiked = liked;
			post.likesCount = count;
		} else {
			post.isLiked = oldLiked;
			post.likesCount = oldCount;
		}
		[self reloadPost:post];
	}];
}

- (void)reloadPost:(ITDPost *)post {
	NSArray *arr = self.postsForCurrent;
	NSUInteger idx = [arr indexOfObject:post];
	if (idx == NSNotFound) return;
	[self.tableView reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:idx inSection:0]]
						  withRowAnimation:UITableViewRowAnimationNone];
}

#pragma mark - Бесконечная прокрутка

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	if (scrollView.contentOffset.y < scrollView.contentSize.height - scrollView.bounds.size.height - 400) return;
	if (!self.tabHasMore[self.currentTab].boolValue) return;
	if (self.tabLoading[self.currentTab].boolValue) return;
	[self loadTab:self.currentTab refresh:NO];
}

@end