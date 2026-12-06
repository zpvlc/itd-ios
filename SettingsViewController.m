#import "ITD.h"
#import "AppDelegate.h"

@interface SettingsViewController () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@end

@implementation SettingsViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = @"Настройки";

	self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleGrouped];
	self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.tableView.dataSource = self;
	self.tableView.delegate = self;
	self.tableView.backgroundColor = [ITDTheme groupedBackground];
	self.tableView.separatorColor = [ITDTheme separator];
	self.view.backgroundColor = [ITDTheme groupedBackground];
	[self.view addSubview:self.tableView];
}

#pragma mark - UITableView

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 3; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if (section == 0) return 1;
	if (section == 1) return 2;
	return 2;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	if (section == 0) return @"Оформление";
	if (section == 1) return @"Аккаунт";
	return @"О приложении";
}

- (UITableViewCell *)cellForTable:(UITableView *)tableView {
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cell"];
	if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"cell"];
	cell.backgroundColor = [ITDTheme background];
	cell.textLabel.textColor = [ITDTheme primaryText];
	cell.textLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightRegular];
	cell.detailTextLabel.textColor = [ITDTheme secondaryText];
	cell.selectionStyle = UITableViewCellSelectionStyleNone;
	return cell;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	UITableViewCell *cell = [self cellForTable:tableView];

	if (indexPath.section == 0) {
		cell.textLabel.text = @"Тёмная тема";
		UISwitch *sw = [[UISwitch alloc] init];
		sw.on = [ITDTheme isDark];
		sw.onTintColor = [ITDTheme tint];
		[sw addTarget:self action:@selector(themeSwitched:) forControlEvents:UIControlEventValueChanged];
		cell.accessoryView = sw;
		return cell;
	}

	if (indexPath.section == 1) {
		if (indexPath.row == 0) {
			cell.textLabel.text = @"Скопировать refresh-токен";
			cell.selectionStyle = UITableViewCellSelectionStyleDefault;
			return cell;
		}
		cell.textLabel.text = @"Выйти из аккаунта";
		cell.textLabel.textColor = [UIColor colorWithRed:0.90 green:0.25 blue:0.25 alpha:1.0];
		cell.selectionStyle = UITableViewCellSelectionStyleDefault;
		return cell;
	}

	if (indexPath.row == 0) {
		cell.textLabel.text = @"Версия";
		NSString *ver = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"0.1.0";
		NSString *build = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleVersion"] ?: @"";
		cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ (%@)", ver, build];
		return cell;
	}
	cell.textLabel.text = @"Клиент итд.com для iOS";
	cell.textLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
	cell.textLabel.textColor = [ITDTheme secondaryText];
	return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	if (indexPath.section == 1 && indexPath.row == 0) {
		NSString *token = [ITDClient shared].refreshToken;
		if (!token.length) {
			UIAlertController *a = [UIAlertController alertControllerWithTitle:nil message:@"Нет сохранённого refresh-токена" preferredStyle:UIAlertControllerStyleAlert];
			[a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
			[self presentViewController:a animated:YES completion:nil];
			return;
		}
		[UIPasteboard generalPasteboard].string = token;
		UIAlertController *a = [UIAlertController alertControllerWithTitle:nil message:@"Refresh-токен скопирован" preferredStyle:UIAlertControllerStyleAlert];
		[a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
		[self presentViewController:a animated:YES completion:nil];
		return;
	}
	if (indexPath.section == 1 && indexPath.row == 1) {
		UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Выйти из аккаунта?"
																  message:nil
														   preferredStyle:UIAlertControllerStyleActionSheet];
		[a addAction:[UIAlertAction actionWithTitle:@"Выйти" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
			[[ITDClient shared] logout];
		}]];
		[a addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
		[a.popoverPresentationController setSourceView:tableView];
		a.popoverPresentationController.sourceRect = [tableView rectForRowAtIndexPath:indexPath];
		[self presentViewController:a animated:YES completion:nil];
	}
}

- (void)themeSwitched:(UISwitch *)sender {
	[ITDTheme setDark:sender.isOn];
	AppDelegate *app = (AppDelegate *)[UIApplication sharedApplication].delegate;
	app.window.backgroundColor = [ITDTheme background];
	[app showMain];
}

@end