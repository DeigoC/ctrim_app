import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ctrim_app/models/season_programme.dart';
import 'package:flutter_test/flutter_test.dart';

SeasonProgrammeLine _sundayLine({
  String postTagId = 'tag-sun',
  bool enabled = true,
  String? eventTypePostId = 'event-type-1',
}) {
  return SeasonProgrammeLine(
    postTagId: postTagId,
    dayTemplateId: 'template-sun',
    daysOfWeek: const [7],
    horizonWeeks: 4,
    enabled: enabled,
    eventTypePostId: eventTypePostId,
  );
}

SeasonProgramme _season({
  String id = 'season-1',
  String locationId = 'loc-belfast',
  DateTime? start,
  DateTime? end,
  String maintainerUserId = 'user-1',
  List<SeasonProgrammeLine>? lines,
}) {
  return SeasonProgramme(
    id: id,
    location: 'Belfast',
    locationId: locationId,
    title: 'Spring 2026',
    yearPostId: 'year-1',
    seasonPostId: 'season-post',
    startDate: start ?? DateTime(2026, 1, 1),
    endDate: end ?? DateTime(2026, 3, 31),
    maintainerUserId: maintainerUserId,
    lines: lines ?? [_sundayLine()],
  );
}

void main() {
  group('SeasonProgrammeDates', () {
    test('formats and parses a calendar day', () {
      expect(
        SeasonProgrammeDates.format(DateTime(2026, 7, 5, 18, 30)),
        '2026-07-05',
      );
      expect(
        SeasonProgrammeDates.parse('2026-07-05'),
        DateTime(2026, 7, 5),
      );
    });

    test('rejects a calendar day that does not exist', () {
      expect(SeasonProgrammeDates.parse('2026-02-31'), isNull);
      expect(SeasonProgrammeDates.parse('July'), isNull);
    });

    test('reads a timestamp as its UTC day', () {
      final stamp = Timestamp.fromDate(DateTime.utc(2026, 7, 5, 12));
      expect(SeasonProgrammeDates.parse(stamp), DateTime(2026, 7, 5));
    });
  });

  group('SeasonProgrammeLine', () {
    test('trims ids, sorts days, and clamps the horizon', () {
      final line = SeasonProgrammeLine(
        postTagId: ' tag-sun ',
        dayTemplateId: ' template ',
        daysOfWeek: const [7, 1, 1, 0, 8],
        horizonWeeks: 0,
        eventTypePostId: '  ',
      );

      expect(line.postTagId, 'tag-sun');
      expect(line.dayTemplateId, 'template');
      expect(line.daysOfWeek, [1, 7]);
      expect(line.horizonWeeks, SeasonProgrammeLine.minHorizonWeeks);
      expect(line.eventTypePostId, isNull);
      expect(line.enabled, isTrue);
    });

    test('fromMap treats a missing Enabled as off', () {
      final line = SeasonProgrammeLine.fromMap({
        'PostTagId': 'tag-sun',
        'DayTemplateId': 'template',
        'DaysOfWeek': [7],
        'HorizonWeeks': 40,
      });

      expect(line.enabled, isFalse);
      expect(line.horizonWeeks, SeasonProgrammeLine.maxHorizonWeeks);
    });

    test('container template override is omitted when blank', () {
      final line = SeasonProgrammeLine(
        postTagId: 'tag-sun',
        containerTemplateId: '  ',
        dayTemplateId: 'template',
      );
      final stored = line.toJson(includeEventTypePost: false);

      expect(line.containerTemplateId, isNull);
      expect(stored.containsKey('ContainerTemplateId'), isFalse);

      line.setContainerTemplateId(' container ');
      expect(line.containerTemplateId, 'container');
      expect(
        line.copy(includeEventTypePost: false).containerTemplateId,
        'container',
      );
      expect(line.toJson()['ContainerTemplateId'], 'container');

      final mapped = SeasonProgrammeLine.fromMap({
        'PostTagId': 'tag-sun',
        'ContainerTemplateId': ' container ',
        'DayTemplateId': 'template',
      });
      expect(mapped.containerTemplateId, 'container');
    });

    test('toJson can omit the event-type post', () {
      final line = _sundayLine();
      expect(line.toJson().containsKey('EventTypePostId'), isTrue);
      expect(
        line.toJson(includeEventTypePost: false).containsKey('EventTypePostId'),
        isFalse,
      );
    });
  });

  group('SeasonProgrammePackage', () {
    test('keeps the first line for a repeated tag', () {
      final package = SeasonProgrammePackage(
        id: ' loc-belfast ',
        location: ' Belfast ',
        lines: [
          _sundayLine(eventTypePostId: 'keep'),
          SeasonProgrammeLine(
            postTagId: 'tag-sun',
            dayTemplateId: 'other',
            enabled: false,
          ),
          SeasonProgrammeLine(postTagId: '  '),
        ],
      );

      expect(package.id, 'loc-belfast');
      expect(package.location, 'Belfast');
      expect(package.lines, hasLength(1));
      expect(package.lines.single.dayTemplateId, 'template-sun');
      expect(package.toJson()['Lines'], [
        {
          'PostTagId': 'tag-sun',
          'DayTemplateId': 'template-sun',
          'DaysOfWeek': [7],
          'HorizonWeeks': 4,
          'Enabled': true,
        },
      ]);
    });

    test('fromMap reads the root post and drops a blank one', () {
      final package = SeasonProgrammePackage.fromMap('loc-belfast', {
        'Location': 'Belfast',
        'LocationRootPostId': '  ',
        'Lines': [
          {
            'PostTagId': 'tag-mid',
            'DayTemplateId': 'template-mid',
            'DaysOfWeek': [3],
            'HorizonWeeks': 4,
            'Enabled': true,
            'EventTypePostId': 'should-not-stick',
          },
        ],
      });

      expect(package.locationRootPostId, isNull);
      expect(package.lines.single.eventTypePostId, 'should-not-stick');
      final storedLines = package.toJson()['Lines']! as List;
      expect(
        (storedLines.first as Map).containsKey('EventTypePostId'),
        isFalse,
      );
    });
  });

  group('SeasonProgramme', () {
    test('fromMap reads calendar dates and fill stamps', () {
      final filled = DateTime.utc(2026, 1, 6, 6, 15);
      final season = SeasonProgramme.fromMap('season-1', {
        'Location': 'Belfast',
        'LocationId': 'loc-belfast',
        'Title': ' Spring ',
        'YearPostId': 'year-1',
        'SeasonPostId': 'season-post',
        'StartDate': '2026-01-01',
        'EndDate': '2026-03-31',
        'MaintainerUserId': 'user-1',
        'Lines': [
          {
            'PostTagId': 'tag-sun',
            'DayTemplateId': 'template-sun',
            'DaysOfWeek': [7],
            'HorizonWeeks': 4,
            'Enabled': true,
            'EventTypePostId': 'event-type-1',
          },
        ],
        'LastFillAt': Timestamp.fromDate(filled),
        'LastError': ' ',
      });

      expect(season.title, 'Spring');
      expect(season.startDate, DateTime(2026, 1, 1));
      expect(season.endDate, DateTime(2026, 3, 31));
      expect(season.hasBounds, isTrue);
      expect(season.canScheduleFill, isTrue);
      expect(season.lastFillAt!.isAtSameMomentAs(filled), isTrue);
      expect(season.lastError, isNull);
    });

    test('toConfigJson omits fill stamps and keeps the event-type post', () {
      final season = SeasonProgramme(
        id: 'season-1',
        location: 'Belfast',
        locationId: 'loc-belfast',
        startDate: DateTime(2026, 1, 1, 9),
        endDate: DateTime(2026, 3, 31, 22),
        maintainerUserId: 'user-1',
        lines: [_sundayLine()],
        lastFillAt: DateTime.utc(2026, 1, 6),
        lastError: 'timeout',
      );

      final config = season.toConfigJson();
      expect(config.containsKey('LastFillAt'), isFalse);
      expect(config.containsKey('LastError'), isFalse);
      expect(config['StartDate'], '2026-01-01');
      expect(config['EndDate'], '2026-03-31');
      final storedLines = config['Lines']! as List;
      expect(
        (storedLines.first as Map)['EventTypePostId'],
        'event-type-1',
      );
      expect(season.toJson()['LastError'], 'timeout');
    });

    test('cannot schedule a fill without a maintainer or an event-type post',
        () {
      expect(
        _season(maintainerUserId: '').canScheduleFill,
        isFalse,
      );
      expect(
        _season(lines: [_sundayLine(eventTypePostId: null)]).canScheduleFill,
        isFalse,
      );
      expect(
        _season(lines: [_sundayLine(enabled: false)]).canScheduleFill,
        isFalse,
      );
    });

    test('overlaps only the same location, including a shared end day', () {
      final spring = _season(end: DateTime(2026, 3, 31));
      final touching = _season(
        id: 'season-2',
        start: DateTime(2026, 3, 31),
        end: DateTime(2026, 6, 30),
      );
      final next = _season(
        id: 'season-3',
        start: DateTime(2026, 4, 1),
        end: DateTime(2026, 6, 30),
      );
      final otherLocation = _season(
        id: 'season-4',
        locationId: 'loc-portadown',
        start: DateTime(2026, 1, 1),
        end: DateTime(2026, 3, 31),
      );

      expect(spring.overlaps(touching), isTrue);
      expect(spring.overlaps(next), isFalse);
      expect(spring.overlaps(otherLocation), isFalse);
    });

    test('setLines drops a repeated tag', () {
      final season = _season();
      season.setLines([
        _sundayLine(),
        SeasonProgrammeLine(postTagId: 'tag-sun', dayTemplateId: 'other'),
        SeasonProgrammeLine(
          postTagId: 'tag-mid',
          dayTemplateId: 'template-mid',
          daysOfWeek: const [3],
        ),
      ]);

      expect(
          season.lines.map((line) => line.postTagId), ['tag-sun', 'tag-mid']);
      expect(season.lines.first.dayTemplateId, 'template-sun');
    });
  });
}
