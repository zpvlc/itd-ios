#import "ITD.h"

@interface ITDImageViewController () <UIScrollViewDelegate>
@property (nonatomic, copy) NSString *url;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIImageView *imageView;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) UILabel *errorLabel;
@property (nonatomic, strong) UIImage *image;
@property (nonatomic, assign) BOOL laidOut;
@end

@implementation ITDImageViewController

- (instancetype)initWithURL:(NSString *)url {
	self = [super init];
	if (self) {
		_url = [url copy];
		self.modalPresentationStyle = UIModalPresentationFullScreen;
		self.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
	}
	return self;
}

- (UIStatusBarStyle)preferredStatusBarStyle { return UIStatusBarStyleLightContent; }

- (void)viewDidLoad {
	[super viewDidLoad];
	self.view.backgroundColor = [UIColor blackColor];

	self.scrollView = [[UIScrollView alloc] initWithFrame:self.view.bounds];
	self.scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.scrollView.delegate = self;
	self.scrollView.minimumZoomScale = 1.0;
	self.scrollView.maximumZoomScale = 4.0;
	self.scrollView.showsHorizontalScrollIndicator = NO;
	self.scrollView.showsVerticalScrollIndicator = NO;
	self.scrollView.backgroundColor = [UIColor blackColor];
	[self.view addSubview:self.scrollView];

	self.imageView = [[UIImageView alloc] initWithFrame:self.scrollView.bounds];
	self.imageView.contentMode = UIViewContentModeScaleAspectFit;
	self.imageView.backgroundColor = [UIColor blackColor];
	[self.scrollView addSubview:self.imageView];

	UITapGestureRecognizer *doubleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(doubleTapped:)];
	doubleTap.numberOfTapsRequired = 2;
	[self.scrollView addGestureRecognizer:doubleTap];

	self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhiteLarge];
	self.spinner.center = self.view.center;
	self.spinner.autoresizingMask = UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin |
									UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
	[self.view addSubview:self.spinner];

	self.errorLabel = [[UILabel alloc] initWithFrame:CGRectMake(24, 0, self.view.bounds.size.width - 48, 44)];
	self.errorLabel.text = @"Не удалось загрузить картинку";
	self.errorLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.7];
	self.errorLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
	self.errorLabel.textAlignment = NSTextAlignmentCenter;
	self.errorLabel.hidden = YES;
	self.errorLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[self.view addSubview:self.errorLabel];

	UIButton *close = [self roundButtonWithIcon:@"close" action:@selector(closeTapped)];
	close.tag = 1001;
	[self.view addSubview:close];

	UIButton *download = [self roundButtonWithIcon:@"download" action:@selector(downloadTapped)];
	download.tag = 1002;
	[self.view addSubview:download];

	[self loadImage];
}

- (UIButton *)roundButtonWithIcon:(NSString *)icon action:(SEL)action {
	UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
	b.frame = CGRectMake(0, 0, 44, 44);
	b.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.45];
	b.layer.cornerRadius = 22.0;
	[b setImage:[[ITDTheme iconNamed:icon size:22] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
	b.tintColor = [UIColor whiteColor];
	[b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
	return b;
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	CGFloat top = 0;
	if (@available(iOS 11.0, *)) top = self.view.safeAreaInsets.top;
	else top = 20;
	UIButton *close = [self.view viewWithTag:1001];
	UIButton *download = [self.view viewWithTag:1002];
	close.frame = CGRectMake(12, top + 8, 44, 44);
	download.frame = CGRectMake(self.view.bounds.size.width - 56, top + 8, 44, 44);
	self.errorLabel.center = self.view.center;
	if (self.image && !self.laidOut) [self layoutImage];
}

- (void)loadImage {
	[self.spinner startAnimating];
	__weak typeof(self) weakSelf = self;
	[ITDImageLoader loadURL:self.url completion:^(UIImage *image) {
		__strong typeof(weakSelf) self_ = weakSelf;
		if (!self_) return;
		[self_.spinner stopAnimating];
		if (!image) {
			self_.errorLabel.hidden = NO;
			return;
		}
		self_.image = image;
		self_.imageView.image = image;
		[self_ layoutImage];
	}];
}

- (void)layoutImage {
	if (!self.image) return;
	self.laidOut = YES;
	CGSize bounds = self.scrollView.bounds.size;
	if (bounds.width < 1 || bounds.height < 1) return;
	CGSize is = self.image.size;
	if (is.width < 1 || is.height < 1) return;
	CGFloat scale = MIN(bounds.width / is.width, bounds.height / is.height);
	CGSize fit = CGSizeMake(is.width * scale, is.height * scale);
	self.imageView.frame = CGRectMake(0, 0, fit.width, fit.height);
	self.scrollView.contentSize = fit;
	self.scrollView.zoomScale = 1.0;
	CGFloat dx = MAX(0, (bounds.width - fit.width) / 2.0);
	CGFloat dy = MAX(0, (bounds.height - fit.height) / 2.0);
	self.scrollView.contentInset = UIEdgeInsetsMake(dy, dx, dy, dx);
}

- (void)closeTapped {
	[self dismissViewControllerAnimated:YES completion:nil];
}

- (void)downloadTapped {
	if (!self.image) return;
	UIImageWriteToSavedPhotosAlbum(self.image, self, @selector(image:didFinishSavingWithError:contextInfo:), NULL);
}

- (void)image:(UIImage *)image didFinishSavingWithError:(NSError *)error contextInfo:(void *)contextInfo {
	NSString *message = error ? [NSString stringWithFormat:@"Не удалось сохранить: %@", error.localizedDescription]
							  : @"Картинка сохранена в Фото";
	UIAlertController *alert = [UIAlertController alertControllerWithTitle:nil message:message
															preferredStyle:UIAlertControllerStyleAlert];
	[alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
	[self presentViewController:alert animated:YES completion:nil];
}

- (void)doubleTapped:(UITapGestureRecognizer *)gesture {
	if (self.scrollView.zoomScale > 1.01) {
		[self.scrollView setZoomScale:1.0 animated:YES];
	} else {
		CGPoint p = [gesture locationInView:self.imageView];
		CGFloat w = self.scrollView.bounds.size.width / 2.0;
		CGFloat h = self.scrollView.bounds.size.height / 2.0;
		[self.scrollView zoomToRect:CGRectMake(p.x - w / 2.0, p.y - h / 2.0, w, h) animated:YES];
	}
}

- (UIView *)viewForZoomingInScrollView:(UIScrollView *)scrollView {
	return self.imageView;
}

@end