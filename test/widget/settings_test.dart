import 'package:easynotes_clone/core/database/models.dart';
import 'package:easynotes_clone/features/home/home_providers.dart';
import 'package:easynotes_clone/features/settings/settings_screen.dart';
import 'package:easynotes_clone/features/settings/theme_mode_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

class _FakeThemeModeController extends ThemeModeController {
  @override
  Future<ThemeMode> build() async => ThemeMode.system;

  @override
  Future<void> setMode(ThemeMode mode) async {
    state = AsyncData<ThemeMode>(mode);
  }
}

void main() {
  List<Override> overrides() {
    return <Override>[
      themeModeControllerProvider.overrideWith(_FakeThemeModeController.new),
      homeCategoriesProvider.overrideWith(
        (ref) async => const <Category>[
          Category(
            id: 1,
            uuid: 'category-1',
            name: 'Personal',
            colorHex: '#149EFE',
            sortOrder: 0,
            noteCount: 2,
          ),
        ],
      ),
      homeTagsProvider.overrideWith(
        (ref) async => const <Tag>[
          Tag(
            id: 1,
            uuid: 'tag-1',
            name: 'ideas',
            colorHex: '#7E51F4',
            noteCount: 1,
          ),
        ],
      ),
    ];
  }

  testWidgets('settings hub renders groups and filters through search', (
    WidgetTester tester,
  ) async {
    setSurface(tester, const Size(412, 2400));
    await tester.pumpWidget(
      wrapScreen(const SettingsScreen(), overrides: overrides()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Search settings'), findsOneWidget);
    expect(find.text('APPEARANCE'), findsOneWidget);
    expect(find.text('ORGANIZE'), findsOneWidget);
    expect(find.text('SECURITY AND PRIVACY'), findsOneWidget);
    expect(find.text('DATA'), findsOneWidget);
    expect(find.text('SUPPORT'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'backup');
    await tester.pumpAndSettle();

    expect(find.text('Backup and restore'), findsOneWidget);
    expect(find.text('APPEARANCE'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzzz-no-match');
    await tester.pumpAndSettle();

    expect(find.text('No matching settings'), findsOneWidget);
  });

  testWidgets('settings search finds theme and notification entries', (
    WidgetTester tester,
  ) async {
    setSurface(tester, const Size(412, 915));
    await tester.pumpWidget(
      wrapScreen(const SettingsScreen(), overrides: overrides()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'theme');
    await tester.pumpAndSettle();
    expect(find.text('Theme'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'notification');
    await tester.pumpAndSettle();
    expect(find.text('Notifications and permissions'), findsOneWidget);
  });
}
