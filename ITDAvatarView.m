#import "ITD.h"

static NSCache *ITDImageCache(void) {
	static NSCache *cache;
	static dispatch_once_t once;
	dispatch_once(&once, ^{ cache = [NSCache new]; cache.countLimit = 200; });
	return cache;
}

@implementation ITDImageLoader

+ (void)loadURL:(NSString *)url into:(UIImageView *)imageView {
	NSString *abs = ITDURLString(url);
	if (!abs.length || !imageView) return;
	NSUInteger tag = abs.hash;
	imageView.tag = tag;
	[self loadURL:abs completion:^(UIImage *image) {
		if (image && imageView.tag == tag) imageView.image = image;
	}];
}

+ (void)loadURL:(NSString *)url completion:(void (^)(UIImage *))completion {
	NSString *abs = ITDURLString(url);
	if (!abs.length) { if (completion) completion(nil); return; }
	UIImage *cached = [ITDImageCache() objectForKey:abs];
	if (cached) { if (completion) completion(cached); return; }

	NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:abs]];
	[req setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 12_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/16A366"
			forHTTPHeaderField:@"User-Agent"];
	NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:req
		completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
			UIImage *img = data.length ? [self decodeData:data] : nil;
			if (img) [ITDImageCache() setObject:img forKey:abs];
			dispatch_async(dispatch_get_main_queue(), ^{
				if (completion) completion(img);
			});
		}];
	[task resume];
}

+ (UIImage *)decodeData:(NSData *)data {
	if (data.length >= 12) {
		const uint8_t *b = (const uint8_t *)data.bytes;
		if (b[0] == 'R' && b[1] == 'I' && b[2] == 'F' && b[3] == 'F' &&
			b[8] == 'W' && b[9] == 'E' && b[10] == 'B' && b[11] == 'P') {
			UIImage *webp = ITDDecodeWebPData(data);
			if (webp) return webp;
		}
	}
	return [UIImage imageWithData:data];
}

@end

@implementation ITDAvatarView

- (instancetype)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (self) {
		self.backgroundColor = [ITDTheme fieldBackground];
		self.clipsToBounds = YES;
		self.layer.borderWidth = 0.5;
		self.layer.borderColor = [ITDTheme separator].CGColor;

		_imageView = [[UIImageView alloc] initWithFrame:self.bounds];
		_imageView.contentMode = UIViewContentModeScaleAspectFill;
		_imageView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
		_imageView.clipsToBounds = YES;
		[self addSubview:_imageView];

		_label = [[UILabel alloc] initWithFrame:self.bounds];
		_label.textAlignment = NSTextAlignmentCenter;
		_label.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
		_label.textColor = [ITDTheme secondaryText];
		_label.adjustsFontSizeToFitWidth = YES;
		_label.minimumScaleFactor = 0.4;
		_label.numberOfLines = 1;
		_label.lineBreakMode = NSLineBreakByClipping;
		[self addSubview:_label];
	}
	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	self.layer.cornerRadius = MIN(self.bounds.size.width, self.bounds.size.height) / 2.0;
	self.imageView.frame = self.bounds;
	self.label.frame = self.bounds;
	if (self.label.text.length > 0) {
		// Эмодзи-аватар: чуть меньше базовый кегль, чтобы широкие эмодзи не обрезались.
		self.label.font = [UIFont systemFontOfSize:self.bounds.size.height * 0.42 weight:UIFontWeightMedium];
	} else {
		self.label.font = [UIFont systemFontOfSize:self.bounds.size.height * 0.5 weight:UIFontWeightMedium];
	}
}

- (void)setAvatar:(NSString *)avatar name:(NSString *)name {
	self.imageView.image = nil;

	NSString *abs = ITDURLString(avatar);
	if (abs.length) {
		self.imageView.hidden = NO;
		self.label.hidden = YES;
		[ITDImageLoader loadURL:abs into:self.imageView];
		return;
	}

	self.imageView.hidden = YES;
	self.label.hidden = NO;
	NSString *emoji = [avatar stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (emoji.length) {
		self.label.text = emoji;
	} else {
		NSString *src = name.length ? name : @"?";
		self.label.text = [[src substringToIndex:1] uppercaseString];
	}
}

- (void)prepareForReuse {
	self.imageView.image = nil;
}

@end