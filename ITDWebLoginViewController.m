#import "ITD.h"
#import <WebKit/WebKit.h>

@interface ITDWebLoginViewController () <WKScriptMessageHandler, WKNavigationDelegate>
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) UIButton *closeButton;
@property (nonatomic, assign) BOOL done;
@end

@implementation ITDWebLoginViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.view.backgroundColor = [ITDTheme background];
	self.modalPresentationStyle = UIModalPresentationFullScreen;

	WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
	WKUserContentController *ucc = [[WKUserContentController alloc] init];
	[ucc addScriptMessageHandler:self name:@"itdLogin"];

	NSString *js = @"(function(){ (async function(){ "
		"for(var i=0;i<90;i++){ try{ "
		"var r=await fetch('/api/v1/auth/refresh',{method:'POST',credentials:'include'}); "
		"if(r.status===200){ var t=await r.text(); if(t.indexOf('accessToken')>=0){ "
		"window.webkit.messageHandlers.itdLogin.postMessage({status:200, body:t}); break; } } "
		"}catch(e){} "
		"await new Promise(function(res){setTimeout(res,2000);}); } })(); })();";

	WKUserScript *us = [[WKUserScript alloc] initWithSource:js
											 injectionTime:WKUserScriptInjectionTimeAtDocumentStart
										  forMainFrameOnly:NO];
	[ucc addUserScript:us];
	cfg.userContentController = ucc;

	self.webView = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:cfg];
	self.webView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.webView.navigationDelegate = self;
	[self.view addSubview:self.webView];

	self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:([ITDTheme isDark] ? UIActivityIndicatorViewStyleWhiteLarge : UIActivityIndicatorViewStyleGray)];
	self.spinner.center = self.view.center;
	self.spinner.autoresizingMask = UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin |
									UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
	[self.view addSubview:self.spinner];

	self.closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
	self.closeButton.frame = CGRectMake(0, 0, 44, 44);
	self.closeButton.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.35];
	self.closeButton.layer.cornerRadius = 22.0;
	[self.closeButton setImage:[[ITDTheme iconNamed:@"close" size:20] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]
					  forState:UIControlStateNormal];
	self.closeButton.tintColor = [UIColor whiteColor];
	[self.closeButton addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
	[self.view addSubview:self.closeButton];

	[self load];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	CGFloat top = 0;
	if (@available(iOS 11.0, *)) top = self.view.safeAreaInsets.top;
	else top = 20;
	self.closeButton.frame = CGRectMake(self.view.bounds.size.width - 56, top + 8, 44, 44);
}

- (void)load {
	[self.spinner startAnimating];
	NSURL *url = [NSURL URLWithString:@"https://xn--d1ah4a.com/login"];
	[self.webView loadRequest:[NSURLRequest requestWithURL:url]];
}

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
	[self.spinner stopAnimating];
}

- (void)webView:(WKWebView *)webView didFailNavigation:(WKNavigation *)navigation withError:(NSError *)error {
	[self.spinner stopAnimating];
}

- (void)userContentController:(WKUserContentController *)userContentController
	  didReceiveScriptMessage:(WKScriptMessage *)message {
	if (![message.name isEqualToString:@"itdLogin"] || self.done) return;
	if (![message.body isKindOfClass:[NSDictionary class]]) return;

	NSDictionary *payload = message.body;
	NSString *body = ITDString(payload, @"body");
	if (!body.length) return;
	NSData *data = [body dataUsingEncoding:NSUTF8StringEncoding];
	NSDictionary *json = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
	NSString *access = ITDString(json, @"accessToken");
	if (!access.length) return;

	self.done = YES;
	[self.userContentController removeScriptMessageHandlerForName:@"itdLogin"];
	__weak typeof(self) weakSelf = self;
	[self.webView.configuration.websiteDataStore.httpCookieStore getAllCookies:^(NSArray<NSHTTPCookie *> *cookies) {
		NSString *refresh = nil;
		for (NSHTTPCookie *c in cookies) {
			if ([c.name isEqualToString:@"refresh_token"] && c.value.length) { refresh = c.value; break; }
		}
		__strong typeof(weakSelf) self_ = weakSelf;
		if (self_.onSuccess) self_.onSuccess(access, refresh);
	}];
}

- (WKUserContentController *)userContentController {
	return self.webView.configuration.userContentController;
}

- (void)closeTapped {
	[self.userContentController removeScriptMessageHandlerForName:@"itdLogin"];
	[self dismissViewControllerAnimated:YES completion:nil];
}

@end