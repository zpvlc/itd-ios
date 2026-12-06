#import "ITD.h"

@interface HashtagViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSMutableArray<ITDPost *> *posts;
@property (nonatomic, copy) NSString *cursor;
@property (nonatomic, assign) BOOL hasMore;
@property (nonatomic, assign) BOOL loading;
@end

@implementation HashtagViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = self.tag.length ? [@"#" stringByAppendingString:self.tag] : @"Хэштег";
	self.posts = [NSMutableArray array];
	self.hasMore = YES;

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

	UIRefreshControl *rc = [[UIRefreshControl alloc] init];
	[rc addTarget:self action:@selector(reload) forControlEvents:UIControlEventValueChanged];
	self.tableView.refreshControl = rc;

	[self loadMore:NO];
}

- (void)reload { [self loadMore:NO]; }

- (void)loadMore:(BOOL)append {
	if (self.loading) return;
	if (append && (!self.hasMore || !self.cursor.length)) return;
	self.loading = YES;
	__weak typeof(self) weakSelf = self;
	[[ITDClient shared] loadHashtagPosts:self.tag cursor:(append ? self.cursor : nil)
							  completion:^(NSArray<ITDPost *> *posts, NSString *nextCursor, NSError *error) {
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
	}];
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
	[self loadMore:YES];
}

@end