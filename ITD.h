#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class ITDPin;

// =====================================================================
//  Помощники разбора JSON
// =====================================================================
static inline NSString *ITDString(NSDictionary *d, NSString *k) {
	id v = d[k];
	if ([v isKindOfClass:[NSString class]]) return v;
	if ([v isKindOfClass:[NSNumber class]]) return [v stringValue];
	return nil;
}
static inline NSInteger ITDInteger(NSDictionary *d, NSString *k) {
	id v = d[k];
	if ([v isKindOfClass:[NSNumber class]]) return [v integerValue];
	if ([v isKindOfClass:[NSString class]]) return [v integerValue];
	return 0;
}
static inline BOOL ITDBool(NSDictionary *d, NSString *k) {
	id v = d[k];
	if ([v isKindOfClass:[NSNumber class]]) return [v boolValue];
	if ([v isKindOfClass:[NSString class]]) return [v boolValue];
	return NO;
}
static inline NSArray *ITDArray(NSDictionary *d, NSString *k) {
	id v = d[k];
	return [v isKindOfClass:[NSArray class]] ? v : nil;
}
static inline NSDictionary *ITDDict(NSDictionary *d, NSString *k) {
	id v = d[k];
	return [v isKindOfClass:[NSDictionary class]] ? v : nil;
}

// Приводит avatar/attachment к абсолютному URL. Если это не URL — nil (эмодзи/инициалы).
FOUNDATION_EXPORT NSString *ITDURLString(NSString *raw);
// Приводит баннер/вложение к абсолютному URL (добавляет хост, если путь относительный).
FOUNDATION_EXPORT NSString *ITDMediaURLString(NSString *raw);
// URL картинки pin по slug/url.
FOUNDATION_EXPORT NSString *ITDPinURL(ITDPin *pin);
// Относительное время из ISO-строки («5 мин», «2 ч», «12 дек»).
FOUNDATION_EXPORT NSString *ITDTimeAgo(NSString *iso);
// Компактное число: 367, 2.6K, 24.0K, 1.2M.
FOUNDATION_EXPORT NSString *ITDCompactCount(NSInteger n);
// Декодирование WebP (libwebp) в UIImage.
FOUNDATION_EXPORT UIImage *ITDDecodeWebPData(NSData *data);
// «в сети» / «Был(а) 5 минут назад».
FOUNDATION_EXPORT NSString *ITDLastSeenText(NSString *unit, NSInteger value, BOOL online);
// «Регистрация: декабрь 2025 г.»
FOUNDATION_EXPORT NSString *ITDRegistrationDate(NSString *iso);
// Уведомление о разлогине (истёк токен / выход).
FOUNDATION_EXPORT NSNotificationName const ITDLoggedOutNotification;

// =====================================================================
//  Тема и иконки (iOS 12)
// =====================================================================
@interface ITDTheme : NSObject
+ (UIColor *)tint;
+ (BOOL)isDark;
+ (void)setDark:(BOOL)dark;
+ (UIColor *)background;
+ (UIColor *)barBackground;
+ (UIColor *)fieldBackground;
+ (UIColor *)inputBarBackground;
+ (UIColor *)bubbleIncoming;
+ (UIColor *)groupedBackground;
+ (UIColor *)separator;
+ (UIColor *)primaryText;
+ (UIColor *)secondaryText;
+ (UIColor *)tertiaryText;
+ (UIFont *)navFont;
+ (UIFont *)titleFont;
+ (UIFont *)bodyFont;
+ (UIFont *)captionFont;
+ (UIImage *)iconNamed:(NSString *)name size:(CGFloat)size;
+ (UIImage *)verifiedBadge;
+ (UIImage *)pinImageForPin:(nullable ITDPin *)pin;
+ (void)styleNavigationBar:(UINavigationBar *)bar;
+ (void)styleTableView:(UITableView *)tv;
@end

// Лейбл с «нукста»-именем: сине-голубой градиент + свечение.
@interface ITDGradientLabel : UILabel
@property (nonatomic, assign) BOOL nuksta;
@end

// =====================================================================
//  Модели
// =====================================================================
@interface ITDPin : NSObject
@property (nonatomic, copy) NSString *slug;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *url;
+ (instancetype)fromDict:(NSDictionary *)d;
@end

@interface ITDAuthor : NSObject
@property (nonatomic, copy) NSString *uid;
@property (nonatomic, copy) NSString *username;
@property (nonatomic, copy) NSString *displayName;
@property (nonatomic, copy) NSString *avatar;
@property (nonatomic, copy) NSString *clanAvatar;
@property (nonatomic, assign) BOOL verified;
@property (nonatomic, assign) BOOL online;
@property (nonatomic, assign) BOOL isFollowing;
@property (nonatomic, assign) BOOL hasNuksta;
@property (nonatomic, strong, nullable) ITDPin *pin;
@property (nonatomic, copy, nullable) NSString *nickname;
+ (instancetype)fromDict:(NSDictionary *)d;
@end

@interface ITDAttachment : NSObject
@property (nonatomic, copy) NSString *type;
@property (nonatomic, copy) NSString *url;
@property (nonatomic, copy, nullable) NSString *mimeType;
@property (nonatomic, copy, nullable) NSString *filename;
@property (nonatomic, assign) NSInteger width;
@property (nonatomic, assign) NSInteger height;
+ (instancetype)fromDict:(NSDictionary *)d;
@end

@interface ITDPost : NSObject
@property (nonatomic, copy) NSString *postId;
@property (nonatomic, copy) NSString *content;
@property (nonatomic, copy) NSString *createdAt;
@property (nonatomic, strong) ITDAuthor *author;
@property (nonatomic, strong) NSArray<ITDAttachment *> *attachments;
@property (nonatomic, assign) NSInteger likesCount;
@property (nonatomic, assign) NSInteger commentsCount;
@property (nonatomic, assign) NSInteger repostsCount;
@property (nonatomic, assign) NSInteger viewsCount;
@property (nonatomic, assign) BOOL isLiked;
@property (nonatomic, assign) BOOL isOwner;
@property (nonatomic, assign) BOOL isDeleted;
@property (nonatomic, assign) BOOL isPinned;
@property (nonatomic, copy, nullable) NSString *dominantEmoji;
@property (nonatomic, strong, nullable) ITDPost *originalPost;
+ (instancetype)fromDict:(NSDictionary *)d;
@end

@interface ITDUser : NSObject
@property (nonatomic, copy) NSString *uid;
@property (nonatomic, copy) NSString *username;
@property (nonatomic, copy) NSString *displayName;
@property (nonatomic, copy) NSString *avatar;
@property (nonatomic, copy) NSString *clanAvatar;
@property (nonatomic, copy) NSString *bio;
@property (nonatomic, copy) NSString *banner;
@property (nonatomic, assign) BOOL verified;
@property (nonatomic, assign) BOOL online;
@property (nonatomic, assign) BOOL isFollowing;
@property (nonatomic, assign) BOOL isFollowedBy;
@property (nonatomic, assign) BOOL isBlockedByMe;
@property (nonatomic, assign) NSInteger followersCount;
@property (nonatomic, assign) NSInteger followingCount;
@property (nonatomic, assign) NSInteger postsCount;
@property (nonatomic, copy, nullable) NSString *createdAt;
@property (nonatomic, copy, nullable) NSString *lastSeenUnit;
@property (nonatomic, assign) NSInteger lastSeenValue;
@property (nonatomic, strong, nullable) ITDPin *pin;
@property (nonatomic, copy, nullable) NSString *nickname;
@property (nonatomic, assign) BOOL hasNuksta;
+ (instancetype)fromDict:(NSDictionary *)d;
@end

@interface ITDComment : NSObject
@property (nonatomic, copy) NSString *cid;
@property (nonatomic, copy) NSString *content;
@property (nonatomic, copy) NSString *createdAt;
@property (nonatomic, strong) ITDAuthor *author;
@property (nonatomic, assign) NSInteger likesCount;
@property (nonatomic, assign) BOOL isLiked;
@property (nonatomic, strong) NSArray<ITDAttachment *> *attachments;
@property (nonatomic, assign) NSInteger repliesCount;
@property (nonatomic, strong) NSMutableArray<ITDComment *> *replies;
@property (nonatomic, copy, nullable) NSString *replyToUsername;
+ (instancetype)fromDict:(NSDictionary *)d;
@end

@interface ITDNotification : NSObject
@property (nonatomic, copy) NSString *nid;
@property (nonatomic, copy) NSString *type;
@property (nonatomic, copy) NSString *preview;
@property (nonatomic, copy) NSString *createdAt;
@property (nonatomic, copy) NSString *postId;
@property (nonatomic, strong) ITDAuthor *actor;
@property (nonatomic, assign) BOOL read;
+ (instancetype)fromDict:(NSDictionary *)d;
@end

@interface ITDChat : NSObject
@property (nonatomic, copy) NSString *chatId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *avatar;
@property (nonatomic, copy) NSString *otherUserId;
@property (nonatomic, copy) NSString *lastText;
@property (nonatomic, copy) NSString *lastAt;
@property (nonatomic, copy) NSString *lastSenderId;
@property (nonatomic, assign) NSInteger unreadCount;
@property (nonatomic, assign) BOOL isPinned;
@property (nonatomic, assign) BOOL isMuted;
+ (instancetype)fromDict:(NSDictionary *)d;
@end

@interface ITDMessage : NSObject
@property (nonatomic, copy) NSString *messageId;
@property (nonatomic, copy) NSString *senderId;
@property (nonatomic, copy) NSString *text;
@property (nonatomic, copy) NSString *createdAt;
@property (nonatomic, copy, nullable) NSString *localState;
+ (instancetype)fromDict:(NSDictionary *)d;
@end

@interface ITDHashtag : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) NSInteger postsCount;
+ (instancetype)fromDict:(NSDictionary *)d;
@end

@interface ITDClan : NSObject
@property (nonatomic, copy, nullable) NSString *avatar;
@property (nonatomic, assign) NSInteger memberCount;
+ (instancetype)fromDict:(NSDictionary *)d;
@end

// =====================================================================
//  Сеть / сессия
// =====================================================================
typedef void (^ITDJSONBlock)(id _Nullable json, NSInteger status, NSError * _Nullable error);

@interface ITDClient : NSObject
@property (nonatomic, copy) NSString *accessToken;
@property (nonatomic, copy) NSString *refreshToken;
@property (nonatomic, strong, nullable) ITDUser *currentUser;

+ (instancetype)shared;

- (BOOL)isLoggedIn;
- (void)logout;
- (void)saveSession;

- (void)signInWithEmail:(NSString *)email
			   password:(NSString *)password
			  turnstile:(NSString *)turnstile
			 completion:(void (^)(BOOL ok, NSString *message))completion;
- (void)signInWithRefreshToken:(NSString *)token
					completion:(void (^)(BOOL ok, NSString *message))completion;
- (void)applySessionTokens:(NSString *)accessToken
			  refreshToken:(nullable NSString *)refreshToken
				completion:(void (^)(BOOL ok, NSString *message))completion;

- (void)loadOwnProfile:(void (^)(ITDUser * _Nullable user, NSError * _Nullable error))completion;
- (void)loadUser:(NSString *)username completion:(void (^)(ITDUser * _Nullable user, NSError * _Nullable error))completion;
- (void)loadFollowersForUser:(NSString *)userId page:(NSInteger)page
				  completion:(void (^)(NSArray<ITDAuthor *> *users, BOOL hasMore, NSError * _Nullable error))completion;
- (void)loadFollowingForUser:(NSString *)userId page:(NSInteger)page
				  completion:(void (^)(NSArray<ITDAuthor *> *users, BOOL hasMore, NSError * _Nullable error))completion;
- (void)followUser:(NSString *)uid follow:(BOOL)follow completion:(void (^)(BOOL ok))completion;

- (void)loadFeedTab:(NSString *)tab
			 cursor:(nullable NSString *)cursor
		 completion:(void (^)(NSArray<ITDPost *> *posts, NSString * _Nullable nextCursor, NSError * _Nullable error))completion;
- (void)loadUserPosts:(NSString *)username
			   cursor:(nullable NSString *)cursor
		   completion:(void (^)(NSArray<ITDPost *> *posts, NSString * _Nullable nextCursor, NSError * _Nullable error))completion;
- (void)loadUserLikedPosts:(NSString *)username
					cursor:(nullable NSString *)cursor
				completion:(void (^)(NSArray<ITDPost *> *posts, NSString * _Nullable nextCursor, NSError * _Nullable error))completion;
- (void)createPostWithContent:(NSString *)content
			  wallRecipientId:(nullable NSString *)wallRecipientId
				   completion:(void (^)(BOOL ok))completion;
- (void)loadHashtagPosts:(NSString *)tag
				  cursor:(nullable NSString *)cursor
			  completion:(void (^)(NSArray<ITDPost *> *posts, NSString * _Nullable nextCursor, NSError * _Nullable error))completion;

- (void)toggleLikePost:(NSString *)postId liked:(BOOL)liked
			completion:(void (^)(BOOL ok, BOOL liked, NSInteger count))completion;
- (void)loadCommentsForPost:(NSString *)postId
					   sort:(NSString *)sort
					 cursor:(nullable NSString *)cursor
				 completion:(void (^)(NSArray<ITDComment *> *comments, NSString * _Nullable nextCursor, NSError * _Nullable error))completion;
- (void)addComment:(NSString *)text toPost:(NSString *)postId
		completion:(void (^)(BOOL ok))completion;
- (void)likeComment:(NSString *)commentId liked:(BOOL)liked
		 completion:(void (^)(BOOL ok, BOOL liked, NSInteger count))completion;
- (void)loadRepliesForComment:(NSString *)commentId
				   completion:(void (^)(NSArray<ITDComment *> *replies, NSError * _Nullable error))completion;
- (void)addReply:(NSString *)text toComment:(NSString *)commentId
	 replyToUserId:(nullable NSString *)userId
	  completion:(void (^)(BOOL ok))completion;
- (void)deleteComment:(NSString *)commentId completion:(void (^)(BOOL ok))completion;
- (void)reportComment:(NSString *)commentId completion:(void (^)(BOOL ok))completion;
- (void)viewPost:(NSString *)postId;

- (void)search:(NSString *)query
	completion:(void (^)(NSArray<ITDAuthor *> *users, NSArray<ITDHashtag *> *hashtags, NSError * _Nullable error))completion;
- (void)loadTrendingHashtags:(void (^)(NSArray<ITDHashtag *> *tags, NSError * _Nullable error))completion;
- (void)loadTopClans:(void (^)(NSArray<ITDClan *> *clans, NSError * _Nullable error))completion;

- (void)loadNotifications:(void (^)(NSArray<ITDNotification *> *items, NSError * _Nullable error))completion;
- (void)markNotificationsRead;

- (void)loadChats:(void (^)(NSArray<ITDChat *> *chats, NSError * _Nullable error))completion;
- (void)loadMessagesForChat:(NSString *)chatId
					  before:(nullable NSString *)before
				  completion:(void (^)(NSArray<ITDMessage *> *messages, NSString * _Nullable nextBefore, NSError * _Nullable error))completion;
- (void)sendMessage:(NSString *)text toChat:(NSString *)chatId
		 completion:(void (^)(BOOL ok, ITDMessage * _Nullable message))completion;
- (void)markChatRead:(NSString *)chatId messageId:(NSString *)messageId;

@end

// =====================================================================
//  Загрузка картинок и аватар
// =====================================================================
@interface ITDImageLoader : NSObject
+ (void)loadURL:(NSString *)url into:(UIImageView *)imageView;
+ (void)loadURL:(NSString *)url completion:(void (^)(UIImage * _Nullable image))completion;
@end

@interface ITDAudioPlayer : NSObject
+ (void)toggleURL:(NSString *)url button:(UIButton *)button;
@end

@interface ITDAvatarView : UIView
@property (nonatomic, strong, readonly) UIImageView *imageView;
@property (nonatomic, strong, readonly) UILabel *label;
- (void)setAvatar:(nullable NSString *)avatar name:(nullable NSString *)name;
@end

// =====================================================================
//  Ячейка поста
// =====================================================================
@class ITDPostCell;

@interface ITDPostCell : UITableViewCell
@property (nonatomic, copy, nullable) void (^onLike)(ITDPost *post);
@property (nonatomic, copy, nullable) void (^onComment)(ITDPost *post);
@property (nonatomic, copy, nullable) void (^onAuthor)(ITDAuthor *author);
@property (nonatomic, copy, nullable) void (^onImage)(NSString *url);
- (void)configureWithPost:(ITDPost *)post;
@end

// =====================================================================
//  Экраны
// =====================================================================
@interface LoginViewController : UIViewController
@end

@interface MainTabBarController : UITabBarController
@end

@interface FeedViewController : UIViewController
@end

@interface PostDetailViewController : UIViewController
@property (nonatomic, strong) ITDPost *post;
@end

@interface SearchViewController : UIViewController
@end

@interface HashtagViewController : UIViewController
@property (nonatomic, copy) NSString *tag;
@end

@interface NotificationsViewController : UIViewController
@end

@interface ChatsViewController : UIViewController
@end

@interface ChatViewController : UIViewController
@property (nonatomic, strong) ITDChat *chat;
@end

@interface ProfileViewController : UIViewController
@property (nonatomic, copy, nullable) NSString *username; // nil = мой профиль
@end

// Полноэкранный просмотр картинки с зумом и сохранением в Фото.
@interface ITDImageViewController : UIViewController
- (instancetype)initWithURL:(NSString *)url;
@end

@interface SettingsViewController : UIViewController
@end

// Логин через сайт (капча в нативном web-вью, токены забираются после входа).
@interface ITDWebLoginViewController : UIViewController
@property (nonatomic, copy, nullable) void (^onSuccess)(NSString *accessToken, NSString *refreshToken);
@end

typedef NS_ENUM(NSInteger, ITDUserListMode) {
	ITDUserListModeFollowers,
	ITDUserListModeFollowing
};

// Список подписчиков / подписок пользователя.
@interface UserListViewController : UIViewController
@property (nonatomic, assign) ITDUserListMode mode;
@property (nonatomic, strong, nullable) ITDUser *user;
@end

// Создание записи (в т.ч. на стене другого пользователя).
@interface CreatePostViewController : UIViewController
@property (nonatomic, copy, nullable) NSString *wallRecipientId;
@property (nonatomic, copy, nullable) void (^onPosted)(void);
@end

NS_ASSUME_NONNULL_END