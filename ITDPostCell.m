#import "ITD.h"

@interface ITDPostCell ()
@property (nonatomic, strong) ITDAvatarView *avatar;
@property (nonatomic, strong) ITDGradientLabel *nameLabel;
@property (nonatomic, strong) UILabel *handleLabel;
@property (nonatomic, strong) UILabel *timeLabel;
@property (nonatomic, strong) UIImageView *verifiedIcon;
@property (nonatomic, strong) UIImageView *pinIcon;
@property (nonatomic, strong) UILabel *repostLabel;
@property (nonatomic, strong) UILabel *contentLabel;
@property (nonatomic, strong) UIImageView *attachmentView;
@property (nonatomic, strong) UIImageView *attachmentView2;
@property (nonatomic, strong) UIStackView *attachmentsRow;
@property (nonatomic, copy) NSString *currentImageURL;
@property (nonatomic, copy) NSString *currentImageURL2;
@property (nonatomic, strong) UIButton *likeButton;
@property (nonatomic, strong) UIButton *commentButton;
@property (nonatomic, strong) UIButton *viewsButton;
@property (nonatomic, strong) UIView *emojiBadge;
@property (nonatomic, strong) UILabel *emojiLabel;
@property (nonatomic, strong) ITDPost *post;
@end

@implementation ITDPostCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (!self) return nil;

	self.selectionStyle = UITableViewCellSelectionStyleNone;

	self.backgroundColor = [ITDTheme background];

	self.avatar = [[ITDAvatarView alloc] initWithFrame:CGRectMake(0, 0, 42, 42)];
	self.avatar.translatesAutoresizingMaskIntoConstraints = NO;

	self.nameLabel = [[ITDGradientLabel alloc] init];
	self.nameLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
	self.nameLabel.textColor = [ITDTheme primaryText];
	self.nameLabel.numberOfLines = 1;
	self.nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;

	self.avatar.userInteractionEnabled = YES;
	[self.avatar addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(authorTapped)]];
	self.nameLabel.userInteractionEnabled = YES;
	[self.nameLabel addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(authorTapped)]];
	self.handleLabel = [self labelWithFont:[ITDTheme captionFont] color:[ITDTheme secondaryText]];
	self.timeLabel = [self labelWithFont:[UIFont systemFontOfSize:12 weight:UIFontWeightRegular] color:[ITDTheme tertiaryText]];
	self.timeLabel.textAlignment = NSTextAlignmentRight;
	[self.timeLabel setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
	[self.timeLabel setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

	self.verifiedIcon = [[UIImageView alloc] initWithImage:[ITDTheme verifiedBadge]];
	self.verifiedIcon.translatesAutoresizingMaskIntoConstraints = NO;
	[self.verifiedIcon setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
	{
		NSLayoutConstraint *w = [self.verifiedIcon.widthAnchor constraintEqualToConstant:16];
		NSLayoutConstraint *h = [self.verifiedIcon.heightAnchor constraintEqualToConstant:16];
		w.priority = 998; h.priority = 998;
		[w setActive:YES]; [h setActive:YES];
	}

	self.pinIcon = [[UIImageView alloc] init];
	self.pinIcon.contentMode = UIViewContentModeScaleAspectFit;
	self.pinIcon.translatesAutoresizingMaskIntoConstraints = NO;
	self.pinIcon.hidden = YES;
	[self.pinIcon setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
	{
		NSLayoutConstraint *w = [self.pinIcon.widthAnchor constraintEqualToConstant:16];
		NSLayoutConstraint *h = [self.pinIcon.heightAnchor constraintEqualToConstant:16];
		w.priority = 998; h.priority = 998;
		[w setActive:YES]; [h setActive:YES];
	}

	UIStackView *nameRow = [[UIStackView alloc] initWithArrangedSubviews:@[self.nameLabel, self.verifiedIcon, self.pinIcon]];
	nameRow.axis = UILayoutConstraintAxisHorizontal;
	nameRow.spacing = 4;
	nameRow.alignment = UIStackViewAlignmentCenter;

	UIStackView *nameColumn = [[UIStackView alloc] initWithArrangedSubviews:@[nameRow, self.handleLabel]];
	nameColumn.axis = UILayoutConstraintAxisVertical;
	nameColumn.spacing = 2;
	nameColumn.alignment = UIStackViewAlignmentLeading;

	UIView *spacer = [[UIView alloc] init];
	[spacer setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];

	UIStackView *header = [[UIStackView alloc] initWithArrangedSubviews:@[self.avatar, nameColumn, spacer, self.timeLabel]];
	header.axis = UILayoutConstraintAxisHorizontal;
	header.spacing = 10;
	header.alignment = UIStackViewAlignmentCenter;

	self.repostLabel = [self labelWithFont:[UIFont systemFontOfSize:13 weight:UIFontWeightMedium] color:[ITDTheme secondaryText]];
	self.repostLabel.hidden = YES;

	self.contentLabel = [self labelWithFont:[UIFont systemFontOfSize:15 weight:UIFontWeightRegular] color:[ITDTheme primaryText]];
	self.contentLabel.numberOfLines = 0;

	self.attachmentView = [[UIImageView alloc] init];
	self.attachmentView.contentMode = UIViewContentModeScaleAspectFill;
	self.attachmentView.clipsToBounds = YES;
	self.attachmentView.layer.cornerRadius = 12.0;
	self.attachmentView.backgroundColor = [ITDTheme fieldBackground];
	self.attachmentView.hidden = YES;
	self.attachmentView.translatesAutoresizingMaskIntoConstraints = NO;
	self.attachmentView.userInteractionEnabled = YES;
	[self.attachmentView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(imageTapped)]];

	self.attachmentView2 = [[UIImageView alloc] init];
	self.attachmentView2.contentMode = UIViewContentModeScaleAspectFill;
	self.attachmentView2.clipsToBounds = YES;
	self.attachmentView2.layer.cornerRadius = 12.0;
	self.attachmentView2.backgroundColor = [ITDTheme fieldBackground];
	self.attachmentView2.hidden = YES;
	self.attachmentView2.translatesAutoresizingMaskIntoConstraints = NO;
	self.attachmentView2.userInteractionEnabled = YES;
	[self.attachmentView2 addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(image2Tapped)]];

	self.attachmentsRow = [[UIStackView alloc] initWithArrangedSubviews:@[self.attachmentView, self.attachmentView2]];
	self.attachmentsRow.axis = UILayoutConstraintAxisHorizontal;
	self.attachmentsRow.spacing = 4;
	self.attachmentsRow.distribution = UIStackViewDistributionFillEqually;
	self.attachmentsRow.translatesAutoresizingMaskIntoConstraints = NO;
	self.attachmentsRow.hidden = YES;

	{
		NSLayoutConstraint *h1 = [self.attachmentView.heightAnchor constraintEqualToConstant:190];
		h1.priority = 998; h1.active = YES;
		NSLayoutConstraint *h2 = [self.attachmentView2.heightAnchor constraintEqualToConstant:190];
		h2.priority = 998; h2.active = YES;
	}

	self.likeButton = [self actionButtonWithIcon:@"heart"];
	self.commentButton = [self actionButtonWithIcon:@"comment"];
	self.viewsButton = [self actionButtonWithIcon:@"eye"];
	[self.likeButton addTarget:self action:@selector(likeTapped) forControlEvents:UIControlEventTouchUpInside];
	[self.commentButton addTarget:self action:@selector(commentTapped) forControlEvents:UIControlEventTouchUpInside];

	self.emojiBadge = [[UIView alloc] init];
	self.emojiBadge.translatesAutoresizingMaskIntoConstraints = NO;
	self.emojiBadge.backgroundColor = [ITDTheme fieldBackground];
	self.emojiBadge.layer.cornerRadius = 12.0;
	self.emojiBadge.clipsToBounds = YES;
	self.emojiBadge.hidden = YES;
	UITapGestureRecognizer *emojiTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(emojiTapped)];
	[self.emojiBadge addGestureRecognizer:emojiTap];

	self.emojiLabel = [[UILabel alloc] init];
	self.emojiLabel.translatesAutoresizingMaskIntoConstraints = NO;
	self.emojiLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
	self.emojiLabel.textAlignment = NSTextAlignmentCenter;
	[self.emojiBadge addSubview:self.emojiLabel];
	[NSLayoutConstraint activateConstraints:@[
		[self.emojiBadge.widthAnchor constraintEqualToConstant:24],
		[self.emojiBadge.heightAnchor constraintEqualToConstant:24],
		[self.emojiLabel.centerXAnchor constraintEqualToAnchor:self.emojiBadge.centerXAnchor],
		[self.emojiLabel.centerYAnchor constraintEqualToAnchor:self.emojiBadge.centerYAnchor],
	]];

	UIView *actionsSpacer = [[UIView alloc] init];
	[actionsSpacer setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
	UIStackView *actions = [[UIStackView alloc] initWithArrangedSubviews:@[self.likeButton, self.commentButton, actionsSpacer, self.emojiBadge, self.viewsButton]];
	actions.axis = UILayoutConstraintAxisHorizontal;
	actions.spacing = 20;
	actions.alignment = UIStackViewAlignmentCenter;

	UIStackView *root = [[UIStackView alloc] initWithArrangedSubviews:@[header, self.repostLabel, self.contentLabel, self.attachmentsRow, actions]];
	root.axis = UILayoutConstraintAxisVertical;
	root.spacing = 10;
	root.translatesAutoresizingMaskIntoConstraints = NO;
	[root setCustomSpacing:6 afterView:header];
	[self.contentView addSubview:root];

	[NSLayoutConstraint activateConstraints:@[
		[self.avatar.widthAnchor constraintEqualToConstant:42],
		[self.avatar.heightAnchor constraintEqualToConstant:42],
		[root.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:12],
		[root.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
		[root.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
		[root.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-12],
	]];
	return self;
}

- (UILabel *)labelWithFont:(UIFont *)font color:(UIColor *)color {
	UILabel *l = [[UILabel alloc] init];
	l.font = font;
	l.textColor = color;
	l.numberOfLines = 1;
	return l;
}

- (UIButton *)actionButtonWithIcon:(NSString *)icon {
	UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
	[b setImage:[[ITDTheme iconNamed:icon size:18] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
	b.tintColor = [ITDTheme secondaryText];
	b.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
	b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
	b.titleEdgeInsets = UIEdgeInsetsMake(0, 6, 0, -6);
	b.imageEdgeInsets = UIEdgeInsetsMake(0, -2, 0, 2);
	return b;
}

- (void)configureWithPost:(ITDPost *)post {
	self.post = post;
	ITDAuthor *a = post.author;
	[self.avatar setAvatar:a.avatar name:a.displayName];
	self.nameLabel.text = a.displayName.length ? a.displayName : (a.username ?: @"");
	self.nameLabel.nuksta = a.hasNuksta;
	self.handleLabel.text = a.username.length ? [@"@" stringByAppendingString:a.username] : @"";
	self.verifiedIcon.hidden = !a.verified;
	self.pinIcon.image = a.pin ? [ITDTheme pinImageForPin:a.pin] : nil;
	self.pinIcon.hidden = (a.pin == nil);
	if (a.pin) {
		NSString *pinURL = ITDPinURL(a.pin);
		if (pinURL.length) [ITDImageLoader loadURL:pinURL into:self.pinIcon];
	}
	self.timeLabel.text = ITDTimeAgo(post.createdAt);

	self.repostLabel.hidden = (post.originalPost == nil);
	if (post.originalPost) {
		NSString *who = post.originalPost.author.username ?: post.originalPost.author.displayName ?: @"";
		self.repostLabel.text = [NSString stringWithFormat:@"↻ Репост · @%@", who];
	}

	NSString *text = post.content;
	if (text.length == 0 && post.originalPost) text = post.originalPost.content;
	self.contentLabel.text = text ?: @"";
	self.contentLabel.hidden = (self.contentLabel.text.length == 0);

	NSMutableArray<NSString *> *imageURLs = [NSMutableArray array];
	for (ITDAttachment *att in post.attachments) {
		if (att.url.length) [imageURLs addObject:att.url];
		if (imageURLs.count >= 2) break;
	}
	if (!imageURLs.count && post.originalPost) {
		for (ITDAttachment *att in post.originalPost.attachments) {
			if (att.url.length) [imageURLs addObject:att.url];
			if (imageURLs.count >= 2) break;
		}
	}
	self.attachmentView.image = nil;
	self.attachmentView2.image = nil;
	self.attachmentView.hidden = (imageURLs.count == 0);
	self.attachmentView2.hidden = (imageURLs.count < 2);
	self.attachmentsRow.hidden = (imageURLs.count == 0);
	self.currentImageURL = imageURLs.count > 0 ? imageURLs[0] : nil;
	self.currentImageURL2 = imageURLs.count > 1 ? imageURLs[1] : nil;
	if (imageURLs.count >= 1) [ITDImageLoader loadURL:imageURLs[0] into:self.attachmentView];
	if (imageURLs.count >= 2) [ITDImageLoader loadURL:imageURLs[1] into:self.attachmentView2];

	[self updateLikeButton];
	self.commentButton.tintColor = [ITDTheme secondaryText];
	[self.commentButton setTitle:[NSString stringWithFormat:@" %ld", (long)post.commentsCount] forState:UIControlStateNormal];
	self.viewsButton.tintColor = [ITDTheme tertiaryText];
	[self.viewsButton setTitle:[NSString stringWithFormat:@" %ld", (long)post.viewsCount] forState:UIControlStateNormal];

	self.emojiBadge.hidden = (post.dominantEmoji.length == 0);
	self.emojiLabel.text = post.dominantEmoji.length ? post.dominantEmoji : @"";
}

- (void)emojiTapped {
	UIAlertController *a = [UIAlertController alertControllerWithTitle:nil
															  message:@"Эмодзи, которое чаще всего ставят под этим постом"
													   preferredStyle:UIAlertControllerStyleAlert];
	[a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
	UIResponder *r = self.nextResponder;
	while (r && ![r isKindOfClass:[UIViewController class]]) r = r.nextResponder;
	[(UIViewController *)r presentViewController:a animated:YES completion:nil];
}

- (void)updateLikeButton {
	NSString *icon = self.post.isLiked ? @"heartfill" : @"heart";
	[self.likeButton setImage:[[ITDTheme iconNamed:icon size:18] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
	self.likeButton.tintColor = self.post.isLiked ? [UIColor colorWithRed:0.95 green:0.23 blue:0.32 alpha:1.0] : [ITDTheme secondaryText];
	[self.likeButton setTitle:[NSString stringWithFormat:@" %ld", (long)self.post.likesCount] forState:UIControlStateNormal];
}

- (void)likeTapped {
	if (self.onLike && self.post) self.onLike(self.post);
}

- (void)commentTapped {
	if (self.onComment && self.post) self.onComment(self.post);
}

- (void)authorTapped {
	if (self.onAuthor && self.post.author) self.onAuthor(self.post.author);
}

- (void)imageTapped {
	if (self.onImage && self.currentImageURL.length) self.onImage(self.currentImageURL);
}

- (void)image2Tapped {
	if (self.onImage && self.currentImageURL2.length) self.onImage(self.currentImageURL2);
}

- (void)prepareForReuse {
	[super prepareForReuse];
	self.attachmentView.image = nil;
	self.attachmentView2.image = nil;
	self.onLike = nil;
	self.onComment = nil;
	self.onAuthor = nil;
	self.onImage = nil;
}

@end