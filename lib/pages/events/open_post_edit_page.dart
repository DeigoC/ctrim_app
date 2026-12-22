import 'package:flutter/material.dart';

import '../../models/event/event_head.dart';
import '../../src/localization/app_localizations.dart';
import '../../widgets/common/permalink_role_gate.dart';
import 'open_post_page.dart';

/// Signed-in gate for `/post/:id/edit`, then the same post load as
/// [OpenPostPage]. Author / contributor is checked after the post loads.
class OpenPostEditPage extends StatelessWidget {
  const OpenPostEditPage({
    super.key,
    required this.postId,
    this.initialHead,
  });

  final String postId;
  final EventHead? initialHead;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PermalinkRoleGate(
      pageTitle: l10n.editPostPageTitle,
      allow: (_) => true,
      deniedMessage: l10n.permalinkEditPostDenied,
      builder: (_) => OpenPostPage(
        postId: postId,
        initialHead: initialHead,
        forEdit: true,
      ),
    );
  }
}
