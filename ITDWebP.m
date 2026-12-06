#import "ITD.h"
#include "webp/decode.h"

UIImage *ITDDecodeWebPData(NSData *data) {
	if (![data isKindOfClass:[NSData class]] || data.length < 12) return nil;
	const uint8_t *bytes = (const uint8_t *)data.bytes;
	if (!(bytes[0] == 'R' && bytes[1] == 'I' && bytes[2] == 'F' && bytes[3] == 'F' &&
		  bytes[8] == 'W' && bytes[9] == 'E' && bytes[10] == 'B' && bytes[11] == 'P')) {
		return nil;
	}

	int w = 0, h = 0;
	uint8_t *rgba = WebPDecodeRGBA(bytes, (size_t)data.length, &w, &h);
	if (!rgba || w <= 0 || h <= 0) {
		if (rgba) WebPFree(rgba);
		return nil;
	}

	NSData *copy = [NSData dataWithBytes:rgba length:(NSUInteger)w * (NSUInteger)h * 4];
	WebPFree(rgba);

	CGDataProviderRef provider = CGDataProviderCreateWithCFData((__bridge CFDataRef)copy);
	CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
	CGImageRef cg = CGImageCreate(w, h, 8, 32, (size_t)w * 4, space,
								  (CGBitmapInfo)(kCGBitmapByteOrder32Big | kCGImageAlphaLast),
								  provider, NULL, false, kCGRenderingIntentDefault);
	UIImage *img = cg ? [UIImage imageWithCGImage:cg] : nil;
	if (cg) CGImageRelease(cg);
	if (provider) CGDataProviderRelease(provider);
	if (space) CGColorSpaceRelease(space);
	return img;
}