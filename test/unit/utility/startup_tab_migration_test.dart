import 'package:ctrim_app/utility/app_shared_preferences.dart';
import 'package:ctrim_app/utility/startup_tab_migration.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('old Personal and Donations indices move after Devotionals', () {
    expect(StartupTabMigration.migrate(stored: 0, schema: 1), 0);
    expect(StartupTabMigration.migrate(stored: 2, schema: 1), 2);
    expect(StartupTabMigration.migrate(stored: 3, schema: 1), 4);
    expect(StartupTabMigration.migrate(stored: 4, schema: 1), 5);
    expect(StartupTabMigration.migrate(stored: 3, schema: 2), 3);
  });

  test('stored startup tab migrates once', () async {
    SharedPreferences.setMockInitialValues({'preferredStartupTab': 3});
    final prefs = AppSharedPreferences(
      preferences: await SharedPreferences.getInstance(),
    );
    expect(prefs.preferredStartupTab, 4);
    expect(prefs.preferredStartupTab, 4);
  });
}
