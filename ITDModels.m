#import "ITD.h"

NSString *ITDURLString(NSString *raw) {
	if (![raw isKindOfClass:[NSString class]]) return nil;
	NSString *s = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (s.length == 0 || [s isEqualToString:@"null"]) return nil;
	if ([s hasPrefix:@"http://"] || [s hasPrefix:@"https://"]) return s;
	if ([s hasPrefix:@"//"]) return [@"https:" stringByAppendingString:s];
	if ([s hasPrefix:@"/"]) return [@"https://xn--d1ah4a.com" stringByAppendingString:s];
	return nil;
}

NSString *ITDMediaURLString(NSString *raw) {
	if (![raw isKindOfClass:[NSString class]]) return nil;
	NSString *s = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (s.length == 0 || [s isEqualToString:@"null"]) return nil;
	if ([s hasPrefix:@"http://"] || [s hasPrefix:@"https://"]) return s;
	if ([s hasPrefix:@"//"]) return [@"https:" stringByAppendingString:s];
	NSString *path = s;
	while ([path hasPrefix:@"/"]) path = [path substringFromIndex:1];
	return [@"https://xn--d1ah4a.com/" stringByAppendingString:path];
}

NSString *ITDPinURL(ITDPin *pin) {
	if (!pin) return nil;
	if (pin.url.length) return ITDMediaURLString(pin.url);
	if (pin.slug.length) {
		if ([pin.slug containsString:@"."]) return [@"https://xn--d1ah4a.com/assets/pins/" stringByAppendingString:pin.slug];
		return [NSString stringWithFormat:@"https://xn--d1ah4a.com/assets/pins/%@.png", pin.slug];
	}
	return nil;
}

NSString *ITDCompactCount(NSInteger n) {
	if (n < 1000) return [NSString stringWithFormat:@"%ld", (long)n];
	if (n < 1000000) return [NSString stringWithFormat:@"%.1fK", n / 1000.0];
	return [NSString stringWithFormat:@"%.1fM", n / 1000000.0];
}

static NSString *ITDPlural(NSInteger n, NSString *one, NSString *few, NSString *many) {
	NSInteger n10 = n % 10, n100 = n % 100;
	if (n10 == 1 && n100 != 11) return one;
	if (n10 >= 2 && n10 <= 4 && (n100 < 10 || n100 >= 20)) return few;
	return many;
}

NSString *ITDLastSeenText(NSString *unit, NSInteger value, BOOL online) {
	if (online) return @"в сети";
	if (![unit isKindOfClass:[NSString class]] || unit.length == 0) return nil;
	if ([unit isEqualToString:@"just_now"]) return @"Был(а) только что";
	if ([unit isEqualToString:@"recently"]) return @"Был(а) недавно";
	NSString *word = nil;
	if ([unit isEqualToString:@"minutes"]) word = ITDPlural(value, @"минуту", @"минуты", @"минут");
	else if ([unit isEqualToString:@"hours"]) word = ITDPlural(value, @"час", @"часа", @"часов");
	else if ([unit isEqualToString:@"days"]) word = ITDPlural(value, @"день", @"дня", @"дней");
	else if ([unit isEqualToString:@"months"]) word = ITDPlural(value, @"месяц", @"месяца", @"месяцев");
	else if ([unit isEqualToString:@"years"]) word = ITDPlural(value, @"год", @"года", @"лет");
	if (!word) return @"Был(а) недавно";
	return [NSString stringWithFormat:@"Был(а) %ld %@ назад", (long)value, word];
}

static NSDate *ITDDateFromISO(NSString *iso) {
	if (![iso isKindOfClass:[NSString class]] || iso.length == 0) return nil;
	NSISO8601DateFormatter *f = [[NSISO8601DateFormatter alloc] init];
	f.formatOptions = NSISO8601DateFormatWithInternetDateTime | NSISO8601DateFormatWithFractionalSeconds;
	NSDate *date = [f dateFromString:iso];
	if (!date) {
		f.formatOptions = NSISO8601DateFormatWithInternetDateTime;
		date = [f dateFromString:iso];
	}
	return date;
}

NSString *ITDRegistrationDate(NSString *iso) {
	NSDate *date = ITDDateFromISO(iso);
	if (!date) return nil;
	NSDateFormatter *out = [[NSDateFormatter alloc] init];
	out.locale = [NSLocale localeWithLocaleIdentifier:@"ru_RU"];
	out.dateFormat = @"LLLL yyyy";
	NSString *s = [out stringFromDate:date];
	s = [s lowercaseStringWithLocale:[NSLocale localeWithLocaleIdentifier:@"ru_RU"]];
	return [NSString stringWithFormat:@"Регистрация: %@ г.", s];
}

NSString *ITDTimeAgo(NSString *iso) {
	if (![iso isKindOfClass:[NSString class]] || iso.length == 0) return @"";
	NSDate *date = nil;
	NSISO8601DateFormatter *f = [[NSISO8601DateFormatter alloc] init];
	f.formatOptions = NSISO8601DateFormatWithInternetDateTime | NSISO8601DateFormatWithFractionalSeconds;
	date = [f dateFromString:iso];
	if (!date) {
		f.formatOptions = NSISO8601DateFormatWithInternetDateTime;
		date = [f dateFromString:iso];
	}
	if (!date) {
		NSDateFormatter *df = [[NSDateFormatter alloc] init];
		df.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
		df.dateFormat = @"yyyy-MM-dd'T'HH:mm:ss.SSSZ";
		date = [df dateFromString:iso];
	}
	if (!date) return @"";

	NSTimeInterval delta = [[NSDate date] timeIntervalSinceDate:date];
	if (delta < 0) delta = 0;
	if (delta < 60) return @"только что";
	if (delta < 3600) return [NSString stringWithFormat:@"%ld мин", (long)(delta / 60)];
	if (delta < 86400) return [NSString stringWithFormat:@"%ld ч", (long)(delta / 3600)];
	if (delta < 604800) return [NSString stringWithFormat:@"%ld д", (long)(delta / 86400)];

	NSDateFormatter *out = [[NSDateFormatter alloc] init];
	out.locale = [NSLocale localeWithLocaleIdentifier:@"ru_RU"];
	out.dateFormat = @"d MMM";
	return [out stringFromDate:date];
}

@implementation ITDPin
+ (instancetype)fromDict:(NSDictionary *)d {
	if (![d isKindOfClass:[NSDictionary class]]) return nil;
	ITDPin *p = [ITDPin new];
	p.slug = ITDString(d, @"slug");
	p.name = ITDString(d, @"name");
	p.url = ITDString(d, @"url");
	return p;
}
@end

@implementation ITDAuthor
+ (instancetype)fromDict:(NSDictionary *)d {
	if (![d isKindOfClass:[NSDictionary class]]) return nil;
	ITDAuthor *a = [ITDAuthor new];
	a.uid = ITDString(d, @"id") ?: ITDString(d, @"user_id");
	a.username = ITDString(d, @"username");
	a.displayName = ITDString(d, @"displayName") ?: ITDString(d, @"display_name") ?: a.username;
	a.avatar = ITDString(d, @"avatar");
	a.clanAvatar = ITDString(d, @"clanAvatar") ?: ITDString(d, @"clan_avatar");
	a.verified = ITDBool(d, @"verified") || ITDBool(d, @"isVerified");
	a.online = ITDBool(d, @"online");
	a.isFollowing = ITDBool(d, @"isFollowing");
	a.hasNuksta = ITDBool(d, @"hasNuksta") || ITDBool(d, @"has_itdplus");
	a.pin = [ITDPin fromDict:ITDDict(d, @"pin")];
	NSDictionary *nick = ITDDict(d, @"activeNickname") ?: ITDDict(d, @"active_nickname");
	a.nickname = ITDString(nick, @"label");
	return a;
}
@end

@implementation ITDAttachment
+ (instancetype)fromDict:(NSDictionary *)d {
	if (![d isKindOfClass:[NSDictionary class]]) return nil;
	ITDAttachment *a = [ITDAttachment new];
	a.type = ITDString(d, @"type");
	a.url = ITDURLString(ITDString(d, @"url"));
	a.mimeType = ITDString(d, @"mimeType") ?: ITDString(d, @"mime");
	a.filename = ITDString(d, @"filename");
	a.width = ITDInteger(d, @"width");
	a.height = ITDInteger(d, @"height");
	return a;
}
@end

@implementation ITDPost
+ (instancetype)fromDict:(NSDictionary *)d {
	if (![d isKindOfClass:[NSDictionary class]]) return nil;
	ITDPost *p = [ITDPost new];
	p.postId = ITDString(d, @"id");
	p.content = ITDString(d, @"content");
	p.createdAt = ITDString(d, @"createdAt");
	p.author = [ITDAuthor fromDict:ITDDict(d, @"author")];
	NSMutableArray *atts = [NSMutableArray array];
	for (NSDictionary *ad in ITDArray(d, @"attachments")) {
		ITDAttachment *a = [ITDAttachment fromDict:ad];
		if (a) [atts addObject:a];
	}
	p.attachments = atts;
	p.likesCount = ITDInteger(d, @"likesCount");
	p.commentsCount = ITDInteger(d, @"commentsCount");
	p.repostsCount = ITDInteger(d, @"repostsCount");
	p.viewsCount = ITDInteger(d, @"viewsCount");
	p.isLiked = ITDBool(d, @"isLiked");
	p.isOwner = ITDBool(d, @"isOwner");
	p.isDeleted = ITDBool(d, @"isDeleted");
	p.isPinned = ITDBool(d, @"isPinned");
	p.dominantEmoji = ITDString(d, @"dominantEmoji");
	NSDictionary *orig = ITDDict(d, @"originalPost");
	if (orig) p.originalPost = [ITDPost fromDict:orig];
	return p;
}
@end

@implementation ITDUser
+ (instancetype)fromDict:(NSDictionary *)d {
	if (![d isKindOfClass:[NSDictionary class]]) return nil;
	ITDUser *u = [ITDUser new];
	u.uid = ITDString(d, @"id");
	u.username = ITDString(d, @"username");
	u.displayName = ITDString(d, @"displayName") ?: ITDString(d, @"display_name") ?: u.username;
	u.avatar = ITDString(d, @"avatar");
	u.clanAvatar = ITDString(d, @"clanAvatar") ?: ITDString(d, @"clan_avatar");
	u.bio = ITDString(d, @"bio");
	u.banner = ITDString(d, @"banner");
	id banner = d[@"banner"];
	if ([banner isKindOfClass:[NSDictionary class]]) u.banner = ITDString(banner, @"url");
	u.verified = ITDBool(d, @"verified") || ITDBool(d, @"isVerified");
	u.online = ITDBool(d, @"online");
	u.isFollowing = ITDBool(d, @"isFollowing");
	u.isFollowedBy = ITDBool(d, @"isFollowedBy");
	u.isBlockedByMe = ITDBool(d, @"isBlockedByMe");
	u.followersCount = ITDInteger(d, @"followersCount");
	u.followingCount = ITDInteger(d, @"followingCount");
	u.postsCount = ITDInteger(d, @"postsCount");
	u.createdAt = ITDString(d, @"createdAt");
	NSDictionary *lastSeen = ITDDict(d, @"lastSeen");
	u.lastSeenUnit = ITDString(lastSeen, @"unit");
	u.lastSeenValue = ITDInteger(lastSeen, @"value");
	NSDictionary *stats = ITDDict(d, @"stats");
	if (!u.followersCount) u.followersCount = ITDInteger(stats, @"followers");
	if (!u.followingCount) u.followingCount = ITDInteger(stats, @"following");
	u.pin = [ITDPin fromDict:ITDDict(d, @"pin")];
	NSDictionary *nick = ITDDict(d, @"activeNickname") ?: ITDDict(d, @"active_nickname");
	u.nickname = ITDString(nick, @"label");
	u.hasNuksta = ITDBool(d, @"hasNuksta") || ITDBool(d, @"has_itdplus");
	return u;
}
@end

@implementation ITDComment
+ (instancetype)fromDict:(NSDictionary *)d {
	if (![d isKindOfClass:[NSDictionary class]]) return nil;
	ITDComment *c = [ITDComment new];
	c.cid = ITDString(d, @"id");
	c.content = ITDString(d, @"content");
	c.createdAt = ITDString(d, @"createdAt");
	c.author = [ITDAuthor fromDict:ITDDict(d, @"author")];
	c.likesCount = ITDInteger(d, @"likesCount");
	c.isLiked = ITDBool(d, @"isLiked");
	NSMutableArray *atts = [NSMutableArray array];
	for (NSDictionary *ad in ITDArray(d, @"attachments")) {
		ITDAttachment *a = [ITDAttachment fromDict:ad];
		if (a) [atts addObject:a];
	}
	c.attachments = atts;
	c.repliesCount = ITDInteger(d, @"repliesCount");
	NSMutableArray *replies = [NSMutableArray array];
	for (NSDictionary *rd in ITDArray(d, @"replies")) {
		ITDComment *r = [ITDComment fromDict:rd];
		if (r) [replies addObject:r];
	}
	c.replies = replies;
	NSDictionary *replyTo = ITDDict(d, @"replyTo");
	c.replyToUsername = ITDString(replyTo, @"username");
	return c;
}
@end

@implementation ITDNotification
+ (instancetype)fromDict:(NSDictionary *)d {
	if (![d isKindOfClass:[NSDictionary class]]) return nil;
	ITDNotification *n = [ITDNotification new];
	n.nid = ITDString(d, @"id");
	n.type = ITDString(d, @"type");
	n.preview = ITDString(d, @"preview");
	n.createdAt = ITDString(d, @"createdAt");
	n.postId = ITDString(d, @"postId");
	n.actor = [ITDAuthor fromDict:ITDDict(d, @"actor")];
	n.read = ITDBool(d, @"read");
	return n;
}
@end

@implementation ITDChat
+ (instancetype)fromDict:(NSDictionary *)d {
	if (![d isKindOfClass:[NSDictionary class]]) return nil;
	ITDChat *c = [ITDChat new];
	c.chatId = ITDString(d, @"chat_id");
	c.title = ITDString(d, @"title");
	c.avatar = ITDString(d, @"avatar");
	c.otherUserId = ITDString(d, @"other_user_id");
	c.unreadCount = ITDInteger(d, @"unread_count");
	c.isPinned = ITDBool(d, @"is_pinned");
	c.isMuted = ITDBool(d, @"is_muted");
	NSDictionary *lm = ITDDict(d, @"last_message");
	if (lm) {
		c.lastText = ITDString(lm, @"text");
		c.lastAt = ITDString(lm, @"at");
		c.lastSenderId = ITDString(lm, @"sender_id");
		if (!c.lastText.length) {
			NSString *kind = ITDString(lm, @"attachment_kind");
			if (kind.length) c.lastText = [NSString stringWithFormat:@"[%@]", kind];
		}
	}
	if (!c.title.length) c.title = c.otherUserId ? @"Диалог" : @"Чат";
	return c;
}
@end

@implementation ITDMessage
+ (instancetype)fromDict:(NSDictionary *)d {
	if (![d isKindOfClass:[NSDictionary class]]) return nil;
	ITDMessage *m = [ITDMessage new];
	m.messageId = ITDString(d, @"message_id");
	m.senderId = ITDString(d, @"sender_id");
	m.text = ITDString(d, @"text");
	m.createdAt = ITDString(d, @"created_at");
	m.localState = ITDString(d, @"_local_state");
	return m;
}
@end

@implementation ITDHashtag
+ (instancetype)fromDict:(NSDictionary *)d {
	if (![d isKindOfClass:[NSDictionary class]]) return nil;
	ITDHashtag *h = [ITDHashtag new];
	h.name = ITDString(d, @"name");
	h.postsCount = ITDInteger(d, @"postsCount");
	return h;
}
@end

@implementation ITDClan
+ (instancetype)fromDict:(NSDictionary *)d {
	if (![d isKindOfClass:[NSDictionary class]]) return nil;
	ITDClan *c = [ITDClan new];
	c.avatar = ITDString(d, @"avatar") ?: ITDString(d, @"clanAvatar");
	c.memberCount = ITDInteger(d, @"memberCount");
	return c;
}
@end