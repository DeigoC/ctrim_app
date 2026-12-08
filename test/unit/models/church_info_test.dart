import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ctrim_app/models/info/church_info.dart';
import 'package:ctrim_app/models/info/church_social.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ChurchInfo', () {
    test('fromMap migrates legacy imgSrc to heroImageSrc', () {
      final info = ChurchInfo.fromMap('belfast', {
        'title': 'Belfast',
        'analyticTitle': 'Belfast',
        'body': [
          {'insert': 'Hello\n'}
        ],
        'imgSrc': 'https://example.com/hero.png',
        'summary': 'Welcome',
        'updatedBy': 'user-1',
        'updatedAt': Timestamp.fromMillisecondsSinceEpoch(1700000000000),
        'displayOrder': 2,
      });

      expect(info.id, 'belfast');
      expect(info.title, 'Belfast');
      expect(info.analyticsTitle, 'Belfast');
      expect(info.heroImageSrc, 'https://example.com/hero.png');
      expect(info.imgSrc, 'https://example.com/hero.png');
      expect(info.galleryImageSources, isEmpty);
      expect(info.summary, 'Welcome');
      expect(info.location, '');
      expect(info.mapLink, '');
      expect(info.address, '');
      expect(info.hasLocation, isFalse);
      expect(info.hasMapLink, isFalse);
      expect(info.hasHeroImage, isTrue);
      expect(info.pastorUserIds, isEmpty);
      expect(info.hasPastors, isFalse);
      expect(info.socials, isEmpty);
      expect(info.hasSocials, isFalse);
      expect(info.kind, ChurchKind.church);
      expect(info.isFullChurch, isTrue);
      expect(info.isOutreach, isFalse);
      expect(info.parentChurchId, '');
      expect(info.status, ChurchStatus.active);
      expect(info.isActive, isTrue);
      expect(info.isHidden, isFalse);
      expect(info.updatedBy, 'user-1');
      expect(info.displayOrder, 2);
    });

    test('fromMap defaults missing status to active', () {
      final info = ChurchInfo.fromMap('belfast', {
        'title': 'Belfast',
        'analyticTitle': 'Belfast',
        'body': [
          {'insert': 'Hello\n'}
        ],
      });

      expect(info.status, ChurchStatus.active);
      expect(info.isActive, isTrue);
    });

    test('fromMap reads hidden status', () {
      final info = ChurchInfo.fromMap('belfast', {
        'title': 'Belfast',
        'analyticTitle': 'Belfast',
        'status': 'hidden',
        'body': [
          {'insert': 'Hello\n'}
        ],
      });

      expect(info.status, ChurchStatus.hidden);
      expect(info.isHidden, isTrue);
      expect(info.isActive, isFalse);
    });

    test('fromMap defaults missing kind to full church', () {
      final info = ChurchInfo.fromMap('belfast', {
        'title': 'Belfast',
        'analyticTitle': 'Belfast',
        'body': [
          {'insert': 'Hello\n'}
        ],
      });

      expect(info.kind, ChurchKind.church);
      expect(info.parentChurchId, '');
    });

    test('fromMap reads outreach kind and parentChurchId', () {
      final info = ChurchInfo.fromMap('lisburn', {
        'title': 'Lisburn',
        'analyticTitle': 'Lisburn',
        'kind': 'outreach',
        'parentChurchId': 'belfast',
        'body': [
          {'insert': 'Hello\n'}
        ],
        'pastorUserIds': ['planter-1'],
      });

      expect(info.kind, ChurchKind.outreach);
      expect(info.isOutreach, isTrue);
      expect(info.parentChurchId, 'belfast');
      expect(info.hasParentChurch, isTrue);
      expect(info.pastorUserIds, ['planter-1']);
    });

    test('fromMap clears parentChurchId when kind is church', () {
      final info = ChurchInfo.fromMap('belfast', {
        'title': 'Belfast',
        'analyticTitle': 'Belfast',
        'kind': 'church',
        'parentChurchId': 'stale-parent',
        'body': [
          {'insert': 'Hello\n'}
        ],
      });

      expect(info.kind, ChurchKind.church);
      expect(info.parentChurchId, '');
    });

    test('fromMap migrates legacy imageSources to hero and gallery', () {
      final info = ChurchInfo.fromMap('belfast', {
        'title': 'Belfast',
        'analyticTitle': 'Belfast',
        'body': [
          {'insert': 'Hello\n'}
        ],
        'imageSources': [
          'https://example.com/hero.png',
          'https://example.com/gallery.png',
        ],
      });

      expect(info.heroImageSrc, 'https://example.com/hero.png');
      expect(info.galleryImageSources, ['https://example.com/gallery.png']);
    });

    test('fromMap reads hub fields and pastorUserIds', () {
      final info = ChurchInfo.fromMap('belfast', {
        'title': 'Belfast',
        'analyticTitle': 'Belfast',
        'body': [
          {'insert': 'Hello\n'}
        ],
        'heroImageSrc': 'https://example.com/hero.png',
        'pastorsImageSrc': 'https://example.com/pastors.png',
        'galleryImageSources': ['https://example.com/gallery.png'],
        'location': 'Belfast',
        'mapLink': 'https://maps.google.com/?q=belfast',
        'address': '8A Princes Dr',
        'pastorUserIds': ['user-a', 'user-b'],
      });

      expect(info.heroImageSrc, 'https://example.com/hero.png');
      expect(info.pastorsImageSrc, 'https://example.com/pastors.png');
      expect(info.galleryImageSources, ['https://example.com/gallery.png']);
      expect(info.location, 'Belfast');
      expect(info.mapLink, 'https://maps.google.com/?q=belfast');
      expect(info.address, '8A Princes Dr');
      expect(info.hasLocation, isTrue);
      expect(info.hasMapLink, isTrue);
      expect(info.hasAddress, isTrue);
      expect(info.hasPastorsImage, isTrue);
      expect(info.pastorUserIds, ['user-a', 'user-b']);
      expect(info.hasPastors, isTrue);
      expect(info.hasPastorsBody, isTrue);
      expect(info.hasPastorsSection, isTrue);
    });

    test('hasPastorsSection is true when only the pastors body is set', () {
      final info = ChurchInfo(
        id: 'belfast',
        title: 'Belfast',
        analyticsTitle: 'Belfast',
        body: const [
          {'insert': 'Meet our pastors\n'}
        ],
      );

      expect(info.hasPastors, isFalse);
      expect(info.hasPastorsImage, isFalse);
      expect(info.hasPastorsBody, isTrue);
      expect(info.hasPastorsSection, isTrue);
    });

    test('hasPastorsBody is false for a blank quill delta', () {
      final info = ChurchInfo.fromMap('empty_pastors', {
        'title': 'Empty',
        'analyticTitle': 'Empty',
        'body': const [],
      });

      expect(info.hasPastorsBody, isFalse);
      expect(info.hasPastorsSection, isFalse);
    });

    test('gallery excludes hero image duplicates', () {
      final info = ChurchInfo(
        id: 'belfast',
        title: 'Belfast',
        analyticsTitle: 'Belfast',
        body: const [
          {'insert': 'Body\n'}
        ],
        heroImageSrc: 'https://example.com/hero.png',
        galleryImageSources: const [
          'https://example.com/hero.png',
          'https://example.com/gallery.png',
        ],
      );

      expect(info.galleryImageSources, ['https://example.com/gallery.png']);
    });

    test('fromMap reads socials', () {
      final info = ChurchInfo.fromMap('belfast', {
        'title': 'Belfast',
        'analyticTitle': 'Belfast',
        'body': [
          {'insert': '\n'}
        ],
        'socials': [
          {'platform': 'instagram', 'url': 'https://instagram.com/ctrim'},
          {'platform': 'website', 'url': 'https://ctrim.app'},
        ],
      });

      expect(info.hasSocials, isTrue);
      expect(info.socials.length, 2);
      expect(info.socials.first.platform, ChurchSocialPlatform.instagram);
      expect(info.socials.last.url, 'https://ctrim.app');
    });

    test('toJson writes Firestore friendly shape', () {
      final info = ChurchInfo(
        id: 'portadown',
        title: 'Portadown',
        analyticsTitle: 'Portadown',
        body: const [
          {'insert': 'Body\n'}
        ],
        heroImageSrc: 'https://example.com/hero.png',
        pastorsImageSrc: 'https://example.com/pastors.png',
        galleryImageSources: const ['https://example.com/gallery.png'],
        summary: 'Summary',
        location: 'Portadown',
        mapLink: 'https://maps.example/p',
        address: 'High St',
        pastorUserIds: const ['pastor-1', 'pastor-2'],
        socials: const [
          ChurchSocialLink(
            platform: ChurchSocialPlatform.facebook,
            url: 'https://facebook.com/ctrim',
          ),
        ],
        updatedBy: 'admin-1',
        updatedAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
        displayOrder: 1,
      );

      final json = info.toJson();

      expect(json['title'], 'Portadown');
      expect(json['analyticTitle'], 'Portadown');
      expect(json['heroImageSrc'], 'https://example.com/hero.png');
      expect(json['pastorsImageSrc'], 'https://example.com/pastors.png');
      expect(json['galleryImageSources'], ['https://example.com/gallery.png']);
      expect(json['summary'], 'Summary');
      expect(json['location'], 'Portadown');
      expect(json['mapLink'], 'https://maps.example/p');
      expect(json['address'], 'High St');
      expect(json['pastorUserIds'], ['pastor-1', 'pastor-2']);
      expect(json['socials'], [
        {'platform': 'facebook', 'url': 'https://facebook.com/ctrim'},
      ]);
      expect(json['kind'], 'church');
      expect(json['parentChurchId'], '');
      expect(json['status'], ChurchStatus.active);
      expect(json['updatedBy'], 'admin-1');
      expect(json['updatedAt'], isA<Timestamp>());
      expect(json['displayOrder'], 1);
      expect(json.containsKey('imageSources'), isFalse);
    });

    test('toJson writes hidden status', () {
      final info = ChurchInfo(
        id: 'belfast',
        title: 'Belfast',
        analyticsTitle: 'Belfast',
        status: ChurchStatus.hidden,
        body: const [
          {'insert': 'Body\n'}
        ],
        updatedAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      );

      expect(info.toJson()['status'], ChurchStatus.hidden);
      expect(info.toCacheJson()['status'], ChurchStatus.hidden);
    });

    test('setStatus normalises unknown values to active', () {
      final info = ChurchInfo(
        id: 'belfast',
        title: 'Belfast',
        analyticsTitle: 'Belfast',
        body: const [
          {'insert': '\n'}
        ],
      );

      info.setStatus('hidden');
      expect(info.isHidden, isTrue);
      info.setStatus('nope');
      expect(info.isActive, isTrue);
    });

    test('toJson writes outreach kind and parent', () {
      final info = ChurchInfo(
        id: 'lisburn',
        title: 'Lisburn',
        analyticsTitle: 'Lisburn',
        kind: ChurchKind.outreach,
        parentChurchId: 'belfast',
        body: const [
          {'insert': 'Body\n'}
        ],
        updatedAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      );

      final json = info.toJson();
      expect(json['kind'], 'outreach');
      expect(json['parentChurchId'], 'belfast');
    });

    test('toCacheJson includes hub fields', () {
      final info = ChurchInfo(
        id: 'nc',
        title: 'North Coast',
        analyticsTitle: 'North Coast',
        body: const [
          {'insert': 'Body\n'}
        ],
        heroImageSrc: 'https://example.com/hero.png',
        pastorsImageSrc: 'https://example.com/pastors.png',
        galleryImageSources: const ['https://example.com/gallery.png'],
        location: 'North Coast',
        mapLink: 'https://maps.example/nc',
        pastorUserIds: const ['pastor-1'],
        updatedAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      );

      final cache = info.toCacheJson();
      expect(cache['heroImageSrc'], 'https://example.com/hero.png');
      expect(cache['pastorsImageSrc'], 'https://example.com/pastors.png');
      expect(cache['galleryImageSources'], ['https://example.com/gallery.png']);
      expect(cache['location'], 'North Coast');
      expect(cache['mapLink'], 'https://maps.example/nc');
      expect(cache['address'], '');
      expect(cache['pastorUserIds'], ['pastor-1']);
      expect(cache['kind'], 'church');
      expect(cache['parentChurchId'], '');
      expect(cache['updatedAt'], 1700000000000);
    });

    test('setKind to church clears parentChurchId', () {
      final info = ChurchInfo(
        id: 'lisburn',
        title: 'Lisburn',
        analyticsTitle: 'Lisburn',
        kind: ChurchKind.outreach,
        parentChurchId: 'belfast',
        body: const [
          {'insert': '\n'}
        ],
      );

      info.setKind(ChurchKind.church);
      expect(info.kind, ChurchKind.church);
      expect(info.parentChurchId, '');
    });

    test('galleryImageSources getter is unmodifiable', () {
      final info = ChurchInfo(
        id: 'north_coast',
        title: 'North Coast',
        analyticsTitle: 'North Coast',
        body: const [
          {'insert': 'Body\n'}
        ],
        galleryImageSources: const ['https://example.com/a.png'],
      );

      expect(() => info.galleryImageSources.add('https://example.com/b.png'),
          throwsUnsupportedError);
    });

    test('pastorUserIds getter is unmodifiable', () {
      final info = ChurchInfo(
        id: 'belfast',
        title: 'Belfast',
        analyticsTitle: 'Belfast',
        body: const [
          {'insert': 'Body\n'}
        ],
        pastorUserIds: const ['pastor-1'],
      );

      expect(() => info.pastorUserIds.add('pastor-2'), throwsUnsupportedError);
    });

    test('fromMap normalizes empty body payloads to a valid quill delta', () {
      final info = ChurchInfo.fromMap('empty_body', {
        'title': 'Empty',
        'analyticTitle': 'Empty',
        'body': const [],
      });

      expect(info.body, [
        {'insert': '\n'}
      ]);
    });

    test('fromMap accepts numeric displayOrder from Firestore', () {
      final info = ChurchInfo.fromMap('order_num', {
        'title': 'Order',
        'analyticTitle': 'Order',
        'body': [
          {'insert': 'Hi\n'}
        ],
        'displayOrder': 3.0,
      });

      expect(info.displayOrder, 3);
    });

    test('round-trips coordinates and clears a pin', () {
      final info = ChurchInfo(
        id: 'belfast',
        title: 'Belfast',
        analyticsTitle: 'Belfast',
        body: const [
          {'insert': '\n'}
        ],
        latitude: 54.6,
        longitude: -5.93,
        geoPostcode: 'BT9 6AB',
      );

      expect(info.hasCoordinates, isTrue);
      expect(info.toJson()['latitude'], 54.6);
      expect(info.toJson()['longitude'], -5.93);
      expect(info.toJson()['geoPostcode'], 'BT9 6AB');

      final again = ChurchInfo.fromMap('belfast', info.toCacheJson());
      expect(again.latitude, 54.6);
      expect(again.longitude, -5.93);
      expect(again.geoPostcode, 'BT9 6AB');

      info.setGeo(latitude: null, longitude: null);
      expect(info.hasCoordinates, isFalse);
      expect(info.geoPostcode, isEmpty);
      expect(info.toJson()['latitude'], isNull);
      expect(info.toJson()['longitude'], isNull);
      expect(info.toJson()['geoPostcode'], isNull);

      final missing = ChurchInfo.fromMap('belfast', {
        'title': 'Belfast',
        'analyticTitle': 'Belfast',
        'body': [
          {'insert': '\n'}
        ],
      });
      expect(missing.hasCoordinates, isFalse);
      expect(missing.toJson()['latitude'], isNull);

      final half = ChurchInfo.fromMap('belfast', {
        'title': 'Belfast',
        'analyticTitle': 'Belfast',
        'body': [
          {'insert': '\n'}
        ],
        'latitude': 54.6,
      });
      expect(half.hasCoordinates, isFalse);
      expect(half.toJson()['latitude'], isNull);
      expect(half.toJson()['longitude'], isNull);
    });
  });
}
