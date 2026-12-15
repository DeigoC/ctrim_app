/// Pure rules for season-programme attach and container templates.
///
/// The admin pages load posts and call these checks before writing. Attaching
/// never reparents a post and never rewrites its dated children.
class SeasonProgrammeWiring {
  /// Line override, then the post tag's default, then no template (tag shell).
  static String? resolveContainerTemplateId({
    String? lineOverride,
    String? tagDefault,
  }) {
    final line = lineOverride?.trim() ?? '';
    if (line.isNotEmpty) return line;
    final tag = tagDefault?.trim() ?? '';
    if (tag.isNotEmpty) return tag;
    return null;
  }

  /// Prefer the template title. Fall back to the post tag name.
  static String containerTitle({
    required String tagName,
    String? templateTitle,
  }) {
    final title = templateTitle?.trim() ?? '';
    if (title.isNotEmpty) return title;
    final tag = tagName.trim();
    return tag.isEmpty ? 'Service' : tag;
  }

  /// Container template location, then the day template, then the location name.
  static String containerLocation({
    String? containerLocation,
    String? dayLocation,
    required String fallback,
  }) {
    final fromContainer = containerLocation?.trim() ?? '';
    if (fromContainer.isNotEmpty) return fromContainer;
    final fromDay = dayLocation?.trim() ?? '';
    if (fromDay.isNotEmpty) return fromDay;
    return fallback.trim();
  }

  /// The line's tag stays on the container, ahead of any template tags.
  static List<String> containerTagIds({
    required List<String> templateTagIds,
    required String lineTagId,
  }) {
    final ids = <String>[];
    final line = lineTagId.trim();
    if (line.isNotEmpty) ids.add(line);
    for (final raw in templateTagIds) {
      final id = raw.trim();
      if (id.isEmpty || ids.contains(id)) continue;
      ids.add(id);
    }
    return ids;
  }

  /// A post can be offered in an attach list when it is an undated period parent.
  static bool canListForAttach({
    required bool isPeriodParent,
    required bool hasEventDate,
  }) {
    return isPeriodParent && !hasEventDate;
  }

  /// Null when [parentId] is the required parent and the post is an undated
  /// period parent. A mismatch is refused so the admin fixes Related first.
  static SeasonAttachRefusal? refusal({
    required bool isPeriodParent,
    required bool hasEventDate,
    required String? parentId,
    required String requiredParentId,
  }) {
    if (hasEventDate) return SeasonAttachRefusal.dated;
    if (!isPeriodParent) return SeasonAttachRefusal.notPeriodParent;
    final requiredParent = requiredParentId.trim();
    final parent = parentId?.trim() ?? '';
    if (requiredParent.isEmpty || parent != requiredParent) {
      return SeasonAttachRefusal.wrongParent;
    }
    return null;
  }

  /// Keeps a title the admin typed. An empty title, or one that still matches
  /// the previous automatic title, follows the attached post.
  ///
  /// Keep / Attach saves must write this title through to the season post so
  /// a later denorm refresh does not wipe it.
  static String titleAfterAttach({
    required String typedTitle,
    required String postTitle,
    required String? previousAutoTitle,
  }) {
    final typed = typedTitle.trim();
    final post = postTitle.trim();
    final previous = previousAutoTitle?.trim() ?? '';
    if (typed.isEmpty || (previous.isNotEmpty && typed == previous)) {
      return post;
    }
    return typed;
  }

  /// Registry [Title] is a denorm of the linked season post. When that post is
  /// renamed outside Season programmes, return the post title so the registry
  /// can catch up. Null when already in sync or the post title is empty.
  static String? titleDenormIfStale({
    required String registryTitle,
    required String postTitle,
  }) {
    final registry = registryTitle.trim();
    final post = postTitle.trim();
    if (post.isEmpty || registry == post) return null;
    return post;
  }

  /// Title to push onto the linked season post when Keep / Attach saves.
  /// Null when the post already matches or the registry title is empty.
  static String? seasonPostTitleWriteThrough({
    required String registryTitle,
    required String postTitle,
  }) {
    final next = registryTitle.trim();
    final post = postTitle.trim();
    if (next.isEmpty || next == post) return null;
    return next;
  }
}

enum SeasonAttachRefusal { missing, dated, notPeriodParent, wrongParent }
