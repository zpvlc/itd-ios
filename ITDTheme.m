#import "ITD.h"
#import <math.h>

@implementation ITDTheme

static BOOL _itdDark = NO;
static BOOL _itdThemeReady = NO;

+ (void)ensureTheme {
	if (_itdThemeReady) return;
	_itdThemeReady = YES;
	_itdDark = [[NSUserDefaults standardUserDefaults] boolForKey:@"itd_dark"];
}

+ (BOOL)isDark { [self ensureTheme]; return _itdDark; }
+ (void)setDark:(BOOL)dark {
	_itdDark = dark;
	[[NSUserDefaults standardUserDefaults] setBool:dark forKey:@"itd_dark"];
}

static UIColor *ITDColor(CGFloat lr, CGFloat lg, CGFloat lb, CGFloat dr, CGFloat dg, CGFloat db) {
	return [ITDTheme isDark] ? [UIColor colorWithRed:dr green:dg blue:db alpha:1.0]
							 : [UIColor colorWithRed:lr green:lg blue:lb alpha:1.0];
}

+ (UIColor *)tint { return [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0]; }
+ (UIColor *)background { return ITDColor(1.0, 1.0, 1.0, 0.05, 0.05, 0.06); }
+ (UIColor *)barBackground { return ITDColor(1.0, 1.0, 1.0, 0.07, 0.07, 0.08); }
+ (UIColor *)fieldBackground { return ITDColor(0.95, 0.95, 0.96, 0.12, 0.12, 0.13); }
+ (UIColor *)inputBarBackground { return ITDColor(0.97, 0.97, 0.97, 0.10, 0.10, 0.11); }
+ (UIColor *)bubbleIncoming { return ITDColor(0.91, 0.91, 0.92, 0.16, 0.16, 0.17); }
+ (UIColor *)groupedBackground { return ITDColor(0.937, 0.937, 0.949, 0.04, 0.04, 0.05); }
+ (UIColor *)separator { return ITDColor(0.78, 0.78, 0.78, 0.24, 0.24, 0.25); }
+ (UIColor *)primaryText { return ITDColor(0.0, 0.0, 0.0, 0.97, 0.97, 0.97); }
+ (UIColor *)secondaryText { return ITDColor(0.42, 0.42, 0.42, 0.63, 0.63, 0.65); }
+ (UIColor *)tertiaryText { return ITDColor(0.60, 0.60, 0.60, 0.45, 0.45, 0.47); }

+ (UIFont *)navFont { return [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold]; }
+ (UIFont *)titleFont { return [UIFont systemFontOfSize:28 weight:UIFontWeightBold]; }
+ (UIFont *)bodyFont { return [UIFont systemFontOfSize:15 weight:UIFontWeightRegular]; }
+ (UIFont *)captionFont { return [UIFont systemFontOfSize:13 weight:UIFontWeightRegular]; }

+ (void)styleNavigationBar:(UINavigationBar *)bar {
	bar.translucent = NO;
	bar.barTintColor = [ITDTheme barBackground];
	bar.barStyle = [ITDTheme isDark] ? UIBarStyleBlack : UIBarStyleDefault;
	bar.tintColor = [ITDTheme tint];
	bar.titleTextAttributes = @{ NSForegroundColorAttributeName: [ITDTheme primaryText],
								 NSFontAttributeName: [ITDTheme navFont] };
	if (@available(iOS 11.0, *)) {
		bar.largeTitleTextAttributes = @{ NSForegroundColorAttributeName: [ITDTheme primaryText],
										  NSFontAttributeName: [UIFont systemFontOfSize:34 weight:UIFontWeightBold] };
	}
}

+ (void)styleTableView:(UITableView *)tv {
	tv.separatorColor = [ITDTheme separator];
	tv.tableFooterView = [[UIView alloc] initWithFrame:CGRectZero];
	tv.backgroundColor = [ITDTheme background];
}

+ (UIImage *)verifiedBadge {
	UIImage *img = [UIImage imageNamed:@"verified"];
	if (img) return [img imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
	return [self iconNamed:@"verified" size:16];
}

+ (UIImage *)pinImageForPin:(ITDPin *)pin {
	if (!pin) return nil;
	NSString *slug = [pin.slug lowercaseString] ?: @"";
	NSString *name = nil;
	if ([slug containsString:@"survivor"]) name = @"pin_survivor";
	else if ([slug containsString:@"infected"]) name = @"pin_infected";
	else if ([slug containsString:@"itdold"]) name = @"pin_itdold";
	else if ([slug containsString:@"useritd"]) name = @"pin_useritd";
	if (name) {
		UIImage *img = [UIImage imageNamed:name];
		if (img) return img;
	}
	return [self iconNamed:@"pin" size:16];
}

+ (UIImage *)iconNamed:(NSString *)name size:(CGFloat)size {
	CGFloat target = size > 0 ? size : 24.0;
	UIImage *asset = [UIImage imageNamed:[@"ic_" stringByAppendingString:name]];
	if (asset) {
		if (fabs(asset.size.width - target) > 0.5 || fabs(asset.size.height - target) > 0.5) {
			UIImage *src = asset;
			UIGraphicsImageRendererFormat *fmt = [UIGraphicsImageRendererFormat defaultFormat];
			fmt.opaque = NO;
			UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(target, target) format:fmt];
			asset = [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
				[src drawInRect:CGRectMake(0, 0, target, target)];
			}];
		}
		return [asset imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
	}
	CGFloat s = target;
	UIGraphicsImageRendererFormat *fmt = [UIGraphicsImageRendererFormat defaultFormat];
	fmt.opaque = NO;
	UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(s, s) format:fmt];
	UIImage *img = [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
		CGContextRef c = ctx.CGContext;
		CGContextScaleCTM(c, s / 24.0, s / 24.0);
		CGContextSetLineWidth(c, 1.9);
		CGContextSetLineCap(c, kCGLineCapRound);
		CGContextSetLineJoin(c, kCGLineJoinRound);
		[[UIColor blackColor] setStroke];
		[[UIColor blackColor] setFill];

		UIBezierPath *p = [UIBezierPath bezierPath];
		BOOL fill = NO;

		if ([name isEqualToString:@"house"]) {
			[p moveToPoint:CGPointMake(3.5, 11)];
			[p addLineToPoint:CGPointMake(12, 3.5)];
			[p addLineToPoint:CGPointMake(20.5, 11)];
			[p moveToPoint:CGPointMake(5.8, 9.6)];
			[p addLineToPoint:CGPointMake(5.8, 20.5)];
			[p addLineToPoint:CGPointMake(18.2, 20.5)];
			[p addLineToPoint:CGPointMake(18.2, 9.6)];
		} else if ([name isEqualToString:@"search"]) {
			[p moveToPoint:CGPointMake(16.2, 16.2)];
			[p addLineToPoint:CGPointMake(21, 21)];
			[p moveToPoint:CGPointMake(17, 10.5)];
			[p addArcWithCenter:CGPointMake(10.5, 10.5) radius:6.5 startAngle:0 endAngle:2 * M_PI clockwise:YES];
		} else if ([name isEqualToString:@"bell"]) {
			[p moveToPoint:CGPointMake(6.5, 17)];
			[p addLineToPoint:CGPointMake(6.5, 11)];
			[p addCurveToPoint:CGPointMake(12, 5) controlPoint1:CGPointMake(6.5, 6.5) controlPoint2:CGPointMake(9, 5)];
			[p addCurveToPoint:CGPointMake(17.5, 11) controlPoint1:CGPointMake(15, 5) controlPoint2:CGPointMake(17.5, 6.5)];
			[p addLineToPoint:CGPointMake(17.5, 17)];
			[p moveToPoint:CGPointMake(5, 17)];
			[p addLineToPoint:CGPointMake(19, 17)];
			[p moveToPoint:CGPointMake(10, 20)];
			[p addQuadCurveToPoint:CGPointMake(14, 20) controlPoint:CGPointMake(12, 22)];
		} else if ([name isEqualToString:@"chat"]) {
			[p moveToPoint:CGPointMake(8, 17)];
			[p addLineToPoint:CGPointMake(6, 21)];
			[p addLineToPoint:CGPointMake(11, 17)];
			[p moveToPoint:CGPointMake(7.5, 17)];
			[p addLineToPoint:CGPointMake(3.5, 17)];
			[p addLineToPoint:CGPointMake(3.5, 5)];
			[p addLineToPoint:CGPointMake(20.5, 5)];
			[p addLineToPoint:CGPointMake(20.5, 17)];
			[p addLineToPoint:CGPointMake(7.5, 17)];
		} else if ([name isEqualToString:@"person"]) {
			[p moveToPoint:CGPointMake(16, 8)];
			[p addArcWithCenter:CGPointMake(12, 8) radius:4 startAngle:0 endAngle:2 * M_PI clockwise:YES];
			[p moveToPoint:CGPointMake(4.5, 20.5)];
			[p addCurveToPoint:CGPointMake(19.5, 20.5) controlPoint1:CGPointMake(4.5, 13.5) controlPoint2:CGPointMake(19.5, 13.5)];
		} else if ([name isEqualToString:@"heart"] || [name isEqualToString:@"heartfill"]) {
			[p moveToPoint:CGPointMake(12, 20.5)];
			[p addCurveToPoint:CGPointMake(3, 9.5) controlPoint1:CGPointMake(9, 17.5) controlPoint2:CGPointMake(3, 13)];
			[p addCurveToPoint:CGPointMake(12, 7) controlPoint1:CGPointMake(3, 4) controlPoint2:CGPointMake(9.5, 4.5)];
			[p addCurveToPoint:CGPointMake(21, 9.5) controlPoint1:CGPointMake(14.5, 4.5) controlPoint2:CGPointMake(21, 4)];
			[p addCurveToPoint:CGPointMake(12, 20.5) controlPoint1:CGPointMake(21, 13) controlPoint2:CGPointMake(15, 17.5)];
			[p closePath];
			fill = [name isEqualToString:@"heartfill"];
		} else if ([name isEqualToString:@"comment"]) {
			[p moveToPoint:CGPointMake(8, 16.5)];
			[p addLineToPoint:CGPointMake(6.5, 20)];
			[p addLineToPoint:CGPointMake(11, 16.5)];
			[p moveToPoint:CGPointMake(7, 16.5)];
			[p addLineToPoint:CGPointMake(4, 16.5)];
			[p addLineToPoint:CGPointMake(4, 4.5)];
			[p addLineToPoint:CGPointMake(20, 4.5)];
			[p addLineToPoint:CGPointMake(20, 16.5)];
			[p addLineToPoint:CGPointMake(7, 16.5)];
		} else if ([name isEqualToString:@"repost"]) {
			[p moveToPoint:CGPointMake(6, 9)];
			[p addLineToPoint:CGPointMake(17, 9)];
			[p moveToPoint:CGPointMake(14.5, 6.5)];
			[p addLineToPoint:CGPointMake(17, 9)];
			[p addLineToPoint:CGPointMake(14.5, 11.5)];
			[p moveToPoint:CGPointMake(18, 15)];
			[p addLineToPoint:CGPointMake(7, 15)];
			[p moveToPoint:CGPointMake(9.5, 12.5)];
			[p addLineToPoint:CGPointMake(7, 15)];
			[p addLineToPoint:CGPointMake(9.5, 17.5)];
		} else if ([name isEqualToString:@"eye"]) {
			[p moveToPoint:CGPointMake(2.5, 12)];
			[p addQuadCurveToPoint:CGPointMake(21.5, 12) controlPoint:CGPointMake(12, 3)];
			[p addQuadCurveToPoint:CGPointMake(2.5, 12) controlPoint:CGPointMake(12, 21)];
			[p moveToPoint:CGPointMake(14.8, 12)];
			[p addArcWithCenter:CGPointMake(12, 12) radius:2.8 startAngle:0 endAngle:2 * M_PI clockwise:YES];
		} else if ([name isEqualToString:@"send"]) {
			[p moveToPoint:CGPointMake(3, 11)];
			[p addLineToPoint:CGPointMake(21, 3.5)];
			[p addLineToPoint:CGPointMake(13.5, 21)];
			[p addLineToPoint:CGPointMake(10.5, 13.5)];
			[p closePath];
			fill = YES;
		} else if ([name isEqualToString:@"settings"]) {
			[p moveToPoint:CGPointMake(16.5, 12)];
			[p addArcWithCenter:CGPointMake(12, 12) radius:4.5 startAngle:0 endAngle:2 * M_PI clockwise:YES];
			for (int i = 0; i < 8; i++) {
				CGFloat ang = i * M_PI / 4.0;
				[p moveToPoint:CGPointMake(12 + cos(ang) * 6.2, 12 + sin(ang) * 6.2)];
				[p addLineToPoint:CGPointMake(12 + cos(ang) * 8.6, 12 + sin(ang) * 8.6)];
			}
		} else if ([name isEqualToString:@"logout"]) {
			[p moveToPoint:CGPointMake(13, 4.5)];
			[p addLineToPoint:CGPointMake(5, 4.5)];
			[p addLineToPoint:CGPointMake(5, 19.5)];
			[p addLineToPoint:CGPointMake(13, 19.5)];
			[p moveToPoint:CGPointMake(11, 12)];
			[p addLineToPoint:CGPointMake(20.5, 12)];
			[p moveToPoint:CGPointMake(18, 9.5)];
			[p addLineToPoint:CGPointMake(20.5, 12)];
			[p addLineToPoint:CGPointMake(18, 14.5)];
		} else if ([name isEqualToString:@"plus"]) {
			[p moveToPoint:CGPointMake(12, 5)];
			[p addLineToPoint:CGPointMake(12, 19)];
			[p moveToPoint:CGPointMake(5, 12)];
			[p addLineToPoint:CGPointMake(19, 12)];
		} else if ([name isEqualToString:@"check"]) {
			[p moveToPoint:CGPointMake(4.5, 12.5)];
			[p addLineToPoint:CGPointMake(10, 18)];
			[p addLineToPoint:CGPointMake(19.5, 6.5)];
		} else if ([name isEqualToString:@"close"]) {
			[p moveToPoint:CGPointMake(6, 6)];
			[p addLineToPoint:CGPointMake(18, 18)];
			[p moveToPoint:CGPointMake(18, 6)];
			[p addLineToPoint:CGPointMake(6, 18)];
		} else if ([name isEqualToString:@"lock"]) {
			[p moveToPoint:CGPointMake(5.5, 11)];
			[p addLineToPoint:CGPointMake(18.5, 11)];
			[p addLineToPoint:CGPointMake(18.5, 20)];
			[p addLineToPoint:CGPointMake(5.5, 20)];
			[p closePath];
			[p moveToPoint:CGPointMake(8, 11)];
			[p addLineToPoint:CGPointMake(8, 8)];
			[p addQuadCurveToPoint:CGPointMake(16, 8) controlPoint:CGPointMake(12, 3)];
			[p addLineToPoint:CGPointMake(16, 11)];
		} else if ([name isEqualToString:@"verified"]) {
			[p moveToPoint:CGPointMake(21, 12)];
			[p addArcWithCenter:CGPointMake(12, 12) radius:9 startAngle:0 endAngle:2 * M_PI clockwise:YES];
			[p moveToPoint:CGPointMake(7.5, 12)];
			[p addLineToPoint:CGPointMake(10.6, 15.2)];
			[p addLineToPoint:CGPointMake(16.6, 8.8)];
		} else if ([name isEqualToString:@"download"]) {
			[p moveToPoint:CGPointMake(12, 3)];
			[p addLineToPoint:CGPointMake(12, 15)];
			[p moveToPoint:CGPointMake(7.5, 10.5)];
			[p addLineToPoint:CGPointMake(12, 15)];
			[p addLineToPoint:CGPointMake(16.5, 10.5)];
			[p moveToPoint:CGPointMake(5, 17)];
			[p addLineToPoint:CGPointMake(5, 20.5)];
			[p addLineToPoint:CGPointMake(19, 20.5)];
			[p addLineToPoint:CGPointMake(19, 17)];
		} else if ([name isEqualToString:@"pin"]) {
			[p moveToPoint:CGPointMake(17.5, 9.5)];
			[p addArcWithCenter:CGPointMake(12, 9.5) radius:5.5 startAngle:0 endAngle:2 * M_PI clockwise:YES];
			[p moveToPoint:CGPointMake(9.7, 13.8)];
			[p addLineToPoint:CGPointMake(12, 20.5)];
			[p addLineToPoint:CGPointMake(14.3, 13.8)];
		} else if ([name isEqualToString:@"clock"]) {
			[p moveToPoint:CGPointMake(20.5, 12)];
			[p addArcWithCenter:CGPointMake(12, 12) radius:8.5 startAngle:0 endAngle:2 * M_PI clockwise:YES];
			[p moveToPoint:CGPointMake(12, 7)];
			[p addLineToPoint:CGPointMake(12, 12)];
			[p addLineToPoint:CGPointMake(15.5, 14)];
		} else if ([name isEqualToString:@"mail"]) {
			[p moveToPoint:CGPointMake(3.5, 5.5)];
			[p addLineToPoint:CGPointMake(20.5, 5.5)];
			[p addLineToPoint:CGPointMake(20.5, 18.5)];
			[p addLineToPoint:CGPointMake(3.5, 18.5)];
			[p closePath];
			[p moveToPoint:CGPointMake(3.8, 6.2)];
			[p addLineToPoint:CGPointMake(12, 13)];
			[p addLineToPoint:CGPointMake(20.2, 6.2)];
		} else if ([name isEqualToString:@"key"]) {
			[p moveToPoint:CGPointMake(12, 12)];
			[p addArcWithCenter:CGPointMake(8, 12) radius:4 startAngle:0 endAngle:2 * M_PI clockwise:YES];
			[p moveToPoint:CGPointMake(11.8, 12)];
			[p addLineToPoint:CGPointMake(20, 12)];
			[p moveToPoint:CGPointMake(17, 12)];
			[p addLineToPoint:CGPointMake(17, 15)];
			[p moveToPoint:CGPointMake(20, 12)];
			[p addLineToPoint:CGPointMake(20, 15)];
		} else if ([name isEqualToString:@"refresh"]) {
			[p moveToPoint:CGPointMake(19.5, 12)];
			[p addArcWithCenter:CGPointMake(12, 12) radius:7.5 startAngle:0 endAngle:M_PI * 1.55 clockwise:YES];
			[p moveToPoint:CGPointMake(19.5, 6)];
			[p addLineToPoint:CGPointMake(19.7, 11.8)];
			[p addLineToPoint:CGPointMake(14.2, 10.5)];
		} else if ([name isEqualToString:@"back"]) {
			[p moveToPoint:CGPointMake(15, 4)];
			[p addLineToPoint:CGPointMake(7, 12)];
			[p addLineToPoint:CGPointMake(15, 20)];
		} else if ([name isEqualToString:@"more"]) {
			fill = YES;
			for (int i = 0; i < 3; i++) {
				[p moveToPoint:CGPointMake(5 + i * 7 + 1.5, 12)];
				[p addArcWithCenter:CGPointMake(5 + i * 7, 12) radius:1.5 startAngle:0 endAngle:2 * M_PI clockwise:YES];
			}
		} else {
			[p moveToPoint:CGPointMake(19, 12)];
			[p addArcWithCenter:CGPointMake(12, 12) radius:7 startAngle:0 endAngle:2 * M_PI clockwise:YES];
		}

		if (fill) [p fill]; else [p stroke];
	}];
	return [img imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

@end

@implementation ITDGradientLabel

- (void)setNuksta:(BOOL)nuksta {
	_nuksta = nuksta;
	self.textColor = nuksta
		? [UIColor colorWithRed:0.20 green:0.80 blue:1.0 alpha:1.0]
		: [ITDTheme primaryText];
}

@end