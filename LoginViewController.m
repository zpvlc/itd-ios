#import "ITD.h"
#import "AppDelegate.h"
#import <WebKit/WebKit.h>

static NSString * const kTurnstileSiteKey = @"0x4AAAAAACHhxczw6fJGwPBg";

@interface LoginViewController () <WKScriptMessageHandler, UITextFieldDelegate>
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UITextField *emailField;
@property (nonatomic, strong) UITextField *passwordField;
@property (nonatomic, strong) WKWebView *turnstileWebView;
@property (nonatomic, strong) UIButton *loginButton;
@property (nonatomic, strong) UILabel *errorLabel;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, copy) NSString *turnstileToken;
@end

@implementation LoginViewController

- (UIStatusBarStyle)preferredStatusBarStyle {
	return [ITDTheme isDark] ? UIStatusBarStyleLightContent : UIStatusBarStyleDefault;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.view.backgroundColor = [ITDTheme background];

	self.scrollView = [[UIScrollView alloc] initWithFrame:self.view.bounds];
	self.scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.scrollView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
	[self.view addSubview:self.scrollView];

	UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(endEditing)];
	[self.scrollView addGestureRecognizer:tap];

	UILabel *logo = [[UILabel alloc] init];
	logo.text = @"ИТД";
	logo.font = [UIFont systemFontOfSize:46 weight:UIFontWeightHeavy];
	logo.textColor = [ITDTheme primaryText];
	logo.textAlignment = NSTextAlignmentCenter;

	UILabel *subtitle = [[UILabel alloc] init];
	subtitle.text = @"социальная сеть";
	subtitle.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
	subtitle.textColor = [ITDTheme secondaryText];
	subtitle.textAlignment = NSTextAlignmentCenter;

	self.emailField = [self fieldWithPlaceholder:@"Email"];
	self.emailField.keyboardType = UIKeyboardTypeEmailAddress;
	self.emailField.autocapitalizationType = UITextAutocapitalizationTypeNone;
	self.emailField.autocorrectionType = UITextAutocorrectionTypeNo;
	self.emailField.textContentType = UITextContentTypeUsername;
	self.emailField.returnKeyType = UIReturnKeyNext;
	self.emailField.delegate = self;

	self.passwordField = [self fieldWithPlaceholder:@"Пароль"];
	self.passwordField.secureTextEntry = YES;
	self.passwordField.textContentType = UITextContentTypePassword;
	self.passwordField.returnKeyType = UIReturnKeyGo;
	self.passwordField.delegate = self;

	self.turnstileWebView = [self buildTurnstileWebView];

	self.loginButton = [UIButton buttonWithType:UIButtonTypeSystem];
	[self.loginButton setTitle:@"Войти" forState:UIControlStateNormal];
	[self.loginButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
	self.loginButton.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
	self.loginButton.backgroundColor = [ITDTheme tint];
	self.loginButton.layer.cornerRadius = 10.0;
	self.loginButton.translatesAutoresizingMaskIntoConstraints = NO;
	[self.loginButton addTarget:self action:@selector(loginTapped) forControlEvents:UIControlEventTouchUpInside];

	UIButton *tokenButton = [UIButton buttonWithType:UIButtonTypeSystem];
	[tokenButton setTitle:@"Войти по refresh-токену" forState:UIControlStateNormal];
	[tokenButton setTitleColor:[ITDTheme tint] forState:UIControlStateNormal];
	tokenButton.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
	[tokenButton addTarget:self action:@selector(tokenTapped) forControlEvents:UIControlEventTouchUpInside];

	self.errorLabel = [[UILabel alloc] init];
	self.errorLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
	self.errorLabel.textColor = [UIColor colorWithRed:0.86 green:0.19 blue:0.22 alpha:1.0];
	self.errorLabel.numberOfLines = 0;
	self.errorLabel.textAlignment = NSTextAlignmentCenter;
	self.errorLabel.hidden = YES;

	self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:([ITDTheme isDark] ? UIActivityIndicatorViewStyleWhite : UIActivityIndicatorViewStyleGray)];
	self.spinner.hidesWhenStopped = YES;

	UILabel *footnote = [[UILabel alloc] init];
	footnote.text = @"итд.com";
	footnote.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
	footnote.textColor = [ITDTheme tertiaryText];
	footnote.textAlignment = NSTextAlignmentCenter;

	UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[
		logo, subtitle, self.emailField, self.passwordField,
		self.turnstileWebView, self.loginButton, self.spinner,
		self.errorLabel, tokenButton, footnote
	]];
	stack.axis = UILayoutConstraintAxisVertical;
	stack.spacing = 12;
	stack.translatesAutoresizingMaskIntoConstraints = NO;
	[stack setCustomSpacing:26 afterView:subtitle];
	[stack setCustomSpacing:20 afterView:self.passwordField];
	[stack setCustomSpacing:6 afterView:self.loginButton];
	[self.scrollView addSubview:stack];

	[NSLayoutConstraint activateConstraints:@[
		[stack.leadingAnchor constraintEqualToAnchor:self.scrollView.leadingAnchor constant:28],
		[stack.trailingAnchor constraintEqualToAnchor:self.scrollView.trailingAnchor constant:-28],
		[stack.topAnchor constraintEqualToAnchor:self.scrollView.topAnchor constant:90],
		[stack.bottomAnchor constraintEqualToAnchor:self.scrollView.bottomAnchor constant:-40],
		[stack.widthAnchor constraintEqualToAnchor:self.scrollView.widthAnchor constant:-56],
		[self.emailField.heightAnchor constraintEqualToConstant:46],
		[self.passwordField.heightAnchor constraintEqualToConstant:46],
		[self.loginButton.heightAnchor constraintEqualToConstant:46],
		[self.turnstileWebView.heightAnchor constraintEqualToConstant:80],
	]];

	[self registerForKeyboard];
	[self reloadTurnstile];
}

- (void)dealloc {
	@try {
		[self.turnstileWebView.configuration.userContentController removeScriptMessageHandlerForName:@"itd"];
	} @catch (NSException *e) {
		(void)e;
	}
}

#pragma mark - Поля

- (UITextField *)fieldWithPlaceholder:(NSString *)placeholder {
	UITextField *f = [[UITextField alloc] init];
	f.attributedPlaceholder = [[NSAttributedString alloc] initWithString:placeholder
		attributes:@{ NSForegroundColorAttributeName: [ITDTheme secondaryText] }];
	f.font = [UIFont systemFontOfSize:16 weight:UIFontWeightRegular];
	f.textColor = [ITDTheme primaryText];
	f.backgroundColor = [ITDTheme fieldBackground];
	f.layer.cornerRadius = 10.0;
	f.translatesAutoresizingMaskIntoConstraints = NO;
	UIView *pad = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 14, 46)];
	f.leftView = pad;
	f.leftViewMode = UITextFieldViewModeAlways;
	return f;
}

- (void)endEditing { [self.view endEditing:YES]; }

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
	if (textField == self.emailField) [self.passwordField becomeFirstResponder];
	else [self loginTapped];
	return YES;
}

#pragma mark - Turnstile

- (WKWebView *)buildTurnstileWebView {
	WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
	WKUserContentController *ucc = [[WKUserContentController alloc] init];
	[ucc addScriptMessageHandler:self name:@"itd"];
	cfg.userContentController = ucc;

	WKWebView *web = [[WKWebView alloc] initWithFrame:CGRectZero configuration:cfg];
	web.translatesAutoresizingMaskIntoConstraints = NO;
	web.backgroundColor = [UIColor clearColor];
	web.opaque = NO;
	web.scrollView.scrollEnabled = NO;
	web.scrollView.bounces = NO;
	return web;
}

- (void)reloadTurnstile {
	self.turnstileToken = nil;
	NSString *bg = [ITDTheme isDark] ? @"#101012" : @"#ffffff";
	NSString *theme = [ITDTheme isDark] ? @"dark" : @"light";
	NSString *html = [NSString stringWithFormat:
		@"<!DOCTYPE html><html><head>"
		 "<meta charset=\"utf-8\">"
		 "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no\">"
		 "<script src=\"https://challenges.cloudflare.com/turnstile/v0/api.js\" async defer></script>"
		 "<style>html,body{margin:0;padding:0;background:%@;} "
		 ".wrap{display:flex;justify-content:center;align-items:center;height:100vh;}</style>"
		 "</head><body><div class=\"wrap\">"
		 "<div class=\"cf-turnstile\" data-sitekey=\"%@\" data-theme=\"%@\" data-callback=\"onToken\"></div>"
		 "</div><script>function onToken(t){window.webkit.messageHandlers.itd.postMessage(t);}</script>"
		 "</body></html>", bg, kTurnstileSiteKey, theme];
	[self.turnstileWebView loadHTMLString:html baseURL:[NSURL URLWithString:@"https://xn--d1ah4a.com/"]];
}

- (void)userContentController:(WKUserContentController *)userContentController didReceiveScriptMessage:(WKScriptMessage *)message {
	if ([message.name isEqualToString:@"itd"] && [message.body isKindOfClass:[NSString class]]) {
		self.turnstileToken = message.body;
	}
}

#pragma mark - Вход

- (void)loginTapped {
	[self endEditing];
	self.errorLabel.hidden = YES;

	NSString *email = [self.emailField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	NSString *password = self.passwordField.text ?: @"";
	if (email.length == 0 || password.length == 0) {
		[self showError:@"Введите email и пароль"];
		return;
	}
	if (self.turnstileToken.length == 0) {
		[self showError:@"Подтвердите, что вы не робот"];
		return;
	}

	[self setLoading:YES];
	__weak typeof(self) weakSelf = self;
	[[ITDClient shared] signInWithEmail:email password:password turnstile:self.turnstileToken
							 completion:^(BOOL ok, NSString *message) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_) return;
		[self_ setLoading:NO];
		if (ok) {
			AppDelegate *app = (AppDelegate *)[UIApplication sharedApplication].delegate;
			[app showMain];
		} else {
			[self_ showError:message.length ? message : @"Не удалось войти"];
			[self_ reloadTurnstile];
		}
	}];
}

- (void)tokenTapped {
	UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Вход по токену"
																   message:@"Вставьте refresh_token из cookie"
															preferredStyle:UIAlertControllerStyleAlert];
	[alert addTextFieldWithConfigurationHandler:^(UITextField *tf) {
		tf.placeholder = @"refresh_token";
		tf.autocapitalizationType = UITextAutocapitalizationTypeNone;
		tf.autocorrectionType = UITextAutocorrectionTypeNo;
		if ([[ITDClient shared].refreshToken length]) tf.text = [ITDClient shared].refreshToken;
	}];
	[alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
	__weak typeof(self) weakSelf = self;
	[alert addAction:[UIAlertAction actionWithTitle:@"Войти" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
		NSString *token = alert.textFields.firstObject.text;
		[weakSelf setLoading:YES];
		[[ITDClient shared] signInWithRefreshToken:token completion:^(BOOL ok, NSString *message) {
			[weakSelf setLoading:NO];
			if (ok) {
				AppDelegate *app = (AppDelegate *)[UIApplication sharedApplication].delegate;
				[app showMain];
			} else {
				[weakSelf showError:message.length ? message : @"Не удалось войти по токену"];
			}
		}];
	}]];
	[self presentViewController:alert animated:YES completion:nil];
}

- (void)setLoading:(BOOL)loading {
	self.loginButton.enabled = !loading;
	self.loginButton.alpha = loading ? 0.6 : 1.0;
	if (loading) [self.spinner startAnimating]; else [self.spinner stopAnimating];
}

- (void)showError:(NSString *)text {
	self.errorLabel.text = text;
	self.errorLabel.hidden = NO;
}

#pragma mark - Клавиатура

- (void)registerForKeyboard {
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChange:)
												 name:UIKeyboardWillChangeFrameNotification object:nil];
}

- (void)keyboardWillChange:(NSNotification *)note {
	CGRect end = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
	CGRect kb = [self.view convertRect:end fromView:nil];
	CGFloat overlap = MAX(0.0, CGRectGetMaxY(self.view.bounds) - CGRectGetMinY(kb));
	UIEdgeInsets inset = UIEdgeInsetsMake(0, 0, overlap, 0);
	self.scrollView.contentInset = inset;
	self.scrollView.scrollIndicatorInsets = inset;
}

@end