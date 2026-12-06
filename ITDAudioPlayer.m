#import "ITD.h"
#import <AVFoundation/AVFoundation.h>

static AVPlayer *_itdPlayer;
static NSString *_itdCurrentURL;
static __weak UIButton *_itdCurrentButton;

@implementation ITDAudioPlayer

+ (void)initialize {
	if (self != [ITDAudioPlayer class]) return;
	NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
	[nc addObserver:self selector:@selector(itemDidEnd:) name:AVPlayerItemDidPlayToEndTimeNotification object:nil];
	[nc addObserver:self selector:@selector(itemFailed:) name:AVPlayerItemFailedToPlayToEndTimeNotification object:nil];
}

+ (UIImage *)playIcon {
	return [[ITDTheme iconNamed:@"play" size:14] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

+ (UIImage *)pauseIcon {
	return [[ITDTheme iconNamed:@"pause" size:14] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

+ (void)toggleURL:(NSString *)url button:(UIButton *)button {
	if (!url.length) return;
	if (_itdCurrentURL && [_itdCurrentURL isEqualToString:url] && _itdPlayer) {
		if (_itdPlayer.rate != 0) {
			[_itdPlayer pause];
			[button setImage:[self playIcon] forState:UIControlStateNormal];
		} else {
			[_itdPlayer play];
			[button setImage:[self pauseIcon] forState:UIControlStateNormal];
		}
		return;
	}
	[_itdPlayer pause];
	_itdPlayer = nil;
	_itdCurrentURL = [url copy];
	_itdCurrentButton = button;

	AVPlayerItem *item = [AVPlayerItem playerItemWithURL:[NSURL URLWithString:url]];
	_itdPlayer = [AVPlayer playerWithPlayerItem:item];
	[_itdPlayer play];
	[button setImage:[self pauseIcon] forState:UIControlStateNormal];
}

+ (void)itemDidEnd:(NSNotification *)note {
	[_itdPlayer pause];
	if (_itdCurrentButton) [_itdCurrentButton setImage:[self playIcon] forState:UIControlStateNormal];
	_itdCurrentURL = nil;
	_itdPlayer = nil;
}

+ (void)itemFailed:(NSNotification *)note {
	if (_itdCurrentButton) [_itdCurrentButton setImage:[self playIcon] forState:UIControlStateNormal];
	_itdCurrentURL = nil;
	_itdPlayer = nil;
	UIAlertController *a = [UIAlertController alertControllerWithTitle:nil
															  message:@"Не удалось воспроизвести аудио"
													   preferredStyle:UIAlertControllerStyleAlert];
	[a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
	UIViewController *top = [UIApplication sharedApplication].keyWindow.rootViewController;
	while (top.presentedViewController) top = top.presentedViewController;
	[top presentViewController:a animated:YES completion:nil];
}

@end