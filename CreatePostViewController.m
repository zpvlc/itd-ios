#import "ITD.h"

@interface CreatePostViewController () <UITextViewDelegate>
@property (nonatomic, strong) UITextView *textView;
@property (nonatomic, strong) UILabel *placeholder;
@property (nonatomic, strong) UIBarButtonItem *publishItem;
@property (nonatomic, strong) UIBarButtonItem *spinnerItem;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@end

@implementation CreatePostViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = @"Новая запись";
	self.view.backgroundColor = [ITDTheme background];

	self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
																						  target:self
																						  action:@selector(cancelTapped)];
	self.publishItem = [[UIBarButtonItem alloc] initWithTitle:@"Опубликовать"
														style:UIBarButtonItemStyleDone
													   target:self
													   action:@selector(publishTapped)];
	self.navigationItem.rightBarButtonItem = self.publishItem;

	self.textView = [[UITextView alloc] initWithFrame:self.view.bounds];
	self.textView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.textView.font = [UIFont systemFontOfSize:16 weight:UIFontWeightRegular];
	self.textView.textColor = [ITDTheme primaryText];
	self.textView.backgroundColor = [ITDTheme background];
	self.textView.delegate = self;
	self.textView.contentInset = UIEdgeInsetsMake(12, 12, 12, 12);
	[self.view addSubview:self.textView];

	self.placeholder = [[UILabel alloc] initWithFrame:CGRectMake(17, 12, self.view.bounds.size.width - 34, 24)];
	self.placeholder.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	self.placeholder.text = @"Что нового?";
	self.placeholder.font = [UIFont systemFontOfSize:16 weight:UIFontWeightRegular];
	self.placeholder.textColor = [ITDTheme tertiaryText];
	[self.view addSubview:self.placeholder];

	self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:([ITDTheme isDark] ? UIActivityIndicatorViewStyleWhite : UIActivityIndicatorViewStyleGray)];
	self.spinnerItem = [[UIBarButtonItem alloc] initWithCustomView:self.spinner];

	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardChanged:) name:UIKeyboardWillChangeFrameNotification object:nil];
	[self.textView becomeFirstResponder];
}

- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }

- (void)keyboardChanged:(NSNotification *)note {
	CGRect end = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
	CGRect kb = [self.view convertRect:end fromView:nil];
	CGFloat overlap = MAX(0.0, CGRectGetMaxY(self.view.bounds) - CGRectGetMinY(kb));
	self.textView.contentInset = UIEdgeInsetsMake(12, 12, overlap + 12, 12);
	self.textView.scrollIndicatorInsets = self.textView.contentInset;
}

- (void)textViewDidChange:(UITextView *)textView {
	self.placeholder.hidden = (textView.text.length > 0);
}

- (void)cancelTapped {
	[self dismissViewControllerAnimated:YES completion:nil];
}

- (void)publishTapped {
	NSString *text = [self.textView.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!text.length) return;
	[self.publishItem setEnabled:NO];
	self.navigationItem.rightBarButtonItem = self.spinnerItem;
	[self.spinner startAnimating];

	__weak typeof(self) weakSelf = self;
	[[ITDClient shared] createPostWithContent:text wallRecipientId:self.wallRecipientId completion:^(BOOL ok) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_) return;
		[self_.spinner stopAnimating];
		self_.navigationItem.rightBarButtonItem = self_.publishItem;
		[self_.publishItem setEnabled:YES];
		if (ok) {
			if (self_.onPosted) self_.onPosted();
			[self_ dismissViewControllerAnimated:YES completion:nil];
		} else {
			UIAlertController *a = [UIAlertController alertControllerWithTitle:nil message:@"Не удалось опубликовать" preferredStyle:UIAlertControllerStyleAlert];
			[a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
			[self_ presentViewController:a animated:YES completion:nil];
		}
	}];
}

@end