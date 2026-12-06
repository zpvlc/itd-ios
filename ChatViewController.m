#import "ITD.h"

#pragma mark - Ячейка сообщения

@interface ITDMessageCell : UITableViewCell
@property (nonatomic, strong) UIView *bubble;
@property (nonatomic, strong) UILabel *bubbleLabel;
@property (nonatomic, strong) NSLayoutConstraint *leadC;
@property (nonatomic, strong) NSLayoutConstraint *trailC;
- (void)configureWithMessage:(ITDMessage *)m outgoing:(BOOL)outgoing;
@end

@implementation ITDMessageCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (!self) return nil;
	self.selectionStyle = UITableViewCellSelectionStyleNone;
	self.backgroundColor = [ITDTheme background];

	self.bubble = [[UIView alloc] init];
	self.bubble.translatesAutoresizingMaskIntoConstraints = NO;
	self.bubble.layer.cornerRadius = 17.0;
	[self.contentView addSubview:self.bubble];

	self.bubbleLabel = [[UILabel alloc] init];
	self.bubbleLabel.translatesAutoresizingMaskIntoConstraints = NO;
	self.bubbleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightRegular];
	self.bubbleLabel.numberOfLines = 0;
	[self.bubble addSubview:self.bubbleLabel];

	self.leadC = [self.bubble.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16];
	self.trailC = [self.bubble.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16];

	[NSLayoutConstraint activateConstraints:@[
		[self.bubble.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:3],
		[self.bubble.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-3],
		[self.bubble.widthAnchor constraintLessThanOrEqualToAnchor:self.contentView.widthAnchor multiplier:0.76],
		[self.bubbleLabel.topAnchor constraintEqualToAnchor:self.bubble.topAnchor constant:9],
		[self.bubbleLabel.bottomAnchor constraintEqualToAnchor:self.bubble.bottomAnchor constant:-9],
		[self.bubbleLabel.leadingAnchor constraintEqualToAnchor:self.bubble.leadingAnchor constant:13],
		[self.bubbleLabel.trailingAnchor constraintEqualToAnchor:self.bubble.trailingAnchor constant:-13],
	]];
	return self;
}

- (void)configureWithMessage:(ITDMessage *)m outgoing:(BOOL)outgoing {
	self.bubbleLabel.text = m.text ?: @"";
	if (outgoing) {
		self.leadC.active = NO;
		self.trailC.active = YES;
		self.bubble.backgroundColor = [ITDTheme tint];
		self.bubbleLabel.textColor = [UIColor whiteColor];
	} else {
		self.trailC.active = NO;
		self.leadC.active = YES;
		self.bubble.backgroundColor = [ITDTheme bubbleIncoming];
		self.bubbleLabel.textColor = [ITDTheme primaryText];
	}
	self.bubble.alpha = [m.localState isEqualToString:@"sending"] ? 0.6 : 1.0;
}

@end

#pragma mark - Экран чата

@interface ChatViewController () <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSMutableArray<ITDMessage *> *messages;
@property (nonatomic, strong) UIView *inputBar;
@property (nonatomic, strong) UITextField *inputField;
@property (nonatomic, strong) NSLayoutConstraint *inputBottom;
@end

@implementation ChatViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = self.chat.title.length ? self.chat.title : @"Чат";
	self.view.backgroundColor = [ITDTheme background];
	self.messages = [NSMutableArray array];

	self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
	self.tableView.translatesAutoresizingMaskIntoConstraints = NO;
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.rowHeight = UITableViewAutomaticDimension;
	self.tableView.estimatedRowHeight = 50;
	self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
	self.tableView.backgroundColor = [ITDTheme background];
	self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
	[self.tableView registerClass:[ITDMessageCell class] forCellReuseIdentifier:@"msg"];
	[self.view addSubview:self.tableView];

	self.inputBar = [[UIView alloc] initWithFrame:CGRectZero];
	self.inputBar.translatesAutoresizingMaskIntoConstraints = NO;
	self.inputBar.backgroundColor = [ITDTheme inputBarBackground];
	self.inputBar.layer.borderColor = [ITDTheme separator].CGColor;
	self.inputBar.layer.borderWidth = 0.5;
	[self.view addSubview:self.inputBar];

	self.inputField = [[UITextField alloc] init];
	self.inputField.translatesAutoresizingMaskIntoConstraints = NO;
	self.inputField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"Сообщение"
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

	self.inputBottom = [self.inputBar.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor];
	[NSLayoutConstraint activateConstraints:@[
		[self.tableView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
		[self.tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
		[self.tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
		[self.tableView.bottomAnchor constraintEqualToAnchor:self.inputBar.topAnchor],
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

	[self loadMessages];
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)loadMessages {
	__weak typeof(self) weakSelf = self;
	[[ITDClient shared] loadMessagesForChat:self.chat.chatId before:nil
		completion:^(NSArray<ITDMessage *> *messages, NSString *nextBefore, NSError *error) {
			__strong typeof(weakSelf) self_ = weakSelf;
			if (!self_ || error) return;
			[self_.messages removeAllObjects];
			[self_.messages addObjectsFromArray:messages];
			[self_ sortMessages];
			[self_.tableView reloadData];
			[self_ scrollToBottom];
			ITDMessage *last = self_.messages.lastObject;
			if (last.messageId.length) [[ITDClient shared] markChatRead:self_.chat.chatId messageId:last.messageId];
		}];
}

- (void)sortMessages {
	[self.messages sortUsingComparator:^NSComparisonResult(ITDMessage *a, ITDMessage *b) {
		NSString *x = a.createdAt ?: @"";
		NSString *y = b.createdAt ?: @"";
		return [x compare:y];
	}];
}

- (void)scrollToBottom {
	if (self.messages.count == 0) return;
	NSIndexPath *last = [NSIndexPath indexPathForRow:self.messages.count - 1 inSection:0];
	[self.tableView scrollToRowAtIndexPath:last atScrollPosition:UITableViewScrollPositionBottom animated:NO];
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

	ITDMessage *local = [ITDMessage new];
	local.senderId = [ITDClient shared].currentUser.uid;
	local.text = text;
	NSISO8601DateFormatter *f = [[NSISO8601DateFormatter alloc] init];
	local.createdAt = [f stringFromDate:[NSDate date]];
	local.localState = @"sending";
	[self.messages addObject:local];
	[self sortMessages];
	[self.tableView reloadData];
	[self scrollToBottom];

	__weak typeof(self) weakSelf = self;
	[[ITDClient shared] sendMessage:text toChat:self.chat.chatId completion:^(BOOL ok, ITDMessage *saved) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_) return;
		if (ok) {
			local.localState = nil;
			local.messageId = saved.messageId;
		} else {
			local.localState = @"failed";
		}
		[self_.tableView reloadData];
	}];
}

- (void)keyboardWillChange:(NSNotification *)note {
	CGRect end = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
	CGRect kb = [self.view convertRect:end fromView:nil];
	CGFloat overlap = MAX(0.0, CGRectGetMaxY(self.view.bounds) - CGRectGetMinY(kb));
	self.inputBottom.constant = -overlap;
	[UIView animateWithDuration:0.25 animations:^{ [self.view layoutIfNeeded]; }];
	if (overlap > 0) [self scrollToBottom];
}

#pragma mark - UITableView

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return self.messages.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	ITDMessageCell *cell = [tableView dequeueReusableCellWithIdentifier:@"msg" forIndexPath:indexPath];
	ITDMessage *m = self.messages[indexPath.row];
	NSString *myId = [ITDClient shared].currentUser.uid;
	BOOL outgoing = (m.senderId.length && myId.length && [m.senderId isEqualToString:myId]);
	[cell configureWithMessage:m outgoing:outgoing];
	return cell;
}

@end