import 'package:flutter/material.dart';

import '../../models/user_tag.dart';
import '../../pages/events/select_catalog_items_page.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/catalog/catalog_picker_helpers.dart';
import '../../utility/catalog/user_tag_helpers.dart';
import 'catalog_picker_card.dart';
import 'user_tag_chip.dart';

class UserTagPicker extends StatelessWidget {
  const UserTagPicker({
    super.key,
    required this.allTags,
    required this.selectedTagIDs,
    required this.onChanged,
    this.hint,
  });

  final List<UserTag> allTags;
  final Set<String> selectedTagIDs;
  final void Function(Set<String> selected) onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final activeTags = allTags.where((tag) => tag.isActive).toList();
    final selectedTags = UserTagHelpers.resolveTags(
      tagIDs: selectedTagIDs.toList(),
      allTags: allTags,
      activeOnly: false,
    );

    return CatalogPickerCard(
      title: l10n.userTagsAssignLabel,
      hint: hint,
      hasAvailableItems: activeTags.isNotEmpty,
      noneAvailableMessage: l10n.userTagsNoneAvailable,
      noneSelectedMessage: l10n.userTagsNoneSelected,
      selectedPreview:
          selectedTags.isEmpty ? null : UserTagChipRow(tags: selectedTags),
      onManage: () => _openPicker(context, l10n),
      manageLabel: l10n.userTagsManage,
      manageIcon: Icons.workspace_premium_outlined,
    );
  }

  Future<void> _openPicker(BuildContext context, AppLocalizations l10n) async {
    final result = await SelectCatalogItemsPage.open(
      context: context,
      page: SelectCatalogItemsPage(
        title: l10n.userTagsSelectTitle,
        searchHint: l10n.userTagsSearchHint,
        emptyMessage: l10n.userTagsNoneAvailable,
        noResultsMessage: l10n.selectCatalogNoResults,
        allEntries: CatalogPickerHelpers.fromUserTags(allTags),
        selectedIds: selectedTagIDs,
      ),
    );
    if (result != null) {
      onChanged(result);
    }
  }
}
