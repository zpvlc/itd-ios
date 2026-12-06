# vendor

- `webp/` — публичные заголовки [libwebp](https://chromium.googlesource.com/webm/libwebp) v1.4.0 (BSD).
- `libwebp.a` — статическая сборка libwebp под `arm64-apple-ios12.0` (декодер WebP).
- `webp/COPYING` — текст лицензии libwebp.

Пересобрать `libwebp.a` можно из исходников libwebp (src/dec, src/dsp, src/utils) тем же
iOS-тулчейном:

```bash
clang -target arm64-apple-ios12.0 -isysroot "$THEOS/sdks/iPhoneOS12.4.sdk" -O2 -fPIC -I. -c ...
llvm-ar rcs libwebp.a *.o
```