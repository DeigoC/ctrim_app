import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/event/event_head.dart';
import 'package:ctrim_app/models/post_template.dart';
import 'package:ctrim_app/utility/blank_post_template.dart';
import 'package:ctrim_app/utility/create_post_permalink_resolve.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PostTemplate sundayTemplate() {
    return PostTemplate.fromMap(false, 'sunday', {
      'Title': 'Sunday',
      'Description': '',
      'HeadTitle': 'Sunday',
      'Body': r'[{"insert":"Hello\n"}]',
      'Location': 'Belfast',
      'Category': PostTemplateCategory.service.firestoreValue,
      'Topics': <String>[],
      'TagIDs': <String>[],
      'CellGroupIDs': <String>[],
      'ExpectedAttendeeUserIDs': <String>[],
      'Contributors': [],
      'AllDay': false,
      'Online': false,
      'Address': '',
      'MapLink': '',
      'Media': [],
      'HeadMedia': <Map<String, dynamic>>[],
      'Roles': <Map<String, dynamic>>[],
    });
  }

  Future<CreatePostTemplateResolve> resolve({
    String? templateId,
    String? cellGroupId,
    String? parentId,
    Map<String, PostTemplate> templates = const {},
    Map<String, CellGroup> catalog = const {},
    Map<String, CellGroup> fetchedGroups = const {},
    Map<String, EventHead> sessionHeads = const {},
    Map<String, EventHead> fetchedHeads = const {},
  }) {
    return CreatePostPermalinkResolve.resolveTemplate(
      templateId: templateId,
      cellGroupId: cellGroupId,
      parentId: parentId,
      fetchTemplate: (id) async => templates[id],
      catalogGroup: (id) => catalog[id],
      fetchGroup: (id) async => fetchedGroups[id],
      sessionHead: (id) => sessionHeads[id],
      fetchHead: (id) async => fetchedHeads[id],
    );
  }

  test('blank template id rebuilds the in-memory template', () async {
    var fetched = false;
    final result = await CreatePostPermalinkResolve.resolveTemplate(
      templateId: 'blank',
      cellGroupId: null,
      parentId: null,
      fetchTemplate: (id) async {
        fetched = true;
        return null;
      },
      catalogGroup: (_) => null,
      fetchGroup: (_) async => null,
      sessionHead: (_) => null,
      fetchHead: (_) async => null,
    );

    expect(fetched, isFalse);
    expect(result.ok, isTrue);
    expect(result.template!.id, BlankPostTemplate.id);
    expect(result.template!.title, 'Blank Template');
  });

  test('missing template id fails closed', () async {
    final result = await resolve(templateId: '  ');
    expect(result.issue, CreatePostTemplateIssue.missingTemplateId);
  });

  test('unknown template fails closed', () async {
    final result = await resolve(templateId: 'gone');
    expect(result.issue, CreatePostTemplateIssue.templateMissing);
  });

  test('unknown cellGroup query fails closed', () async {
    final result = await resolve(
      templateId: 'sunday',
      cellGroupId: 'missing-group',
      templates: {'sunday': sundayTemplate()},
    );
    expect(result.issue, CreatePostTemplateIssue.cellGroupMissing);
  });

  test('unknown parent query fails closed', () async {
    final result = await resolve(
      templateId: 'sunday',
      parentId: 'missing-parent',
      templates: {'sunday': sundayTemplate()},
    );
    expect(result.issue, CreatePostTemplateIssue.parentMissing);
  });

  test('known catalogue group and session parent are stamped', () async {
    final group = CellGroup(id: 'cg-1', name: 'Riverside');
    final parent = EventHead(id: 'parent-1', title: 'Period');
    final result = await resolve(
      templateId: 'sunday',
      cellGroupId: 'cg-1',
      parentId: 'parent-1',
      templates: {'sunday': sundayTemplate()},
      catalog: {'cg-1': group},
      sessionHeads: {'parent-1': parent},
    );

    expect(result.ok, isTrue);
    expect(result.extraCellGroupIDs, ['cg-1']);
    expect(result.parentId, 'parent-1');
  });

  test('group and parent outside the session are fetched', () async {
    final group = CellGroup(id: 'cg-2', name: 'Harbour');
    final parent = EventHead(id: 'parent-2', title: 'Season');
    final result = await resolve(
      templateId: 'sunday',
      cellGroupId: 'cg-2',
      parentId: 'parent-2',
      templates: {'sunday': sundayTemplate()},
      fetchedGroups: {'cg-2': group},
      fetchedHeads: {'parent-2': parent},
    );

    expect(result.ok, isTrue);
    expect(result.extraCellGroupIDs, ['cg-2']);
    expect(result.parentId, 'parent-2');
  });
}
