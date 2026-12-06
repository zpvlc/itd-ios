#import "ITD.h"

NSNotificationName const ITDLoggedOutNotification = @"ITDLoggedOutNotification";

static NSString * const kBaseURL = @"https://xn--d1ah4a.com/";
static NSString * const kAccessKey = @"itd_access_token";
static NSString * const kRefreshKey = @"itd_refresh_token";
static NSString * const kDeviceKey = @"itd_device_id";
static NSString * const kUserKey = @"itd_user";

@interface ITDClient ()
@property (nonatomic, strong) NSURLSession *session;
@end

@implementation ITDClient

+ (instancetype)shared {
	static ITDClient *shared = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{ shared = [[ITDClient alloc] init]; });
	return shared;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration defaultSessionConfiguration];
		cfg.timeoutIntervalForRequest = 45;
		cfg.HTTPAdditionalHeaders = nil;
		_session = [NSURLSession sessionWithConfiguration:cfg];
		NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
		_accessToken = [d stringForKey:kAccessKey] ?: @"";
		_refreshToken = [d stringForKey:kRefreshKey] ?: @"";
		NSDictionary *u = [d dictionaryForKey:kUserKey];
		if (u) _currentUser = [ITDUser fromDict:u];
	}
	return self;
}

- (BOOL)isLoggedIn { return self.accessToken.length > 0 || self.refreshToken.length > 0; }

- (void)saveSession {
	NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
	[d setObject:self.accessToken ?: @"" forKey:kAccessKey];
	[d setObject:self.refreshToken ?: @"" forKey:kRefreshKey];
	if (self.currentUser) {
		[d setObject:@{ @"id": self.currentUser.uid ?: @"",
						@"username": self.currentUser.username ?: @"",
						@"displayName": self.currentUser.displayName ?: @"",
						@"avatar": self.currentUser.avatar ?: @"" } forKey:kUserKey];
	} else {
		[d removeObjectForKey:kUserKey];
	}
	[d synchronize];
}

- (void)logout {
	self.accessToken = @"";
	self.refreshToken = @"";
	self.currentUser = nil;
	[[NSUserDefaults standardUserDefaults] removeObjectForKey:kAccessKey];
	[[NSUserDefaults standardUserDefaults] removeObjectForKey:kRefreshKey];
	[[NSUserDefaults standardUserDefaults] removeObjectForKey:kUserKey];
	dispatch_async(dispatch_get_main_queue(), ^{
		[[NSNotificationCenter defaultCenter] postNotificationName:ITDLoggedOutNotification object:nil];
	});
}

#pragma mark - Низкоуровневые запросы

- (NSString *)deviceId {
	NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
	NSString *v = [d stringForKey:kDeviceKey];
	if (!v.length) {
		v = [[NSUUID UUID] UUIDString];
		[d setObject:v forKey:kDeviceKey];
	}
	return v;
}

- (NSMutableURLRequest *)requestWithMethod:(NSString *)method
									  path:(NSString *)path
									 query:(nullable NSDictionary *)query
									  body:(nullable id)body {
	NSString *full = [kBaseURL stringByAppendingString:path];
	NSURLComponents *comp = [NSURLComponents componentsWithString:full];
	if (query.count) {
		NSMutableArray<NSURLQueryItem *> *items = [NSMutableArray array];
		[query enumerateKeysAndObjectsUsingBlock:^(id key, id value, BOOL *stop) {
			if ([value isKindOfClass:[NSString class]] && [value length] == 0) return;
			[items addObject:[NSURLQueryItem queryItemWithName:key value:[value description]]];
		}];
		comp.queryItems = items;
	}
	NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:comp.URL];
	req.HTTPMethod = method;
	[req setValue:@"application/json" forHTTPHeaderField:@"Accept"];
	[req setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 12_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/16A366"
			forHTTPHeaderField:@"User-Agent"];
	if (self.accessToken.length) {
		[req setValue:[@"Bearer " stringByAppendingString:self.accessToken] forHTTPHeaderField:@"Authorization"];
	}
	if ([path hasPrefix:@"api/v1/messenger"]) {
		[req setValue:[self deviceId] forHTTPHeaderField:@"x-device-id"];
		[req setValue:@"XMLHttpRequest" forHTTPHeaderField:@"x-requested-with"];
	}
	if (body) {
		[req setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
		NSData *data = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
		req.HTTPBody = data;
	}
	return req;
}

- (void)sendRequest:(NSURLRequest *)req
		 completion:(void (^)(id json, NSHTTPURLResponse *resp, NSError *error))completion {
	NSURLSessionDataTask *task = [self.session dataTaskWithRequest:req
		completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
			id json = nil;
			if (data.length) {
				json = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
			}
			dispatch_async(dispatch_get_main_queue(), ^{
				if (completion) completion(json, (NSHTTPURLResponse *)response, error);
			});
		}];
	[task resume];
}

- (void)refreshWithCompletion:(void (^)(BOOL ok, BOOL expired))completion {
	if (!self.refreshToken.length) { if (completion) completion(NO, NO); return; }
	NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:[kBaseURL stringByAppendingString:@"api/v1/auth/refresh"]]];
	req.HTTPMethod = @"POST";
	[req setValue:[NSString stringWithFormat:@"is_auth=1; refresh_token=%@", self.refreshToken] forHTTPHeaderField:@"Cookie"];
	[req setValue:@"application/json" forHTTPHeaderField:@"Accept"];
	[self sendRequest:req completion:^(id json, NSHTTPURLResponse *resp, NSError *error) {
		NSString *at = ITDString(json, @"accessToken");
		if (!at.length) {
			BOOL expired = (error == nil && resp != nil && (resp.statusCode == 401 || resp.statusCode == 403));
			if (completion) completion(NO, expired);
			return;
		}
		NSString *rt = ITDString(json, @"refreshToken");
		if (!rt.length) rt = [self refreshFromSetCookie:resp];
		self.accessToken = at;
		if (rt.length) self.refreshToken = rt;
		[self saveSession];
		if (completion) completion(YES, NO);
	}];
}

- (nullable NSString *)refreshFromSetCookie:(NSHTTPURLResponse *)resp {
	NSString *cookie = resp.allHeaderFields[@"Set-Cookie"];
	if (![cookie isKindOfClass:[NSString class]]) return nil;
	NSRange r = [cookie rangeOfString:@"refresh_token="];
	if (r.location == NSNotFound) return nil;
	NSString *tail = [cookie substringFromIndex:NSMaxRange(r)];
	NSRange semi = [tail rangeOfString:@";"];
	if (semi.location != NSNotFound) tail = [tail substringToIndex:semi.location];
	tail = [tail stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	return tail.length ? tail : nil;
}

- (void)performMethod:(NSString *)method
				 path:(NSString *)path
				query:(nullable NSDictionary *)query
				 body:(nullable id)body
				retry:(BOOL)retry
		   completion:(ITDJSONBlock)completion {
	NSMutableURLRequest *req = [self requestWithMethod:method path:path query:query body:body];
	[self sendRequest:req completion:^(id json, NSHTTPURLResponse *resp, NSError *error) {
		NSInteger status = resp.statusCode;
		if (status == 401 && retry && self.refreshToken.length) {
			[self refreshWithCompletion:^(BOOL ok, BOOL expired) {
				if (ok) {
					[self performMethod:method path:path query:query body:body retry:NO completion:completion];
				} else {
					if (expired) [self logout];
					if (completion) completion(json, status, error);
				}
			}];
			return;
		}
		if (completion) completion(json, status, error);
	}];
}

#pragma mark - Авторизация

- (void)signInWithEmail:(NSString *)email
			   password:(NSString *)password
			  turnstile:(NSString *)turnstile
			 completion:(void (^)(BOOL, NSString *))completion {
	NSDictionary *body = @{ @"email": email ?: @"",
							@"password": password ?: @"",
							@"turnstileToken": turnstile ?: @"" };
	NSMutableURLRequest *req = [self requestWithMethod:@"POST" path:@"api/v1/auth/sign-in" query:nil body:body];
	[self sendRequest:req completion:^(id json, NSHTTPURLResponse *resp, NSError *error) {
		if (resp.statusCode >= 200 && resp.statusCode < 300) {
			NSString *at = ITDString(json, @"accessToken");
			if (!at.length) {
				BOOL need = ITDBool(json, @"requiresVerification");
				completion(NO, need ? @"Требуется подтверждение входа на сайте итд" : @"Сервер не вернул токен");
				return;
			}
			self.accessToken = at;
			NSString *rt = ITDString(json, @"refreshToken");
			if (!rt.length) rt = [self refreshFromSetCookie:resp];
			self.refreshToken = rt ?: @"";
			[self finishLoginWithCompletion:completion];
		} else if (error) {
			completion(NO, [NSString stringWithFormat:@"Ошибка сети: %@", error.localizedDescription]);
		} else {
			completion(NO, [NSString stringWithFormat:@"Ошибка авторизации: %ld", (long)resp.statusCode]);
		}
	}];
}

- (void)signInWithRefreshToken:(NSString *)token completion:(void (^)(BOOL, NSString *))completion {
	NSString *t = [token stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	NSRange r = [t rangeOfString:@"refresh_token="];
	if (r.location != NSNotFound) {
		t = [t substringFromIndex:NSMaxRange(r)];
		NSRange semi = [t rangeOfString:@";"];
		if (semi.location != NSNotFound) t = [t substringToIndex:semi.location];
	}
	if (!t.length) { completion(NO, @"Пустой токен"); return; }
	self.refreshToken = t;
	[self refreshWithCompletion:^(BOOL ok, BOOL expired) {
		if (!ok) {
			completion(NO, expired ? @"Токен истёк или недействителен" : @"Ошибка сети при входе по токену");
			return;
		}
		[self finishLoginWithCompletion:completion];
	}];
}

- (void)applySessionTokens:(NSString *)accessToken refreshToken:(NSString *)refreshToken
				completion:(void (^)(BOOL, NSString *))completion {
	if (!accessToken.length) { completion(NO, @"Сервер не вернул токен"); return; }
	self.accessToken = accessToken;
	if (refreshToken.length) self.refreshToken = refreshToken;
	[self finishLoginWithCompletion:completion];
}

- (void)finishLoginWithCompletion:(void (^)(BOOL, NSString *))completion {
	[self loadOwnProfile:^(ITDUser *user, NSError *error) {
		if (!user || !user.username.length) {
			completion(NO, @"Не удалось загрузить профиль");
			return;
		}
		self.currentUser = user;
		[self saveSession];
		completion(YES, @"");
	}];
}

#pragma mark - Профиль

- (void)loadOwnProfile:(void (^)(ITDUser *, NSError *))completion {
	NSString *known = self.currentUser.username;
	if (known.length) {
		[self loadUser:known completion:^(ITDUser *u, NSError *e) {
			if (u) { self.currentUser = u; [self saveSession]; completion(u, nil); }
			else { completion(nil, e); }
		}];
		return;
	}
	[self performMethod:@"GET" path:@"api/users/me" query:nil body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		NSDictionary *d = [json isKindOfClass:[NSDictionary class]] ? (ITDDict(json, @"user") ?: json) : nil;
		ITDUser *u = d ? [ITDUser fromDict:d] : nil;
		if (u) {
			self.currentUser = u;
			[self saveSession];
			completion(u, nil);
			return;
		}
		completion(nil, error ?: [NSError errorWithDomain:@"itd" code:status userInfo:nil]);
	}];
}

- (void)loadUser:(NSString *)username completion:(void (^)(ITDUser *, NSError *))completion {
	NSString *enc = [username stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLPathAllowedCharacterSet]];
	NSString *path = [@"api/users/" stringByAppendingString:enc ?: @""];
	[self performMethod:@"GET" path:path query:nil body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		NSDictionary *d = [json isKindOfClass:[NSDictionary class]] ? (ITDDict(json, @"user") ?: json) : nil;
		ITDUser *u = d ? [ITDUser fromDict:d] : nil;
		completion(u, u ? nil : (error ?: [NSError errorWithDomain:@"itd" code:status userInfo:nil]));
	}];
}

- (void)followUser:(NSString *)uid follow:(BOOL)follow completion:(void (^)(BOOL))completion {
	NSString *enc = [uid stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLPathAllowedCharacterSet]];
	NSString *path = [NSString stringWithFormat:@"api/users/%@/follow", enc ?: @""];
	[self performMethod:(follow ? @"POST" : @"DELETE") path:path query:nil body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		if (completion) completion(status >= 200 && status < 300);
	}];
}

#pragma mark - Посты

- (NSArray<ITDPost *> *)postsFromJSON:(id)json nextCursor:(NSString **)outCursor {
	NSDictionary *data = ITDDict(json, @"data") ?: ([json isKindOfClass:[NSDictionary class]] ? json : nil);
	NSMutableArray *result = [NSMutableArray array];
	for (NSDictionary *d in ITDArray(data, @"posts")) {
		ITDPost *p = [ITDPost fromDict:d];
		if (p) [result addObject:p];
	}
	NSDictionary *pg = ITDDict(data, @"pagination");
	NSString *next = ITDString(pg, @"nextCursor");
	if (outCursor) *outCursor = next.length ? next : nil;
	return result;
}

- (void)loadFeedTab:(NSString *)tab cursor:(NSString *)cursor
		 completion:(void (^)(NSArray<ITDPost *> *, NSString *, NSError *))completion {
	NSMutableDictionary *q = [NSMutableDictionary dictionaryWithDictionary:@{ @"tab": tab ?: @"popular", @"limit": @"20" }];
	if (cursor.length) q[@"cursor"] = cursor;
	[self performMethod:@"GET" path:@"api/posts" query:q body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		NSString *next = nil;
		NSArray *posts = [self postsFromJSON:json nextCursor:&next];
		completion(posts, next, (status >= 200 && status < 300) ? nil : (error ?: [NSError errorWithDomain:@"itd" code:status userInfo:nil]));
	}];
}

- (void)loadUserPosts:(NSString *)username cursor:(NSString *)cursor
		   completion:(void (^)(NSArray<ITDPost *> *, NSString *, NSError *))completion {
	NSString *enc = [username stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLPathAllowedCharacterSet]];
	NSMutableDictionary *q = [NSMutableDictionary dictionaryWithDictionary:@{ @"sort": @"new", @"limit": @"20" }];
	if (cursor.length) q[@"cursor"] = cursor;
	NSString *path = [NSString stringWithFormat:@"api/posts/user/%@", enc ?: @""];
	[self performMethod:@"GET" path:path query:q body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		NSString *next = nil;
		NSArray *posts = [self postsFromJSON:json nextCursor:&next];
		completion(posts, next, (status >= 200 && status < 300) ? nil : (error ?: [NSError errorWithDomain:@"itd" code:status userInfo:nil]));
	}];
}

- (void)loadUserLikedPosts:(NSString *)username cursor:(NSString *)cursor
				completion:(void (^)(NSArray<ITDPost *> *, NSString *, NSError *))completion {
	NSString *enc = [username stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLPathAllowedCharacterSet]];
	NSMutableDictionary *q = [NSMutableDictionary dictionaryWithDictionary:@{ @"limit": @"20" }];
	if (cursor.length) q[@"cursor"] = cursor;
	NSString *path = [NSString stringWithFormat:@"api/posts/user/%@/liked", enc ?: @""];
	[self performMethod:@"GET" path:path query:q body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		NSString *next = nil;
		NSArray *posts = [self postsFromJSON:json nextCursor:&next];
		completion(posts, next, (status >= 200 && status < 300) ? nil : (error ?: [NSError errorWithDomain:@"itd" code:status userInfo:nil]));
	}];
}

- (void)createPostWithContent:(NSString *)content wallRecipientId:(NSString *)wallRecipientId
				   completion:(void (^)(BOOL))completion {
	NSMutableDictionary *body = [NSMutableDictionary dictionaryWithObject:content ?: @"" forKey:@"content"];
	if (wallRecipientId.length) body[@"wallRecipientId"] = wallRecipientId;
	[self performMethod:@"POST" path:@"api/posts" query:nil body:body retry:YES completion:^(id json, NSInteger status, NSError *error) {
		if (completion) completion(status >= 200 && status < 300);
	}];
}

- (void)loadHashtagPosts:(NSString *)tag cursor:(NSString *)cursor
			  completion:(void (^)(NSArray<ITDPost *> *, NSString *, NSError *))completion {
	NSString *enc = [tag stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLPathAllowedCharacterSet]];
	NSMutableDictionary *q = [NSMutableDictionary dictionaryWithDictionary:@{ @"limit": @"20" }];
	if (cursor.length) q[@"cursor"] = cursor;
	NSString *path = [NSString stringWithFormat:@"api/hashtags/%@/posts", enc ?: @""];
	[self performMethod:@"GET" path:path query:q body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		NSString *next = nil;
		NSArray *posts = [self postsFromJSON:json nextCursor:&next];
		completion(posts, next, (status >= 200 && status < 300) ? nil : (error ?: [NSError errorWithDomain:@"itd" code:status userInfo:nil]));
	}];
}

- (void)toggleLikePost:(NSString *)postId liked:(BOOL)liked
			completion:(void (^)(BOOL ok, BOOL liked, NSInteger count))completion {
	NSString *path = [NSString stringWithFormat:@"api/posts/%@/like", postId ?: @""];
	[self performMethod:(liked ? @"POST" : @"DELETE") path:path query:nil body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		if (status >= 200 && status < 300) {
			completion(YES, ITDBool(json, @"liked"), ITDInteger(json, @"likesCount"));
		} else {
			completion(NO, NO, 0);
		}
	}];
}

- (void)loadCommentsForPost:(NSString *)postId sort:(NSString *)sort cursor:(NSString *)cursor
				 completion:(void (^)(NSArray<ITDComment *> *, NSString *, NSError *))completion {
	NSMutableDictionary *q = [NSMutableDictionary dictionaryWithDictionary:@{ @"sort": sort.length ? sort : @"popular", @"limit": @"20" }];
	if (cursor.length) q[@"cursor"] = cursor;
	NSString *path = [NSString stringWithFormat:@"api/posts/%@/comments", postId ?: @""];
	[self performMethod:@"GET" path:path query:q body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		NSDictionary *data = ITDDict(json, @"data") ?: json;
		NSMutableArray *items = [NSMutableArray array];
		for (NSDictionary *d in ITDArray(data, @"comments")) {
			ITDComment *c = [ITDComment fromDict:d];
			if (c) [items addObject:c];
		}
		NSString *next = ITDString(data, @"nextCursor");
		completion(items, next.length ? next : nil, (status >= 200 && status < 300) ? nil : (error ?: [NSError errorWithDomain:@"itd" code:status userInfo:nil]));
	}];
}

- (void)addComment:(NSString *)text toPost:(NSString *)postId completion:(void (^)(BOOL))completion {
	NSString *path = [NSString stringWithFormat:@"api/posts/%@/comments", postId ?: @""];
	[self performMethod:@"POST" path:path query:nil body:@{ @"content": text ?: @"" } retry:YES completion:^(id json, NSInteger status, NSError *error) {
		if (completion) completion(status >= 200 && status < 300);
	}];
}

- (void)likeComment:(NSString *)commentId liked:(BOOL)liked
		 completion:(void (^)(BOOL, BOOL, NSInteger))completion {
	NSString *path = [NSString stringWithFormat:@"api/comments/%@/like", commentId ?: @""];
	[self performMethod:(liked ? @"POST" : @"DELETE") path:path query:nil body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		if (status >= 200 && status < 300) {
			completion(YES, ITDBool(json, @"liked"), ITDInteger(json, @"likesCount"));
		} else {
			completion(NO, NO, 0);
		}
	}];
}

- (void)loadRepliesForComment:(NSString *)commentId
				   completion:(void (^)(NSArray<ITDComment *> *, NSError *))completion {
	NSString *path = [NSString stringWithFormat:@"api/comments/%@/replies", commentId ?: @""];
	NSDictionary *q = @{ @"page": @"1", @"limit": @"50", @"sort": @"oldest" };
	[self performMethod:@"GET" path:path query:q body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		NSDictionary *data = ITDDict(json, @"data") ?: json;
		NSMutableArray *items = [NSMutableArray array];
		for (NSDictionary *d in ITDArray(data, @"replies")) {
			ITDComment *c = [ITDComment fromDict:d];
			if (c) [items addObject:c];
		}
		completion(items, (status >= 200 && status < 300) ? nil : (error ?: [NSError errorWithDomain:@"itd" code:status userInfo:nil]));
	}];
}

- (void)addReply:(NSString *)text toComment:(NSString *)commentId
	 replyToUserId:(NSString *)userId
	  completion:(void (^)(BOOL))completion {
	NSString *path = [NSString stringWithFormat:@"api/comments/%@/replies", commentId ?: @""];
	NSDictionary *body = @{ @"content": text ?: @"",
							@"replyToUserId": userId.length ? userId : (id)[NSNull null] };
	[self performMethod:@"POST" path:path query:nil body:body retry:YES completion:^(id json, NSInteger status, NSError *error) {
		if (completion) completion(status >= 200 && status < 300);
	}];
}

- (void)deleteComment:(NSString *)commentId completion:(void (^)(BOOL))completion {
	NSString *path = [NSString stringWithFormat:@"api/comments/%@", commentId ?: @""];
	[self performMethod:@"DELETE" path:path query:nil body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		if (completion) completion(status >= 200 && status < 300);
	}];
}

- (void)reportComment:(NSString *)commentId completion:(void (^)(BOOL))completion {
	NSDictionary *body = @{ @"targetType": @"comment",
							@"targetId": commentId ?: @"",
							@"reason": @"other" };
	[self performMethod:@"POST" path:@"api/reports" query:nil body:body retry:YES completion:^(id json, NSInteger status, NSError *error) {
		if (completion) completion(status >= 200 && status < 300);
	}];
}

- (void)viewPost:(NSString *)postId {
	if (!postId.length) return;
	NSString *path = [NSString stringWithFormat:@"api/posts/%@/view", postId];
	[self performMethod:@"POST" path:path query:nil body:nil retry:NO completion:nil];
}

#pragma mark - Поиск

- (void)search:(NSString *)query completion:(void (^)(NSArray<ITDAuthor *> *, NSArray<ITDHashtag *> *, NSError *))completion {
	NSDictionary *q = @{ @"q": query ?: @"", @"userLimit": @"20", @"hashtagLimit": @"20" };
	[self performMethod:@"GET" path:@"api/search/" query:q body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		NSDictionary *data = ITDDict(json, @"data") ?: json;
		NSMutableArray *users = [NSMutableArray array];
		for (NSDictionary *d in ITDArray(data, @"users")) {
			ITDAuthor *a = [ITDAuthor fromDict:d];
			if (a) [users addObject:a];
		}
		NSMutableArray *tags = [NSMutableArray array];
		for (NSDictionary *d in ITDArray(data, @"hashtags")) {
			ITDHashtag *h = [ITDHashtag fromDict:d];
			if (h) [tags addObject:h];
		}
		completion(users, tags, (status >= 200 && status < 300) ? nil : (error ?: [NSError errorWithDomain:@"itd" code:status userInfo:nil]));
	}];
}

- (void)loadTrendingHashtags:(void (^)(NSArray<ITDHashtag *> *, NSError *))completion {
	[self performMethod:@"GET" path:@"api/hashtags/trending" query:@{ @"limit": @"10" } body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		NSDictionary *data = ITDDict(json, @"data") ?: json;
		NSMutableArray *items = [NSMutableArray array];
		for (NSDictionary *d in ITDArray(data, @"hashtags")) {
			ITDHashtag *h = [ITDHashtag fromDict:d];
			if (h) [items addObject:h];
		}
		completion(items, (status >= 200 && status < 300) ? nil : (error ?: [NSError errorWithDomain:@"itd" code:status userInfo:nil]));
	}];
}

- (void)loadTopClans:(void (^)(NSArray<ITDClan *> *, NSError *))completion {
	[self performMethod:@"GET" path:@"api/users/stats/top-clans" query:nil body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		NSMutableArray *items = [NSMutableArray array];
		for (NSDictionary *d in ITDArray(json, @"clans")) {
			ITDClan *c = [ITDClan fromDict:d];
			if (c) [items addObject:c];
		}
		completion(items, (status >= 200 && status < 300) ? nil : (error ?: [NSError errorWithDomain:@"itd" code:status userInfo:nil]));
	}];
}

- (void)loadFollowersForUser:(NSString *)userId page:(NSInteger)page
				  completion:(void (^)(NSArray<ITDAuthor *> *, BOOL, NSError *))completion {
	[self loadUserListForUser:userId path:@"followers" page:page completion:completion];
}

- (void)loadFollowingForUser:(NSString *)userId page:(NSInteger)page
				  completion:(void (^)(NSArray<ITDAuthor *> *, BOOL, NSError *))completion {
	[self loadUserListForUser:userId path:@"following" page:page completion:completion];
}

- (void)loadUserListForUser:(NSString *)userId path:(NSString *)path page:(NSInteger)page
				 completion:(void (^)(NSArray<ITDAuthor *> *, BOOL, NSError *))completion {
	NSDictionary *q = @{ @"page": @(page), @"limit": @"20" };
	NSString *p = [NSString stringWithFormat:@"api/users/%@/%@", userId ?: @"", path];
	[self performMethod:@"GET" path:p query:q body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		NSDictionary *data = ITDDict(json, @"data") ?: json;
		NSMutableArray *items = [NSMutableArray array];
		for (NSDictionary *d in ITDArray(data, @"users")) {
			ITDAuthor *a = [ITDAuthor fromDict:d];
			if (a) [items addObject:a];
		}
		BOOL hasMore = YES;
		NSDictionary *pg = ITDDict(data, @"pagination");
		if (pg) hasMore = ITDBool(pg, @"hasMore");
		else hasMore = (items.count >= 20);
		completion(items, hasMore, (status >= 200 && status < 300) ? nil : (error ?: [NSError errorWithDomain:@"itd" code:status userInfo:nil]));
	}];
}

#pragma mark - Уведомления

- (void)loadNotifications:(void (^)(NSArray<ITDNotification *> *, NSError *))completion {
	[self performMethod:@"GET" path:@"api/notifications/" query:@{ @"limit": @"40", @"offset": @"0" } body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		NSMutableArray *items = [NSMutableArray array];
		for (NSDictionary *d in ITDArray(json, @"notifications")) {
			ITDNotification *n = [ITDNotification fromDict:d];
			if (n) [items addObject:n];
		}
		completion(items, (status >= 200 && status < 300) ? nil : (error ?: [NSError errorWithDomain:@"itd" code:status userInfo:nil]));
	}];
}

- (void)markNotificationsRead {
	[self performMethod:@"POST" path:@"api/notifications/read-all" query:nil body:@{} retry:NO completion:nil];
}

#pragma mark - Чаты

- (void)loadChats:(void (^)(NSArray<ITDChat *> *, NSError *))completion {
	[self performMethod:@"GET" path:@"api/v1/messenger/chats" query:@{ @"limit": @"100", @"manual_unread": @"1" } body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		NSMutableArray *items = [NSMutableArray array];
		for (NSDictionary *d in ITDArray(json, @"chats")) {
			ITDChat *c = [ITDChat fromDict:d];
			if (c) [items addObject:c];
		}
		completion(items, (status >= 200 && status < 300) ? nil : (error ?: [NSError errorWithDomain:@"itd" code:status userInfo:nil]));
	}];
}

- (void)loadMessagesForChat:(NSString *)chatId before:(NSString *)before
				 completion:(void (^)(NSArray<ITDMessage *> *, NSString *, NSError *))completion {
	NSMutableDictionary *q = [NSMutableDictionary dictionaryWithDictionary:@{ @"limit": @"50" }];
	if (before.length) q[@"before"] = before;
	NSString *path = [NSString stringWithFormat:@"api/v1/messenger/chats/%@/messages", chatId ?: @""];
	[self performMethod:@"GET" path:path query:q body:nil retry:YES completion:^(id json, NSInteger status, NSError *error) {
		NSMutableArray *items = [NSMutableArray array];
		for (NSDictionary *d in ITDArray(json, @"messages")) {
			ITDMessage *m = [ITDMessage fromDict:d];
			if (m) [items addObject:m];
		}
		NSString *next = ITDString(json, @"next_before");
		completion(items, next.length ? next : nil, (status >= 200 && status < 300) ? nil : (error ?: [NSError errorWithDomain:@"itd" code:status userInfo:nil]));
	}];
}

- (void)sendMessage:(NSString *)text toChat:(NSString *)chatId completion:(void (^)(BOOL, ITDMessage *))completion {
	NSDictionary *body = @{ @"client_message_id": [[[NSUUID UUID] UUIDString] lowercaseString],
							@"text": text ?: @"",
							@"reply_to_id": [NSNull null] };
	NSString *path = [NSString stringWithFormat:@"api/v1/messenger/chats/%@/messages", chatId ?: @""];
	[self performMethod:@"POST" path:path query:nil body:body retry:YES completion:^(id json, NSInteger status, NSError *error) {
		if (status >= 200 && status < 300) {
			ITDMessage *m = [ITDMessage new];
			m.messageId = ITDString(json, @"message_id");
			m.senderId = self.currentUser.uid;
			m.text = text;
			m.createdAt = ITDString(json, @"created_at");
			completion(YES, m);
		} else {
			completion(NO, nil);
		}
	}];
}

- (void)markChatRead:(NSString *)chatId messageId:(NSString *)messageId {
	if (!chatId.length || !messageId.length) return;
	NSString *path = [NSString stringWithFormat:@"api/v1/messenger/chats/%@/read", chatId];
	[self performMethod:@"POST" path:path query:nil body:@{ @"last_read_message": messageId } retry:NO completion:nil];
}

@end