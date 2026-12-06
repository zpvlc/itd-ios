#import "ITD.h"

#pragma mark - Ячейка комментария

@interface ITDCommentCell : UITableViewCell
@property (nonatomic, strong) ITDAvatarView *avatar;
@property (nonatomic, strong) ITDGradientLabel *nameLabel;
@property (nonatomic, strong) UILabel *timeLabel;
@property (nonatomic, strong) UILabel *contentLabel;
@property (nonatomic, strong) UIImageView *attachmentView;
@property (nonatomic, strong) NSLayoutConstraint *attachmentHeight;
@property (nonatomic, strong) UIButton *likeButton;
@property (nonatomic, strong) UIButton *replyButton;
@property (nonatomic, strong) UIButton *repliesButton;
@property (nonatomic, strong) UIStackView *repliesStack;
@property (nonatomic, strong) UIStackView *mediaStack;
@property (nonatomic, strong) UIButton *moreButton;
@property (nonatomic, strong) NSMutableArray<NSString *> *cellImageURLs;
@property (nonatomic, strong) NSMutableArray<NSString *> *cellAudioURLs;
@property (nonatomic, strong) NSMutableArray<NSString *> *cellVideoURLs;
@property (nonatomic, strong) NSMutableArray<ITDComment *> *replyItems;
@property (nonatomic, strong) ITDAuthor *author;
@property (nonatomic, strong) ITDComment *comment;
@property (nonatomic, copy, nullable) void (^onAuthor)(ITDAuthor *author);
@property (nonatomic, copy, nullable) void (^onImage)(NSString *url);
@property (nonatomic, copy, nullable) void (^onLike)(ITDComment *comment);
@property (nonatomic, copy, nullable) void (^onReply)(ITDComment *comment);
@property (nonatomic, copy, nullable) void (^onToggleReplies)(ITDComment *comment);
@property (nonatomic, copy, nullable) void (^onLikeReply)(ITDComment *reply);
@property (nonatomic, copy, nullable) void (^onReplyToReply)(ITDComment *reply, ITDComment *parent);
@property (nonatomic, copy, nullable) void (^onMore)(ITDComment *comment);
@property (nonatomic, copy, nullable) void (^onMoreReply)(ITDComment *reply, ITDComment *parent);
@property (nonatomic, copy) NSString *currentImageURL;
- (void)configureWithComment:(ITDComment *)c;
- (UIButton *)actionButtonWithIcon:(nullable NSString *)icon title:(NSString *)title;
- (UIView *)replyViewFor:(ITDComment *)reply index:(NSInteger)index;
- (void)updateLikeButton;
- (void)buildMediaForAttachments:(NSArray<ITDAttachment *> *)attachments intoStack:(UIStackView *)stack;
- (void)clearMediaStack:(UIStackView *)stack;
@end

@implementation ITDCommentCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (!self) return nil;
	self.selectionStyle = UITableViewCellSelectionStyleNone;

	self.backgroundColor = [ITDTheme background];
	self.replyItems = [NSMutableArray array];
	self.cellImageURLs = [NSMutableArray array];
	self.cellAudioURLs = [NSMutableArray array];
	self.cellVideoURLs = [NSMutableArray array];

	self.avatar = [[ITDAvatarView alloc] initWithFrame:CGRectMake(0, 0, 32, 32)];
	self.avatar.translatesAutoresizingMaskIntoConstraints = NO;
	self.nameLabel = [ITDGradientLabel new];
	self.nameLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
	self.nameLabel.textColor = [ITDTheme primaryText];
	self.nameLabel.numberOfLines = 1;
	self.nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;

	self.avatar.userInteractionEnabled = YES;
	[self.avatar addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(authorTapped)]];
	self.nameLabel.userInteractionEnabled = YES;
	[self.nameLabel addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(authorTapped)]];
	self.timeLabel = [UILabel new];
	self.timeLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
	self.timeLabel.textColor = [ITDTheme tertiaryText];
	[self.timeLabel setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
	[self.timeLabel setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
	self.contentLabel = [UILabel new];
	self.contentLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
	self.contentLabel.textColor = [ITDTheme primaryText];
	self.contentLabel.numberOfLines = 0;

	self.attachmentView = [[UIImageView alloc] init];
	self.attachmentView.contentMode = UIViewContentModeScaleAspectFill;
	self.attachmentView.clipsToBounds = YES;
	self.attachmentView.layer.cornerRadius = 10.0;
	self.attachmentView.backgroundColor = [ITDTheme fieldBackground];
	self.attachmentView.hidden = YES;
	self.attachmentView.translatesAutoresizingMaskIntoConstraints = NO;
	self.attachmentHeight = [self.attachmentView.heightAnchor constraintEqualToConstant:170];
	self.attachmentHeight.active = NO;
	self.attachmentView.userInteractionEnabled = YES;
	[self.attachmentView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(imageTapped)]];

	self.likeButton = [self actionButtonWithIcon:@"heart" title:@"0"];
	[self.likeButton addTarget:self action:@selector(likeTapped) forControlEvents:UIControlEventTouchUpInside];
	self.replyButton = [self actionButtonWithIcon:nil title:@"Ответить"];
	self.replyButton.tintColor = [ITDTheme tint];
	[self.replyButton addTarget:self action:@selector(replyTapped) forControlEvents:UIControlEventTouchUpInside];
	self.repliesButton = [self actionButtonWithIcon:nil title:@"Показать ответы"];
	self.repliesButton.tintColor = [ITDTheme tint];
	[self.repliesButton addTarget:self action:@selector(repliesTapped) forControlEvents:UIControlEventTouchUpInside];
	self.repliesButton.hidden = YES;

	UIView *actionsSpacer = [[UIView alloc] init];
	[actionsSpacer setContentHuggingPriority:1 forAxis:UILayoutConstraintAxisHorizontal];
	UIStackView *actions = [[UIStackView alloc] initWithArrangedSubviews:@[self.replyButton, actionsSpacer, self.likeButton]];
	actions.axis = UILayoutConstraintAxisHorizontal;
	actions.spacing = 16;
	actions.alignment = UIStackViewAlignmentCenter;

	self.moreButton = [UIButton buttonWithType:UIButtonTypeSystem];
	[self.moreButton setImage:[[ITDTheme iconNamed:@"more" size:16] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]
					 forState:UIControlStateNormal];
	self.moreButton.tintColor = [ITDTheme secondaryText];
	[self.moreButton addTarget:self action:@selector(moreTapped) forControlEvents:UIControlEventTouchUpInside];
	[self.moreButton.widthAnchor constraintEqualToConstant:20].active = YES;
	[self.moreButton.heightAnchor constraintEqualToConstant:20].active = YES;

	self.mediaStack = [[UIStackView alloc] init];
	self.mediaStack.axis = UILayoutConstraintAxisVertical;
	self.mediaStack.spacing = 6;

	self.repliesStack = [[UIStackView alloc] init];
	self.repliesStack.axis = UILayoutConstraintAxisVertical;
	self.repliesStack.spacing = 14;

	UIView *headSpacer = [[UIView alloc] init];
	[headSpacer setContentHuggingPriority:1 forAxis:UILayoutConstraintAxisHorizontal];
	UIStackView *head = [[UIStackView alloc] initWithArrangedSubviews:@[self.nameLabel, headSpacer, self.timeLabel, self.moreButton]];
	head.axis = UILayoutConstraintAxisHorizontal;
	head.spacing = 6;
	head.alignment = UIStackViewAlignmentFirstBaseline;

	UIStackView *col = [[UIStackView alloc] initWithArrangedSubviews:@[head, self.contentLabel, self.mediaStack, actions, self.repliesButton, self.repliesStack]];
	col.axis = UILayoutConstraintAxisVertical;
	col.spacing = 4;

	UIStackView *root = [[UIStackView alloc] initWithArrangedSubviews:@[self.avatar, col]];
	root.axis = UILayoutConstraintAxisHorizontal;
	root.spacing = 10;
	root.alignment = UIStackViewAlignmentTop;
	root.translatesAutoresizingMaskIntoConstraints = NO;
	[self.contentView addSubview:root];

	[NSLayoutConstraint activateConstraints:@[
		[self.avatar.widthAnchor constraintEqualToConstant:32],
		[self.avatar.heightAnchor constraintEqualToConstant:32],
		[root.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:10],
		[root.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
		[root.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
		[root.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-10],
	]];
	return self;
}

- (void)configureWithComment:(ITDComment *)c {
	self.author = c.author;
	[self.avatar setAvatar:c.author.avatar name:c.author.displayName];
	self.nameLabel.text = c.author.displayName.length ? c.author.displayName : (c.author.username ?: @"");
	self.nameLabel.nuksta = c.author.hasNuksta;
	self.timeLabel.text = ITDTimeAgo(c.createdAt);
	self.contentLabel.text = c.content ?: @"";
	self.contentLabel.hidden = (self.contentLabel.text.length == 0);

	NSString *imageURL = nil;
	for (ITDAttachment *att in c.attachments) {
		if (att.url.length) { imageURL = att.url; break; }
	}
	self.currentImageURL = imageURL;
	[self clearMediaStack:self.mediaStack];
	[self buildMediaForAttachments:c.attachments intoStack:self.mediaStack];

	self.comment = c;
	[self updateLikeButton];

	self.repliesButton.hidden = (c.repliesCount <= 0 || c.replies.count > 0);
	if (!self.repliesButton.hidden) {
		[self.repliesButton setTitle:[NSString stringWithFormat:@"Показать ответы (%ld)", (long)c.repliesCount]
							forState:UIControlStateNormal];
	}

	for (UIView *v in [self.repliesStack.arrangedSubviews copy]) {
		[self.repliesStack removeArrangedSubview:v];
		[v removeFromSuperview];
	}
	[self.replyItems removeAllObjects];
	for (ITDComment *r in c.replies) {
		[self.replyItems addObject:r];
		[self.repliesStack addArrangedSubview:[self replyViewFor:r index:self.replyItems.count - 1]];
	}
	self.repliesStack.hidden = (c.replies.count == 0);
}

- (UIButton *)actionButtonWithIcon:(NSString *)icon title:(NSString *)title {
	UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
	if (icon.length) {
		[b setImage:[[ITDTheme iconNamed:icon size:15] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]
		   forState:UIControlStateNormal];
		b.titleEdgeInsets = UIEdgeInsetsMake(0, 5, 0, -5);
		b.imageEdgeInsets = UIEdgeInsetsMake(0, -1, 0, 1);
	}
	[b setTitle:title forState:UIControlStateNormal];
	b.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
	b.tintColor = [ITDTheme secondaryText];
	b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
	return b;
}

- (void)updateLikeButton {
	BOOL liked = self.comment.isLiked;
	[self.likeButton setImage:[[ITDTheme iconNamed:(liked ? @"heartfill" : @"heart") size:15]
							   imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]
					 forState:UIControlStateNormal];
	self.likeButton.tintColor = liked ? [UIColor colorWithRed:0.95 green:0.23 blue:0.32 alpha:1.0]
									  : [ITDTheme secondaryText];
	[self.likeButton setTitle:[NSString stringWithFormat:@" %ld", (long)self.comment.likesCount]
					 forState:UIControlStateNormal];
}

- (void)likeTapped {
	if (self.onLike && self.comment) self.onLike(self.comment);
}

- (void)replyTapped {
	if (self.onReply && self.comment) self.onReply(self.comment);
}

- (void)repliesTapped {
	if (self.onToggleReplies && self.comment) self.onToggleReplies(self.comment);
}

- (UIView *)replyViewFor:(ITDComment *)r index:(NSInteger)index {
	ITDAvatarView *av = [[ITDAvatarView alloc] initWithFrame:CGRectMake(0, 0, 24, 24)];
	av.translatesAutoresizingMaskIntoConstraints = NO;
	[av setAvatar:r.author.avatar name:r.author.displayName];

	ITDGradientLabel *name = [[ITDGradientLabel alloc] init];
	name.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
	name.textColor = [ITDTheme primaryText];
	name.numberOfLines = 1;
	name.lineBreakMode = NSLineBreakByTruncatingTail;
	name.text = r.author.displayName.length ? r.author.displayName : (r.author.username ?: @"");
	name.nuksta = r.author.hasNuksta;

	UILabel *time = [[UILabel alloc] init];
	time.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
	time.textColor = [ITDTheme tertiaryText];
	time.text = ITDTimeAgo(r.createdAt);
	[time setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
	[time setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

	UIView *nameSpacer = [[UIView alloc] init];
	[nameSpacer setContentHuggingPriority:1 forAxis:UILayoutConstraintAxisHorizontal];

	UIStackView *nameRow = [[UIStackView alloc] initWithArrangedSubviews:@[name, nameSpacer, time]];
	nameRow.axis = UILayoutConstraintAxisHorizontal;
	nameRow.spacing = 5;
	nameRow.alignment = UIStackViewAlignmentFirstBaseline;

	UIButton *more = [UIButton buttonWithType:UIButtonTypeSystem];
	[more setImage:[[ITDTheme iconNamed:@"more" size:14] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]
		  forState:UIControlStateNormal];
	more.tintColor = [ITDTheme secondaryText];
	more.tag = index;
	[more addTarget:self action:@selector(replyMoreTapped:) forControlEvents:UIControlEventTouchUpInside];
	[nameRow addArrangedSubview:more];

	UILabel *text = [[UILabel alloc] init];
	text.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
	text.textColor = [ITDTheme primaryText];
	text.numberOfLines = 0;
	if (r.replyToUsername.length) {
		text.text = [NSString stringWithFormat:@"@%@, %@", r.replyToUsername, r.content ?: @""];
	} else {
		text.text = r.content ?: @"";
	}

	UIButton *like = [UIButton buttonWithType:UIButtonTypeSystem];
	[like setImage:[[ITDTheme iconNamed:(r.isLiked ? @"heartfill" : @"heart") size:12]
					 imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]
		   forState:UIControlStateNormal];
	like.tintColor = r.isLiked ? [UIColor colorWithRed:0.95 green:0.23 blue:0.32 alpha:1.0]
							   : [ITDTheme secondaryText];
	[like setTitle:[NSString stringWithFormat:@" %ld", (long)r.likesCount] forState:UIControlStateNormal];
	like.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
	like.tag = index;
	[like addTarget:self action:@selector(replyLikeTapped:) forControlEvents:UIControlEventTouchUpInside];

	UIButton *reply = [UIButton buttonWithType:UIButtonTypeSystem];
	[reply setTitle:@"Ответить" forState:UIControlStateNormal];
	reply.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
	reply.tintColor = [ITDTheme secondaryText];
	reply.tag = index;
	[reply addTarget:self action:@selector(replyReplyTapped:) forControlEvents:UIControlEventTouchUpInside];

	UIView *actionsSpacer = [[UIView alloc] init];
	[actionsSpacer setContentHuggingPriority:1 forAxis:UILayoutConstraintAxisHorizontal];
	UIStackView *actions = [[UIStackView alloc] initWithArrangedSubviews:@[reply, actionsSpacer, like]];
	actions.axis = UILayoutConstraintAxisHorizontal;
	actions.spacing = 14;
	actions.alignment = UIStackViewAlignmentCenter;

	UIStackView *media = [[UIStackView alloc] init];
	media.axis = UILayoutConstraintAxisVertical;
	media.spacing = 6;
	[self buildMediaForAttachments:r.attachments intoStack:media];

	UIStackView *col = [[UIStackView alloc] initWithArrangedSubviews:@[nameRow, text, media, actions]];
	col.axis = UILayoutConstraintAxisVertical;
	col.spacing = 2;

	UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[av, col]];
	row.axis = UILayoutConstraintAxisHorizontal;
	row.spacing = 8;
	row.alignment = UIStackViewAlignmentTop;

	[NSLayoutConstraint activateConstraints:@[
		[av.widthAnchor constraintEqualToConstant:24],
		[av.heightAnchor constraintEqualToConstant:24],
	]];
	return row;
}

- (void)replyLikeTapped:(UIButton *)sender {
	if (sender.tag >= 0 && sender.tag < (NSInteger)self.replyItems.count && self.onLikeReply) {
		self.onLikeReply(self.replyItems[sender.tag]);
	}
}

- (void)replyReplyTapped:(UIButton *)sender {
	if (sender.tag >= 0 && sender.tag < (NSInteger)self.replyItems.count && self.onReplyToReply) {
		self.onReplyToReply(self.replyItems[sender.tag], self.comment);
	}
}

- (void)prepareForReuse {
	[super prepareForReuse];
	self.onAuthor = nil;
	self.onImage = nil;
	self.onLike = nil;
	self.onReply = nil;
	self.onToggleReplies = nil;
	self.onLikeReply = nil;
	self.onReplyToReply = nil;
	self.onMore = nil;
	self.onMoreReply = nil;
	[self.replyItems removeAllObjects];
	[self clearMediaStack:self.mediaStack];
	for (UIView *v in [self.repliesStack.arrangedSubviews copy]) {
		[self.repliesStack removeArrangedSubview:v];
		[v removeFromSuperview];
	}
}

- (void)buildMediaForAttachments:(NSArray<ITDAttachment *> *)attachments intoStack:(UIStackView *)stack {
	for (ITDAttachment *a in attachments) {
		if (!a.url.length) continue;
		NSString *type = a.type.lowercaseString;
		NSString *mime = a.mimeType.lowercaseString;
		if ([type isEqualToString:@"image"] || [mime hasPrefix:@"image"] || (!type.length && !mime.length)) {
			[stack addArrangedSubview:[self imageViewForURL:a.url]];
		} else if ([type isEqualToString:@"audio"] || [mime hasPrefix:@"audio"]) {
			[stack addArrangedSubview:[self audioRowForAttachment:a]];
		} else if ([type isEqualToString:@"video"] || [mime hasPrefix:@"video"]) {
			[stack addArrangedSubview:[self videoRowForAttachment:a]];
		}
	}
	stack.hidden = (stack.arrangedSubviews.count == 0);
}

- (void)clearMediaStack:(UIStackView *)stack {
	for (UIView *v in [stack.arrangedSubviews copy]) {
		[stack removeArrangedSubview:v];
		[v removeFromSuperview];
	}
	[self.cellImageURLs removeAllObjects];
	[self.cellAudioURLs removeAllObjects];
	[self.cellVideoURLs removeAllObjects];
}

- (UIView *)imageViewForURL:(NSString *)url {
	UIImageView *iv = [[UIImageView alloc] init];
	iv.translatesAutoresizingMaskIntoConstraints = NO;
	iv.contentMode = UIViewContentModeScaleAspectFill;
	iv.clipsToBounds = YES;
	iv.layer.cornerRadius = 10.0;
	iv.backgroundColor = [ITDTheme fieldBackground];
	iv.userInteractionEnabled = YES;
	[iv.heightAnchor constraintEqualToConstant:150].active = YES;
	[ITDImageLoader loadURL:url into:iv];
	[self.cellImageURLs addObject:url];
	iv.tag = self.cellImageURLs.count - 1;
	[iv addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(mediaImageTapped:)]];
	return iv;
}

- (UIView *)mediaRowWithIcon:(NSString *)icon title:(NSString *)title tag:(NSInteger)tag action:(SEL)action {
	UIView *row = [[UIView alloc] init];
	row.translatesAutoresizingMaskIntoConstraints = NO;
	row.backgroundColor = [ITDTheme fieldBackground];
	row.layer.cornerRadius = 8.0;
	[row.heightAnchor constraintEqualToConstant:36].active = YES;

	UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
	btn.translatesAutoresizingMaskIntoConstraints = NO;
	[btn setImage:[[ITDTheme iconNamed:icon size:16] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]
		 forState:UIControlStateNormal];
	btn.tintColor = [ITDTheme tint];
	btn.tag = tag;
	[btn addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
	[row addSubview:btn];

	UILabel *label = [[UILabel alloc] init];
	label.translatesAutoresizingMaskIntoConstraints = NO;
	label.text = title;
	label.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
	label.textColor = [ITDTheme primaryText];
	label.lineBreakMode = NSLineBreakByTruncatingMiddle;
	[row addSubview:label];

	[NSLayoutConstraint activateConstraints:@[
		[btn.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:8],
		[btn.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
		[btn.widthAnchor constraintEqualToConstant:24],
		[btn.heightAnchor constraintEqualToConstant:24],
		[label.leadingAnchor constraintEqualToAnchor:btn.trailingAnchor constant:6],
		[label.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-10],
		[label.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
	]];
	btn.accessibilityIdentifier = title;
	return row;
}

- (UIView *)audioRowForAttachment:(ITDAttachment *)a {
	NSString *title = a.filename.length ? a.filename : @"Голосовое сообщение";
	UIView *row = [self mediaRowWithIcon:@"play" title:title tag:self.cellAudioURLs.count action:@selector(mediaAudioTapped:)];
	[self.cellAudioURLs addObject:a.url];
	return row;
}

- (UIView *)videoRowForAttachment:(ITDAttachment *)a {
	NSString *title = a.filename.length ? a.filename : @"Видео";
	UIView *row = [self mediaRowWithIcon:@"play" title:title tag:self.cellVideoURLs.count action:@selector(mediaVideoTapped:)];
	[self.cellVideoURLs addObject:a.url];
	return row;
}

- (void)mediaImageTapped:(UITapGestureRecognizer *)g {
	NSInteger idx = g.view.tag;
	if (idx >= 0 && idx < (NSInteger)self.cellImageURLs.count && self.onImage) {
		self.onImage(self.cellImageURLs[idx]);
	}
}

- (void)mediaAudioTapped:(UIButton *)sender {
	if (sender.tag >= 0 && sender.tag < (NSInteger)self.cellAudioURLs.count) {
		[ITDAudioPlayer toggleURL:self.cellAudioURLs[sender.tag] button:sender];
	}
}

- (void)mediaVideoTapped:(UIButton *)sender {
	if (sender.tag < 0 || sender.tag >= (NSInteger)self.cellVideoURLs.count) return;
	NSURL *url = [NSURL URLWithString:self.cellVideoURLs[sender.tag]];
	if (url) [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}

- (void)moreTapped {
	if (self.onMore && self.comment) self.onMore(self.comment);
}

- (void)replyMoreTapped:(UIButton *)sender {
	if (sender.tag >= 0 && sender.tag < (NSInteger)self.replyItems.count && self.onMoreReply) {
		self.onMoreReply(self.replyItems[sender.tag], self.comment);
	}
}

- (void)authorTapped {
	if (self.onAuthor && self.author) self.onAuthor(self.author);
}

- (void)imageTapped {
	if (self.onImage && self.currentImageURL.length) self.onImage(self.currentImageURL);
}

@end

#pragma mark - Экран поста

@interface PostDetailViewController () <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSMutableArray<ITDComment *> *comments;
@property (nonatomic, strong) UIView *inputBar;
@property (nonatomic, strong) UITextField *inputField;
@property (nonatomic, strong) NSLayoutConstraint *inputBottom;
@property (nonatomic, strong) ITDComment *replyTarget;
@property (nonatomic, strong) UIView *replyBanner;
@property (nonatomic, strong) UILabel *replyLabel;
@property (nonatomic, strong) NSLayoutConstraint *replyBannerHeight;
@property (nonatomic, copy) NSString *replyToUserId;
@property (nonatomic, assign) NSInteger commentSortIndex;
- (void)openUser:(ITDAuthor *)author;
- (void)openImage:(NSString *)url;
- (void)likeComment:(ITDComment *)comment;
- (void)replyToComment:(ITDComment *)comment;
- (void)toggleReplies:(ITDComment *)comment;
- (void)loadRepliesForComment:(ITDComment *)comment;
- (void)clearReplyTarget;
- (void)replyToReply:(ITDComment *)reply parent:(ITDComment *)parent;
- (void)likeReply:(ITDComment *)reply;
- (void)reloadReplyParent:(ITDComment *)reply;
- (void)showCommentMenu:(ITDComment *)comment parent:(nullable ITDComment *)parent;
- (void)showToast:(NSString *)text;
@end

@implementation PostDetailViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = @"Пост";
	self.view.backgroundColor = [ITDTheme background];
	self.comments = [NSMutableArray array];

	self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
	self.tableView.translatesAutoresizingMaskIntoConstraints = NO;
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.rowHeight = UITableViewAutomaticDimension;
	self.tableView.estimatedRowHeight = 90;
	self.tableView.separatorInset = UIEdgeInsetsMake(0, 16, 0, 16);
	[ITDTheme styleTableView:self.tableView];
	[self.tableView registerClass:[ITDPostCell class] forCellReuseIdentifier:@"post"];
	[self.tableView registerClass:[ITDCommentCell class] forCellReuseIdentifier:@"comment"];
	[self.tableView registerClass:[UITableViewCell class] forCellReuseIdentifier:@"placeholder"];
	[self.view addSubview:self.tableView];

	self.inputBar = [[UIView alloc] initWithFrame:CGRectZero];
	self.inputBar.translatesAutoresizingMaskIntoConstraints = NO;
	self.inputBar.backgroundColor = [ITDTheme inputBarBackground];
	self.inputBar.layer.borderColor = [ITDTheme separator].CGColor;
	self.inputBar.layer.borderWidth = 0.5;
	[self.view addSubview:self.inputBar];

	self.inputField = [[UITextField alloc] init];
	self.inputField.translatesAutoresizingMaskIntoConstraints = NO;
	self.inputField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"Комментарий…"
	attributes:@{ NSForegroundColorAttributeName: [ITDTheme secondaryText] }];
	self.inputField.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
	self.inputField.backgroundColor = [ITDTheme fieldBackground];
	self.inputField.layer.cornerRadius = 17.0;
	self.inputField.layer.borderWidth = 0.5;
	self.inputField.layer.borderColor = [ITDTheme separator].CGColor;
	self.inputField.returnKeyType = UIReturnKeySend;
	self.inputField.delegate = self;
	UIView *pad = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 34)];
	self.inputField.leftView = pad;
	self.inputField.leftViewMode = UITextFieldViewModeAlways;
	[self.inputBar addSubview:self.inputField];

	UIButton *send = [UIButton buttonWithType:UIButtonTypeSystem];
	send.translatesAutoresizingMaskIntoConstraints = NO;
	[send setImage:[[ITDTheme iconNamed:@"send" size:22] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
	send.tintColor = [ITDTheme tint];
	[send addTarget:self action:@selector(sendTapped) forControlEvents:UIControlEventTouchUpInside];
	[self.inputBar addSubview:send];

	self.replyBanner = [[UIView alloc] init];
	self.replyBanner.translatesAutoresizingMaskIntoConstraints = NO;
	self.replyBanner.backgroundColor = [ITDTheme inputBarBackground];
	self.replyBanner.clipsToBounds = YES;
	self.replyBanner.hidden = YES;
	[self.view addSubview:self.replyBanner];

	self.replyLabel = [[UILabel alloc] init];
	self.replyLabel.translatesAutoresizingMaskIntoConstraints = NO;
	self.replyLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
	self.replyLabel.textColor = [ITDTheme secondaryText];
	[self.replyBanner addSubview:self.replyLabel];

	UIButton *cancelReply = [UIButton buttonWithType:UIButtonTypeSystem];
	cancelReply.translatesAutoresizingMaskIntoConstraints = NO;
	[cancelReply setImage:[[ITDTheme iconNamed:@"close" size:16] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]
				 forState:UIControlStateNormal];
	cancelReply.tintColor = [ITDTheme secondaryText];
	[cancelReply addTarget:self action:@selector(clearReplyTarget) forControlEvents:UIControlEventTouchUpInside];
	[self.replyBanner addSubview:cancelReply];

	self.replyBannerHeight = [self.replyBanner.heightAnchor constraintEqualToConstant:0];

	self.inputBottom = [self.inputBar.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor];
	[NSLayoutConstraint activateConstraints:@[
		[self.tableView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
		[self.tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
		[self.tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
		[self.tableView.bottomAnchor constraintEqualToAnchor:self.replyBanner.topAnchor],
		[self.replyBanner.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
		[self.replyBanner.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
		[self.replyBanner.bottomAnchor constraintEqualToAnchor:self.inputBar.topAnchor],
		self.replyBannerHeight,
		[self.replyLabel.leadingAnchor constraintEqualToAnchor:self.replyBanner.leadingAnchor constant:16],
		[self.replyLabel.centerYAnchor constraintEqualToAnchor:self.replyBanner.centerYAnchor],
		[self.replyLabel.trailingAnchor constraintEqualToAnchor:cancelReply.leadingAnchor constant:-8],
		[cancelReply.trailingAnchor constraintEqualToAnchor:self.replyBanner.trailingAnchor constant:-14],
		[cancelReply.centerYAnchor constraintEqualToAnchor:self.replyBanner.centerYAnchor],
		[cancelReply.widthAnchor constraintEqualToConstant:28],
		[self.inputBar.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
		[self.inputBar.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
		self.inputBottom,
		[self.inputBar.heightAnchor constraintEqualToConstant:52],
		[self.inputField.leadingAnchor constraintEqualToAnchor:self.inputBar.leadingAnchor constant:12],
		[self.inputField.centerYAnchor constraintEqualToAnchor:self.inputBar.centerYAnchor],
		[self.inputField.heightAnchor constraintEqualToConstant:34],
		[self.inputField.trailingAnchor constraintEqualToAnchor:send.leadingAnchor constant:-8],
		[send.trailingAnchor constraintEqualToAnchor:self.inputBar.trailingAnchor constant:-14],
		[send.centerYAnchor constraintEqualToAnchor:self.inputBar.centerYAnchor],
		[send.widthAnchor constraintEqualToConstant:30],
	]];

	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
												 name:UIKeyboardWillChangeFrameNotification object:nil];

	[self loadComments];
	if (self.post.postId) [[ITDClient shared] viewPost:self.post.postId];
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (NSString *)currentCommentSort {
	NSArray *keys = @[@"popular", @"newest", @"oldest"];
	if (self.commentSortIndex < 0 || self.commentSortIndex >= (NSInteger)keys.count) return @"popular";
	return keys[self.commentSortIndex];
}

- (void)loadComments {
	[self.comments removeAllObjects];
	__weak typeof(self) weakSelf = self;
	[[ITDClient shared] loadCommentsForPost:self.post.postId sort:[self currentCommentSort] cursor:nil
								completion:^(NSArray<ITDComment *> *comments, NSString *nextCursor, NSError *error) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_) return;
		[self_.comments removeAllObjects];
		[self_.comments addObjectsFromArray:comments];
		[self_.tableView reloadData];
	}];
}

#pragma mark - Отправка

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
	[self sendTapped];
	return NO;
}

- (void)sendTapped {
	NSString *text = [self.inputField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!text.length) return;
	self.inputField.text = @"";
	self.inputField.enabled = NO;
	__weak typeof(self) weakSelf = self;
	ITDComment *target = self.replyTarget;
	if (target) {
		[[ITDClient shared] addReply:text toComment:target.cid replyToUserId:self.replyToUserId completion:^(BOOL ok) {
			__strong typeof(weakSelf) self_ = weakSelf;
			if (!self_) return;
			self_.inputField.enabled = YES;
			[self_.inputField becomeFirstResponder];
			if (ok) {
				[self_ clearReplyTarget];
				[self_ loadRepliesForComment:target];
			}
		}];
		return;
	}
	[[ITDClient shared] addComment:text toPost:self.post.postId completion:^(BOOL ok) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_) return;
		self_.inputField.enabled = YES;
		[self_.inputField becomeFirstResponder];
		if (ok) [self_ loadComments];
	}];
}

- (void)loadRepliesForComment:(ITDComment *)comment {
	__weak typeof(self) weakSelf = self;
	[[ITDClient shared] loadRepliesForComment:comment.cid completion:^(NSArray<ITDComment *> *replies, NSError *error) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_ || error) return;
		comment.replies = [replies mutableCopy];
		comment.repliesCount = MAX(comment.repliesCount, (NSInteger)replies.count);
		NSInteger idx = [self_.comments indexOfObject:comment];
		if (idx != NSNotFound) {
			[self_.tableView reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:idx inSection:1]]
								  withRowAnimation:UITableViewRowAnimationAutomatic];
		}
	}];
}

- (void)toggleReplies:(ITDComment *)comment {
	[self loadRepliesForComment:comment];
}

- (void)replyToComment:(ITDComment *)comment {
	self.replyTarget = comment;
	self.replyToUserId = comment.author.uid;
	NSString *who = comment.author.displayName.length ? comment.author.displayName : (comment.author.username ?: @"");
	self.replyLabel.text = [NSString stringWithFormat:@"Ответ %@", who];
	self.replyBanner.hidden = NO;
	self.replyBannerHeight.constant = 34;
	self.inputField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:[NSString stringWithFormat:@"Ответ %@…", who]
		attributes:@{ NSForegroundColorAttributeName: [ITDTheme secondaryText] }];
	[self.inputField becomeFirstResponder];
	[UIView animateWithDuration:0.2 animations:^{ [self.view layoutIfNeeded]; }];
}

- (void)replyToReply:(ITDComment *)reply parent:(ITDComment *)parent {
	self.replyTarget = parent;
	self.replyToUserId = reply.author.uid;
	NSString *who = reply.author.displayName.length ? reply.author.displayName : (reply.author.username ?: @"");
	self.replyLabel.text = [NSString stringWithFormat:@"Ответ %@", who];
	self.replyBanner.hidden = NO;
	self.replyBannerHeight.constant = 34;
	self.inputField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:[NSString stringWithFormat:@"Ответ %@…", who]
		attributes:@{ NSForegroundColorAttributeName: [ITDTheme secondaryText] }];
	[self.inputField becomeFirstResponder];
	[UIView animateWithDuration:0.2 animations:^{ [self.view layoutIfNeeded]; }];
}

- (void)clearReplyTarget {
	self.replyTarget = nil;
	self.replyToUserId = nil;
	self.replyBannerHeight.constant = 0;
	self.replyBanner.hidden = YES;
	self.inputField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"Комментарий…"
		attributes:@{ NSForegroundColorAttributeName: [ITDTheme secondaryText] }];
	[UIView animateWithDuration:0.2 animations:^{ [self.view layoutIfNeeded]; }];
}

- (void)likeComment:(ITDComment *)comment {
	BOOL oldLiked = comment.isLiked;
	NSInteger oldCount = comment.likesCount;
	comment.isLiked = !oldLiked;
	comment.likesCount = MAX(0, oldCount + (comment.isLiked ? 1 : -1));
	[self reloadComment:comment];
	[[ITDClient shared] likeComment:comment.cid liked:comment.isLiked completion:^(BOOL ok, BOOL liked, NSInteger count) {
		if (ok) { comment.isLiked = liked; comment.likesCount = count; }
		else { comment.isLiked = oldLiked; comment.likesCount = oldCount; }
		[self reloadComment:comment];
	}];
}

- (void)reloadComment:(ITDComment *)comment {
	NSInteger idx = [self.comments indexOfObject:comment];
	if (idx == NSNotFound) return;
	[self.tableView reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:idx inSection:1]]
						  withRowAnimation:UITableViewRowAnimationNone];
}

- (void)likeReply:(ITDComment *)reply {
	BOOL oldLiked = reply.isLiked;
	NSInteger oldCount = reply.likesCount;
	reply.isLiked = !oldLiked;
	reply.likesCount = MAX(0, oldCount + (reply.isLiked ? 1 : -1));
	[self reloadReplyParent:reply];
	__weak typeof(self) weakSelf = self;
	[[ITDClient shared] likeComment:reply.cid liked:reply.isLiked completion:^(BOOL ok, BOOL liked, NSInteger count) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_) return;
		if (ok) { reply.isLiked = liked; reply.likesCount = count; }
		else { reply.isLiked = oldLiked; reply.likesCount = oldCount; }
		[self_ reloadReplyParent:reply];
	}];
}

- (void)reloadReplyParent:(ITDComment *)reply {
	NSInteger idx = NSNotFound;
	for (NSUInteger i = 0; i < self.comments.count; i++) {
		if ([self.comments[i].replies containsObject:reply]) { idx = (NSInteger)i; break; }
	}
	if (idx == NSNotFound) return;
	[self.tableView reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:idx inSection:1]]
						  withRowAnimation:UITableViewRowAnimationNone];
}

- (void)showCommentMenu:(ITDComment *)comment parent:(ITDComment *)parent {
	NSString *me = [ITDClient shared].currentUser.username;
	BOOL isOwn = (me.length && comment.author.username.length && [comment.author.username isEqualToString:me]);
	BOOL canDelete = isOwn || (me.length && self.post.author.username.length && [self.post.author.username isEqualToString:me]);

	UIAlertController *sheet = [UIAlertController alertControllerWithTitle:nil message:nil preferredStyle:UIAlertControllerStyleActionSheet];
	if (comment.content.length) {
		[sheet addAction:[UIAlertAction actionWithTitle:@"Скопировать текст" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
			[UIPasteboard generalPasteboard].string = comment.content;
		}]];
	}
	if (!isOwn) {
		[sheet addAction:[UIAlertAction actionWithTitle:@"Пожаловаться" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
			[[ITDClient shared] reportComment:comment.cid completion:^(BOOL ok) {
				[self showToast:(ok ? @"Жалоба отправлена" : @"Не удалось отправить жалобу")];
			}];
		}]];
	}
	if (canDelete) {
		[sheet addAction:[UIAlertAction actionWithTitle:@"Удалить" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
			[[ITDClient shared] deleteComment:comment.cid completion:^(BOOL ok) {
				if (!ok) return;
				if (parent) [self loadRepliesForComment:parent];
				else [self loadComments];
			}];
		}]];
	}
	[sheet addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
	sheet.popoverPresentationController.sourceView = self.view;
	sheet.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 0, 0);
	[self presentViewController:sheet animated:YES completion:nil];
}

- (void)showToast:(NSString *)text {
	UIAlertController *a = [UIAlertController alertControllerWithTitle:nil message:text preferredStyle:UIAlertControllerStyleAlert];
	[a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
	[self presentViewController:a animated:YES completion:nil];
}

#pragma mark - Клавиатура

- (void)keyboardWillChange:(NSNotification *)note {
	CGRect end = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
	CGRect kb = [self.view convertRect:end fromView:nil];
	CGFloat overlap = MAX(0.0, CGRectGetMaxY(self.view.bounds) - CGRectGetMinY(kb));
	self.inputBottom.constant = -overlap;
	UIEdgeInsets inset = UIEdgeInsetsMake(0, 0, 0, 0);
	self.tableView.contentInset = inset;
	[UIView animateWithDuration:0.25 animations:^{ [self.view layoutIfNeeded]; }];
}

#pragma mark - UITableView

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 2; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if (section == 0) return 1;
	return self.comments.count ? self.comments.count : 1;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	return section == 1 ? 66.0 : 0.001;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	if (section != 1) return nil;
	UIView *v = [[UIView alloc] initWithFrame:CGRectZero];
	v.backgroundColor = [ITDTheme background];
	UILabel *l = [[UILabel alloc] init];
	l.translatesAutoresizingMaskIntoConstraints = NO;
	l.text = @"Комментарии";
	l.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
	l.textColor = [ITDTheme secondaryText];

	UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:@[@"Известные", @"Новые", @"Старые"]];
	seg.translatesAutoresizingMaskIntoConstraints = NO;
	seg.selectedSegmentIndex = self.commentSortIndex;
	seg.tintColor = [ITDTheme tint];
	[seg setTitleTextAttributes:@{ NSFontAttributeName: [UIFont systemFontOfSize:12 weight:UIFontWeightMedium] }
					   forState:UIControlStateNormal];
	[seg addTarget:self action:@selector(commentSortChanged:) forControlEvents:UIControlEventValueChanged];

	[v addSubview:l];
	[v addSubview:seg];
	[NSLayoutConstraint activateConstraints:@[
		[l.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:16],
		[l.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-16],
		[l.topAnchor constraintEqualToAnchor:v.topAnchor constant:6],
		[seg.leadingAnchor constraintEqualToAnchor:v.leadingAnchor constant:16],
		[seg.trailingAnchor constraintEqualToAnchor:v.trailingAnchor constant:-16],
		[seg.topAnchor constraintEqualToAnchor:l.bottomAnchor constant:6],
		[seg.heightAnchor constraintEqualToConstant:28],
	]];
	return v;
}

- (void)commentSortChanged:(UISegmentedControl *)seg {
	self.commentSortIndex = seg.selectedSegmentIndex;
	[self.tableView reloadData];
	[self loadComments];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section == 0) {
		ITDPostCell *cell = [tableView dequeueReusableCellWithIdentifier:@"post" forIndexPath:indexPath];
		[cell configureWithPost:self.post];
		__weak typeof(self) weakSelf = self;
		cell.onLike = ^(ITDPost *p) { [weakSelf handleLike:p]; };
		cell.onComment = nil;
		cell.onAuthor = ^(ITDAuthor *a) { [weakSelf openUser:a]; };
		cell.onImage = ^(NSString *u) { [weakSelf openImage:u]; };
		return cell;
	}
	if (self.comments.count == 0) {
		UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"placeholder" forIndexPath:indexPath];
		cell.backgroundColor = [ITDTheme background];
		cell.textLabel.text = @"Комментариев пока нет";
		cell.textLabel.textColor = [ITDTheme secondaryText];
		cell.textLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
		cell.selectionStyle = UITableViewCellSelectionStyleNone;
		return cell;
	}
	ITDCommentCell *cell = [tableView dequeueReusableCellWithIdentifier:@"comment" forIndexPath:indexPath];
	[cell configureWithComment:self.comments[indexPath.row]];
	__weak typeof(self) weakSelf = self;
	cell.onAuthor = ^(ITDAuthor *a) { [weakSelf openUser:a]; };
	cell.onImage = ^(NSString *u) { [weakSelf openImage:u]; };
	cell.onLike = ^(ITDComment *c) { [weakSelf likeComment:c]; };
	cell.onReply = ^(ITDComment *c) { [weakSelf replyToComment:c]; };
	cell.onToggleReplies = ^(ITDComment *c) { [weakSelf toggleReplies:c]; };
	cell.onLikeReply = ^(ITDComment *r) { [weakSelf likeReply:r]; };
	cell.onReplyToReply = ^(ITDComment *r, ITDComment *p) { [weakSelf replyToReply:r parent:p]; };
	cell.onMore = ^(ITDComment *c) { [weakSelf showCommentMenu:c parent:nil]; };
	cell.onMoreReply = ^(ITDComment *r, ITDComment *p) { [weakSelf showCommentMenu:r parent:p]; };
	return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
}

- (void)openImage:(NSString *)url {
	if (!url.length) return;
	ITDImageViewController *vc = [[ITDImageViewController alloc] initWithURL:url];
	[self presentViewController:vc animated:YES completion:nil];
}

- (void)openUser:(ITDAuthor *)author {
	if (!author.username.length) return;
	ProfileViewController *vc = [[ProfileViewController alloc] init];
	vc.username = author.username;
	[self.navigationController pushViewController:vc animated:YES];
}

- (void)handleLike:(ITDPost *)post {
	BOOL oldLiked = post.isLiked;
	NSInteger oldCount = post.likesCount;
	post.isLiked = !oldLiked;
	post.likesCount = MAX(0, oldCount + (post.isLiked ? 1 : -1));
	[self.tableView reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:0 inSection:0]]
						  withRowAnimation:UITableViewRowAnimationNone];
	[[ITDClient shared] toggleLikePost:post.postId liked:post.isLiked completion:^(BOOL ok, BOOL liked, NSInteger count) {
		if (ok) { post.isLiked = liked; post.likesCount = count; }
		else { post.isLiked = oldLiked; post.likesCount = oldCount; }
		[self.tableView reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:0 inSection:0]]
							  withRowAnimation:UITableViewRowAnimationNone];
	}];
}

@end