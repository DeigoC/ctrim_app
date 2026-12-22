import '../models/cell_group.dart';
import '../models/event/event_head.dart';
import '../models/post_template.dart';
import 'blank_post_template.dart';

/// Why `/posts/new` cannot start a draft.
enum CreatePostTemplateIssue {
  missingTemplateId,
  templateMissing,
  cellGroupMissing,
  parentMissing,
}

/// Result of resolving a template create permalink and its optional seeds.
class CreatePostTemplateResolve {
  const CreatePostTemplateResolve.ok({
    required this.template,
    required this.parentId,
    required this.extraCellGroupIDs,
  }) : issue = null;

  const CreatePostTemplateResolve.failed(this.issue)
      : template = null,
        parentId = null,
        extraCellGroupIDs = const [];

  final PostTemplate? template;
  final String? parentId;
  final List<String> extraCellGroupIDs;
  final CreatePostTemplateIssue? issue;

  bool get ok => issue == null && template != null;
}

/// Resolves `template`, optional `cellGroup`, and optional `parent` for
/// `/posts/new`. Unknown seeds fail closed the same way a missing template
/// does. Fetchers are injected so tests do not need Firebase.
class CreatePostPermalinkResolve {
  CreatePostPermalinkResolve._();

  static String? emptyToNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  static Future<CreatePostTemplateResolve> resolveTemplate({
    required String? templateId,
    required String? cellGroupId,
    required String? parentId,
    required Future<PostTemplate?> Function(String id) fetchTemplate,
    required CellGroup? Function(String id) catalogGroup,
    required Future<CellGroup?> Function(String id) fetchGroup,
    required EventHead? Function(String id) sessionHead,
    required Future<EventHead?> Function(String id) fetchHead,
  }) async {
    final id = emptyToNull(templateId);
    if (id == null) {
      return const CreatePostTemplateResolve.failed(
        CreatePostTemplateIssue.missingTemplateId,
      );
    }

    final template = id == BlankPostTemplate.id
        ? BlankPostTemplate.create()
        : await fetchTemplate(id);
    if (template == null) {
      return const CreatePostTemplateResolve.failed(
        CreatePostTemplateIssue.templateMissing,
      );
    }

    final extraGroups = <String>[];
    final groupId = emptyToNull(cellGroupId);
    if (groupId != null) {
      final group = catalogGroup(groupId) ?? await fetchGroup(groupId);
      if (group == null) {
        return const CreatePostTemplateResolve.failed(
          CreatePostTemplateIssue.cellGroupMissing,
        );
      }
      extraGroups.add(group.id);
    }

    final resolvedParentId = emptyToNull(parentId);
    if (resolvedParentId != null) {
      final head =
          sessionHead(resolvedParentId) ?? await fetchHead(resolvedParentId);
      if (head == null) {
        return const CreatePostTemplateResolve.failed(
          CreatePostTemplateIssue.parentMissing,
        );
      }
    }

    return CreatePostTemplateResolve.ok(
      template: template,
      parentId: resolvedParentId,
      extraCellGroupIDs: extraGroups,
    );
  }
}
