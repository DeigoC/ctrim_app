/// Migrates stored `preferredStartupTab` indices when a shell tab is inserted.
class StartupTabMigration {
  StartupTabMigration._();

  /// Schema after Devotionals was inserted before Personal.
  static const int schemaWithDevotionals = 2;

  /// Old Personal was 3 and Donations was 4. Those become 4 and 5.
  static int migrate({
    required int stored,
    required int schema,
  }) {
    if (schema >= schemaWithDevotionals) return stored;
    if (stored == 3) return 4;
    if (stored == 4) return 5;
    return stored;
  }
}
