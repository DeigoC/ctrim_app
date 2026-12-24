import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../models/info/church_info.dart';
import '../../models/info/church_page.dart';
import '../../models/info/ctrim_info.dart';
import '../../models/info/testimonial_info.dart';
import '../../models/post_template.dart';
import 'hive_indexed_db_errors.dart';

class LocalDataManager {
  static bool _initialized = false;
  static Future<void>? _reopenFuture;
  static const String _usersBox = 'users_cache';
  static const String _postTrackBox = 'post_track';
  static const String _postDataBox = 'post_data';
  static const String _templatesBox = 'templates';
  static const String _churchInfoBox = 'church_info';
  static const String _churchPagesBox = 'church_pages';
  static const String _ctrimInfoBox = 'ctrim_info';
  static const String _testimonialInfoBox = 'testimonial_info';
  static const String _metadataBox = 'metadata';
  static const String _imagesCacheBox = 'images_cache';
  static const String _cacheTimestampsBox = 'cache_timestamps';
  static const String _eventHeadsBox = 'event_heads';
  static const String _postTagsBox = 'post_tags';
  static const String _userLocationsBox = 'user_locations';
  static const String _userTagsBox = 'user_tags';
  static const String _cellGroupsBox = 'cell_groups';

  static const List<String> _allBoxes = [
    _usersBox,
    _postTrackBox,
    _postDataBox,
    _templatesBox,
    _churchInfoBox,
    _churchPagesBox,
    _ctrimInfoBox,
    _testimonialInfoBox,
    _metadataBox,
    _imagesCacheBox,
    _cacheTimestampsBox,
    _eventHeadsBox,
    _postTagsBox,
    _userLocationsBox,
    _userTagsBox,
    _cellGroupsBox,
  ];

  // Cache size limits (in bytes)
  static const int maxCacheSizeBytes = 50 * 1024 * 1024; // 50MB
  static const int warningCacheSizeBytes = 40 * 1024 * 1024; // 40MB
  static const double evictionPercentage = 0.25; // Remove 25% when limit hit

  /// Initialize Hive - call this once at app startup
  static Future<void> initialize() async {
    if (_initialized) return;

    await Hive.initFlutter();

    try {
      await _openAllBoxes();
    } catch (error, stackTrace) {
      if (!kIsWeb || !HiveIndexedDbErrors.shouldReopen(error)) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      debugPrint(
        'LocalDataManager: IndexedDB closed while opening; retrying ($error)',
      );
      try {
        await Hive.close();
      } catch (closeError) {
        debugPrint(
            'LocalDataManager: Hive.close after failed open: $closeError');
      }
      await _openAllBoxes();
    }

    _initialized = true;
    debugPrint('LocalDataManager: Hive initialized');
  }

  static Future<void> _openAllBoxes() {
    return Future.wait([
      for (final name in _allBoxes) Hive.openBox(name),
    ]);
  }

  /// Close and reopen every Hive box after IndexedDB drops the connection.
  static Future<void> reopen() {
    final existing = _reopenFuture;
    if (existing != null) return existing;
    final completer = Completer<void>();
    _reopenFuture = completer.future;
    () async {
      try {
        await _reopenBody();
        completer.complete();
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      } finally {
        if (identical(_reopenFuture, completer.future)) {
          _reopenFuture = null;
        }
      }
    }();
    return completer.future;
  }

  static Future<void> _reopenBody() async {
    debugPrint('LocalDataManager: reopening Hive after IndexedDB close');
    try {
      await Hive.close();
    } catch (e) {
      debugPrint('LocalDataManager: Hive.close during reopen: $e');
    }
    _initialized = false;
    await initialize();
  }

  /// Probe IndexedDB after the tab returns to the foreground (web).
  static Future<void> recoverAfterForeground() async {
    if (!kIsWeb) return;
    try {
      await _withHive(() async {
        final box = Hive.box(_metadataBox);
        await box.put('_hive_health', DateTime.now().millisecondsSinceEpoch);
      });
    } catch (e) {
      debugPrint('LocalDataManager: foreground Hive recover failed: $e');
    }
  }

  static Future<void> _waitUntilReady() async {
    final inflight = _reopenFuture;
    if (inflight != null) {
      try {
        await inflight;
      } catch (e) {
        debugPrint('LocalDataManager: reopen failed: $e');
      }
      return;
    }
    if (!_initialized) {
      await initialize();
    }
  }

  static Future<T> _withHive<T>(Future<T> Function() action) async {
    await _waitUntilReady();
    return HiveIndexedDbErrors.runWithRecovery(
      action: action,
      reopen: reopen,
      recover: kIsWeb,
    );
  }

  // ? Perform cache cleanup - to be run periodically?
  Future<void> cleanupCache(final String cacheDir) async {
    if (!kIsWeb) {
      try {
        final dir = Directory('$cacheDir/tmpImages');
        dir.delete(recursive: true);
      } catch (e) {
        debugPrint('something went wrong with cleaning up the cache: $e');
      }
    }
  }

  // * Users
  Future<void> writeUsersList(final String content) {
    return _withHive(() async {
      final box = Hive.box(_usersBox);
      await box.put('users_data', content);
    });
  }

  Future<List<String>> readUsers() {
    return _withHive(() async {
      final box = Hive.box(_usersBox);
      final String? content = box.get('users_data');
      if (content != null) {
        return LineSplitter().convert(content);
      }
      return List<String>.empty(growable: true);
    });
  }

  Future<void> writeLastUsersFetch() {
    return _withHive(() async {
      final box = Hive.box(_metadataBox);
      await box.put('last_user_fetch', DateTime.now().millisecondsSinceEpoch);
    });
  }

  Future<DateTime?> readLastUserFetch() {
    return _withHive(() async {
      final box = Hive.box(_metadataBox);
      final dynamic value = box.get('last_user_fetch');
      if (value != null) {
        // Handle both int and string (for old SharedPreferences data)
        if (value is int) {
          return DateTime.fromMillisecondsSinceEpoch(value);
        } else if (value is String) {
          try {
            return DateTime.fromMillisecondsSinceEpoch(int.parse(value));
          } catch (e) {
            debugPrint('Error parsing last_user_fetch: $e');
          }
        }
      }
      return null;
    });
  }

  // * Event heads (bulletin list)
  Future<void> writeEventHeads(final List<Map<String, dynamic>> heads) {
    return _withHive(() async {
      final box = Hive.box(_eventHeadsBox);
      await box.put('event_heads', heads);
    });
  }

  Future<List<Map<String, dynamic>>> readEventHeads() {
    return _withHive(() async {
      final box = Hive.box(_eventHeadsBox);
      final dynamic content = box.get('event_heads');
      if (content is! List) {
        return <Map<String, dynamic>>[];
      }
      final result = <Map<String, dynamic>>[];
      for (final entry in content) {
        if (entry is Map) {
          result.add(Map<String, dynamic>.from(entry));
        }
      }
      return result;
    });
  }

  Future<void> writePostTags(final List<Map<String, dynamic>> records) =>
      _writeMapList(_postTagsBox, 'post_tags', records);

  Future<List<Map<String, dynamic>>> readPostTags() =>
      _readMapList(_postTagsBox, 'post_tags');

  Future<void> writeUserLocations(final List<Map<String, dynamic>> records) =>
      _writeMapList(_userLocationsBox, 'user_locations', records);

  Future<List<Map<String, dynamic>>> readUserLocations() =>
      _readMapList(_userLocationsBox, 'user_locations');

  Future<void> writeUserTags(final List<Map<String, dynamic>> records) =>
      _writeMapList(_userTagsBox, 'user_tags', records);

  Future<List<Map<String, dynamic>>> readUserTags() =>
      _readMapList(_userTagsBox, 'user_tags');

  Future<void> writeCellGroups(final List<Map<String, dynamic>> records) =>
      _writeMapList(_cellGroupsBox, 'cell_groups', records);

  Future<List<Map<String, dynamic>>> readCellGroups() =>
      _readMapList(_cellGroupsBox, 'cell_groups');

  Future<void> _writeMapList(
    final String boxName,
    final String key,
    final List<Map<String, dynamic>> records,
  ) {
    return _withHive(() async {
      final box = Hive.box(boxName);
      await box.put(key, records);
    });
  }

  Future<List<Map<String, dynamic>>> _readMapList(
    final String boxName,
    final String key,
  ) {
    return _withHive(() async {
      final box = Hive.box(boxName);
      final dynamic content = box.get(key);
      if (content is! List) {
        return <Map<String, dynamic>>[];
      }
      final result = <Map<String, dynamic>>[];
      for (final entry in content) {
        if (entry is Map) {
          result.add(Map<String, dynamic>.from(entry));
        }
      }
      return result;
    });
  }

  // * Post Tracking
  Future<void> writePostTrack(final List<String> postTrack) {
    return _withHive(() async {
      final box = Hive.box(_postTrackBox);
      await box.put('post_track', postTrack);
    });
  }

  Future<List<String>> readPostTrack() {
    return _withHive(() async {
      final box = Hive.box(_postTrackBox);
      final dynamic content = box.get('post_track');
      if (content != null && content is List) {
        return content.cast<String>();
      }
      return List<String>.empty(growable: true);
    });
  }

  // * Post Data
  Future<void> writePostData(final String id, final String postData) {
    return _withHive(() async {
      debugPrint('writing post data for ID: $id');
      final box = Hive.box(_postDataBox);
      await box.put(id, postData);
    });
  }

  Future<List<String>> readPostData(final String id) {
    return _withHive(() async {
      final box = Hive.box(_postDataBox);
      final String? content = box.get(id);
      if (content != null) {
        return LineSplitter().convert(content);
      }
      return List<String>.empty();
    });
  }

  // delete the post data and the saved video thumbnails
  Future<void> deletePostData(final String id) {
    return _withHive(() async {
      final box = Hive.box(_postDataBox);
      await box.delete(id);
    });
  }

  // * Post Templates
  Future<void> writePostTemplateData(final PostTemplate template) {
    return _withHive(() async {
      final box = Hive.box(_templatesBox);
      final Map<String, dynamic> data = template.toJson(true);
      data['id'] = template.id;
      await box.put(template.id, data);
    });
  }

  Future<List<PostTemplate>> readAllPostTemplates() {
    return _withHive(() async {
      final box = Hive.box(_templatesBox);
      final List<PostTemplate> results = List.empty(growable: true);

      for (final key in box.keys) {
        if (key != 'last_update' && key != 'check_date') {
          final dynamic data = box.get(key);
          if (data != null && data is Map) {
            try {
              final Map<String, dynamic> contentJson =
                  Map<String, dynamic>.from(data);
              results.add(
                  PostTemplate.fromMap(true, contentJson['id'], contentJson));
            } catch (e) {
              debugPrint('Error deserializing template $key: $e - skipping');
              // Skip corrupted/outdated cached templates
            }
          }
        }
      }

      return results;
    });
  }

  Future<int> readLastPostTemplateUpdate() {
    return _withHive(() async {
      final box = Hive.box(_templatesBox);
      final dynamic value = box.get('last_update');
      if (value != null) {
        // Handle both int and string (for old file-based data)
        if (value is int) {
          return value;
        } else if (value is String) {
          try {
            return int.parse(value);
          } catch (e) {
            debugPrint('Error parsing last_update: $e');
          }
        }
      }
      await writeLastPostTemplateUpdate(0);
      return 0;
    });
  }

  Future<void> writeLastPostTemplateUpdate(final int value) {
    return _withHive(() async {
      final box = Hive.box(_templatesBox);
      await box.put('last_update', value);
    });
  }

  Future<bool> haveCheckedTemplateUpdates() {
    return _withHive(() async {
      // also updates the date if needed - we'll clumsily just use the day of the week for now...
      final box = Hive.box(_templatesBox);
      final dynamic checkDay = box.get('check_date');
      final int today = DateTime.now().day;

      if (checkDay != null) {
        // Handle both int and string (for old file-based data)
        int? dayValue;
        if (checkDay is int) {
          dayValue = checkDay;
        } else if (checkDay is String) {
          try {
            dayValue = int.parse(checkDay);
          } catch (e) {
            debugPrint('Error parsing check_date: $e');
          }
        }

        if (dayValue == today) {
          debugPrint('We have already checked the post templates today');
          return true;
        }
      }

      debugPrint('We have to check the post templates');
      await box.put('check_date', today);
      return false;
    });
  }

  Future<void> clearPostTemplateDir() {
    return _withHive(() async {
      final box = Hive.box(_templatesBox);
      await box.clear();
    });
  }

  // * Information content cache
  Future<void> writeChurchInfoData(final ChurchInfo info) {
    return _withHive(() async {
      final box = Hive.box(_churchInfoBox);
      await box.put(info.id, info.toCacheJson());
    });
  }

  Future<ChurchInfo?> readChurchInfo(final String id) {
    return _withHive(() async {
      final box = Hive.box(_churchInfoBox);
      final dynamic data = box.get(id);
      if (data is Map) {
        return ChurchInfo.fromMap(id, Map<String, dynamic>.from(data));
      }
      return null;
    });
  }

  Future<List<ChurchInfo>> readAllChurchInfo() {
    return _withHive(() async {
      final box = Hive.box(_churchInfoBox);
      return _readAllInfoRecords<ChurchInfo>(
          box, (id, data) => ChurchInfo.fromMap(id, data));
    });
  }

  Future<void> clearChurchInfo() {
    return _withHive(() async {
      final box = Hive.box(_churchInfoBox);
      await box.clear();
    });
  }

  Future<void> deleteChurchInfoData(final String id) {
    return _withHive(() async {
      final box = Hive.box(_churchInfoBox);
      await box.delete(id);
    });
  }

  static String churchPagesSectionKey(final String churchId) =>
      'church_pages_$churchId';

  static String churchPageCacheKey(
          final String churchId, final String pageId) =>
      '$churchId::$pageId';

  Future<void> writeChurchPageData(final ChurchPage page) {
    return _withHive(() async {
      final box = Hive.box(_churchPagesBox);
      await box.put(
          churchPageCacheKey(page.churchId, page.id), page.toCacheJson());
    });
  }

  Future<List<ChurchPage>> readChurchPages(final String churchId) {
    return _withHive(() async {
      final box = Hive.box(_churchPagesBox);
      final prefix = '$churchId::';
      final results = <ChurchPage>[];
      for (final key in box.keys) {
        final keyStr = key.toString();
        if (!keyStr.startsWith(prefix)) {
          continue;
        }
        final dynamic data = box.get(key);
        if (data is Map) {
          try {
            final map = Map<String, dynamic>.from(data);
            final id =
                (map['id'] ?? keyStr.substring(prefix.length)).toString();
            results.add(ChurchPage.fromMap(id, churchId, map));
          } catch (e) {
            debugPrint('Error deserializing church page cache entry $key: $e');
          }
        }
      }
      return results;
    });
  }

  Future<void> clearChurchPages(final String churchId) {
    return _withHive(() async {
      final box = Hive.box(_churchPagesBox);
      final prefix = '$churchId::';
      final keys =
          box.keys.where((key) => key.toString().startsWith(prefix)).toList();
      for (final key in keys) {
        await box.delete(key);
      }
    });
  }

  Future<void> deleteChurchPageData(
    final String churchId,
    final String id,
  ) {
    return _withHive(() async {
      final box = Hive.box(_churchPagesBox);
      await box.delete(churchPageCacheKey(churchId, id));
    });
  }

  Future<void> writeCtrimInfoData(final CtrimInfo info) {
    return _withHive(() async {
      final box = Hive.box(_ctrimInfoBox);
      await box.put(info.id, info.toCacheJson());
    });
  }

  Future<CtrimInfo?> readCtrimInfo(final String id) {
    return _withHive(() async {
      final box = Hive.box(_ctrimInfoBox);
      final dynamic data = box.get(id);
      if (data is Map) {
        return CtrimInfo.fromMap(id, Map<String, dynamic>.from(data));
      }
      return null;
    });
  }

  Future<List<CtrimInfo>> readAllCtrimInfo() {
    return _withHive(() async {
      final box = Hive.box(_ctrimInfoBox);
      return _readAllInfoRecords<CtrimInfo>(
          box, (id, data) => CtrimInfo.fromMap(id, data));
    });
  }

  Future<void> clearCtrimInfo() {
    return _withHive(() async {
      final box = Hive.box(_ctrimInfoBox);
      await box.clear();
    });
  }

  Future<void> deleteCtrimInfoData(final String id) {
    return _withHive(() async {
      final box = Hive.box(_ctrimInfoBox);
      await box.delete(id);
    });
  }

  Future<void> writeTestimonialInfoData(final TestimonialInfo info) {
    return _withHive(() async {
      final box = Hive.box(_testimonialInfoBox);
      await box.put(info.id, info.toCacheJson());
    });
  }

  Future<TestimonialInfo?> readTestimonialInfo(final String id) {
    return _withHive(() async {
      final box = Hive.box(_testimonialInfoBox);
      final dynamic data = box.get(id);
      if (data is Map) {
        return TestimonialInfo.fromMap(id, Map<String, dynamic>.from(data));
      }
      return null;
    });
  }

  Future<List<TestimonialInfo>> readAllTestimonialInfo() {
    return _withHive(() async {
      final box = Hive.box(_testimonialInfoBox);
      return _readAllInfoRecords<TestimonialInfo>(
          box, (id, data) => TestimonialInfo.fromMap(id, data));
    });
  }

  Future<void> clearTestimonialInfo() {
    return _withHive(() async {
      final box = Hive.box(_testimonialInfoBox);
      await box.clear();
    });
  }

  Future<void> deleteTestimonialInfoData(final String id) {
    return _withHive(() async {
      final box = Hive.box(_testimonialInfoBox);
      await box.delete(id);
    });
  }

  Future<int> readCollectionLastUpdate(final String sectionKey) {
    return _withHive(() async {
      final box = Hive.box(_metadataBox);
      final dynamic value = box.get('${sectionKey}_last_update');
      if (value is int) {
        return value;
      }
      if (value is String) {
        final parsed = int.tryParse(value);
        if (parsed != null) {
          return parsed;
        }
      }
      return 0;
    });
  }

  Future<void> writeCollectionLastUpdate(
      final String sectionKey, final int value) {
    return _withHive(() async {
      final box = Hive.box(_metadataBox);
      await box.put('${sectionKey}_last_update', value);
    });
  }

  /// Missing means a legacy full directory cache.
  Future<bool> readUsersDirectoryComplete() {
    return _withHive(() async {
      final box = Hive.box(_metadataBox);
      final dynamic value = box.get('users_directory_complete');
      if (value is bool) return value;
      return true;
    });
  }

  Future<void> writeUsersDirectoryComplete(final bool complete) {
    return _withHive(() async {
      final box = Hive.box(_metadataBox);
      await box.put('users_directory_complete', complete);
    });
  }

  Future<int> readInfoCollectionLastUpdate(final String sectionKey) async {
    return readCollectionLastUpdate(sectionKey);
  }

  Future<void> writeInfoCollectionLastUpdate(
      final String sectionKey, final int value) async {
    await writeCollectionLastUpdate(sectionKey, value);
  }

  Future<bool> haveCheckedInfoCollectionUpdates(final String sectionKey) {
    return _withHive(() async {
      final box = Hive.box(_metadataBox);
      final dynamic checkDay = box.get('${sectionKey}_check_date');
      final int today = DateTime.now().day;

      if (checkDay is int && checkDay == today) {
        return true;
      }

      if (checkDay is String && int.tryParse(checkDay) == today) {
        return true;
      }

      await box.put('${sectionKey}_check_date', today);
      return false;
    });
  }

  // * User Profile Images (cross-platform)
  /// Save user profile image bytes to cache
  Future<void> writeUserImage(
      final String userId, final Uint8List imageBytes) async {
    final key = 'user_$userId';
    await _writeCachedImage(key, imageBytes);
  }

  /// Read user profile image bytes from cache
  Future<Uint8List?> readUserImage(final String userId) {
    return _withHive(() async {
      final key = 'user_$userId';
      final box = Hive.box(_imagesCacheBox);
      final dynamic data = box.get(key);
      if (data != null && data is Uint8List) {
        // Update timestamp for LRU
        await _updateAccessTimestamp(key);
        return data;
      }
      return null;
    });
  }

  /// Delete user profile image from cache
  Future<void> deleteUserImage(final String userId) {
    return _withHive(() async {
      final box = Hive.box(_imagesCacheBox);
      await box.delete('user_$userId');
    });
  }

  /// Check if user profile image exists in cache
  Future<bool> hasUserImage(final String userId) {
    return _withHive(() async {
      final box = Hive.box(_imagesCacheBox);
      return box.containsKey('user_$userId');
    });
  }

  /// Clear all cached images
  Future<void> clearAllImages() {
    return _withHive(() async {
      final box = Hive.box(_imagesCacheBox);
      await box.clear();
    });
  }

  // * Media Images Cache
  /// Save media image bytes to cache
  Future<void> writeMediaImage(
      final String mediaKey, final Uint8List imageBytes) async {
    final key = 'media_$mediaKey';
    await _writeCachedImage(key, imageBytes);
  }

  /// Read media image bytes from cache
  Future<Uint8List?> readMediaImage(final String mediaKey) {
    return _withHive(() async {
      final key = 'media_$mediaKey';
      final box = Hive.box(_imagesCacheBox);
      final dynamic data = box.get(key);
      if (data != null && data is Uint8List) {
        // Update timestamp for LRU
        await _updateAccessTimestamp(key);
        return data;
      }
      return null;
    });
  }

  /// Delete media image from cache
  Future<void> deleteMediaImage(final String mediaKey) {
    return _withHive(() async {
      final box = Hive.box(_imagesCacheBox);
      await box.delete('media_$mediaKey');
    });
  }

  /// Check if media image exists in cache
  Future<bool> hasMediaImage(final String mediaKey) {
    return _withHive(() async {
      final box = Hive.box(_imagesCacheBox);
      return box.containsKey('media_$mediaKey');
    });
  }

  // * Video Thumbnails Cache
  /// Save video thumbnail bytes to cache
  Future<void> writeVideoThumbnail(final String postId, final String videoKey,
      final Uint8List imageBytes) async {
    final key = 'video_${postId}_$videoKey';
    await _writeCachedImage(key, imageBytes);
  }

  /// Read video thumbnail bytes from cache
  Future<Uint8List?> readVideoThumbnail(
      final String postId, final String videoKey) {
    return _withHive(() async {
      final key = 'video_${postId}_$videoKey';
      final box = Hive.box(_imagesCacheBox);
      final dynamic data = box.get(key);
      if (data != null && data is Uint8List) {
        // Update timestamp for LRU
        await _updateAccessTimestamp(key);
        return data;
      }
      return null;
    });
  }

  /// Delete video thumbnail from cache
  Future<void> deleteVideoThumbnail(
      final String postId, final String videoKey) {
    return _withHive(() async {
      final box = Hive.box(_imagesCacheBox);
      await box.delete('video_${postId}_$videoKey');
    });
  }

  /// Check if video thumbnail exists in cache
  Future<bool> hasVideoThumbnail(final String postId, final String videoKey) {
    return _withHive(() async {
      final box = Hive.box(_imagesCacheBox);
      return box.containsKey('video_${postId}_$videoKey');
    });
  }

  // * Cache Management & LRU Implementation

  /// Internal method to write cached image with quota management
  Future<void> _writeCachedImage(String key, Uint8List imageBytes) {
    return _withHive(() async {
      try {
        // Check cache size before writing
        final currentSize = await getCurrentCacheSize();
        final newItemSize = imageBytes.length;

        // If adding this would exceed limit, evict old entries
        if (currentSize + newItemSize > maxCacheSizeBytes) {
          debugPrint(
              'Cache size would exceed limit (${(currentSize + newItemSize) / 1024 / 1024}MB). Evicting old entries...');
          await _evictLeastRecentlyUsed();
        }

        final box = Hive.box(_imagesCacheBox);
        await box.put(key, imageBytes);
        await _updateAccessTimestamp(key);
      } catch (e) {
        if (HiveIndexedDbErrors.shouldReopen(e)) {
          rethrow;
        }
        // Handle QuotaExceededError on web
        if (e.toString().contains('QuotaExceeded') ||
            e.toString().contains('quota') ||
            e.toString().contains('storage')) {
          debugPrint('Storage quota exceeded! Clearing cache and retrying...');
          await _evictLeastRecentlyUsed(forceEviction: true);

          // Retry once after eviction
          try {
            final box = Hive.box(_imagesCacheBox);
            await box.put(key, imageBytes);
            await _updateAccessTimestamp(key);
          } catch (retryError) {
            debugPrint(
                'Failed to write cache even after eviction: $retryError');
            rethrow;
          }
        } else {
          debugPrint('Error writing cached image: $e');
          rethrow;
        }
      }
    });
  }

  /// Update the access timestamp for LRU tracking
  Future<void> _updateAccessTimestamp(String key) async {
    final timestampsBox = Hive.box(_cacheTimestampsBox);
    await timestampsBox.put(key, DateTime.now().millisecondsSinceEpoch);
  }

  /// Evict least recently used cache entries
  Future<void> _evictLeastRecentlyUsed({bool forceEviction = false}) async {
    final box = Hive.box(_imagesCacheBox);
    final timestampsBox = Hive.box(_cacheTimestampsBox);

    if (box.isEmpty) return;

    // Get all keys with their timestamps
    final Map<String, int> keyTimestamps = {};
    for (final key in box.keys) {
      final timestamp = timestampsBox.get(key);
      if (timestamp != null && timestamp is int) {
        keyTimestamps[key.toString()] = timestamp;
      } else {
        // If no timestamp, consider it very old
        keyTimestamps[key.toString()] = 0;
      }
    }

    // Sort by timestamp (oldest first)
    final sortedKeys = keyTimestamps.keys.toList()
      ..sort((a, b) => keyTimestamps[a]!.compareTo(keyTimestamps[b]!));

    // Calculate how many to remove
    int numToRemove;
    if (forceEviction) {
      // Remove 50% when forced (quota exceeded)
      numToRemove = (sortedKeys.length * 0.5).ceil();
    } else {
      // Remove configured percentage
      numToRemove = (sortedKeys.length * evictionPercentage).ceil();
    }

    numToRemove = numToRemove.clamp(1, sortedKeys.length);

    final keysToRemove = sortedKeys.take(numToRemove).toList();

    debugPrint(
        'Evicting $numToRemove cache entries (${forceEviction ? "forced" : "normal"})');

    // Remove from both boxes
    await box.deleteAll(keysToRemove);
    await timestampsBox.deleteAll(keysToRemove);

    final newSize = await getCurrentCacheSize();
    debugPrint(
        'Cache size after eviction: ${(newSize / 1024 / 1024).toStringAsFixed(2)}MB');
  }

  /// Get current cache size in bytes
  Future<int> getCurrentCacheSize() {
    return _withHive(() async {
      final box = Hive.box(_imagesCacheBox);
      int totalSize = 0;

      for (final key in box.keys) {
        final data = box.get(key);
        if (data != null && data is Uint8List) {
          totalSize += data.length;
        }
      }

      return totalSize;
    });
  }

  /// Get cache statistics
  Future<Map<String, dynamic>> getCacheStats() {
    return _withHive(() async {
      final totalSize = await getCurrentCacheSize();
      final box = Hive.box(_imagesCacheBox);
      final timestampsBox = Hive.box(_cacheTimestampsBox);
      final itemCount = box.length;

      // Count by type
      int userImages = 0;
      int mediaImages = 0;
      int videoThumbnails = 0;

      for (final key in box.keys) {
        final keyStr = key.toString();
        if (keyStr.startsWith('user_')) {
          userImages++;
        } else if (keyStr.startsWith('media_')) {
          mediaImages++;
        } else if (keyStr.startsWith('video_')) {
          videoThumbnails++;
        }
      }

      return {
        'totalSizeBytes': totalSize,
        'totalSizeMB': totalSize / 1024 / 1024,
        'itemCount': itemCount,
        'userImages': userImages,
        'mediaImages': mediaImages,
        'videoThumbnails': videoThumbnails,
        'maxSizeMB': maxCacheSizeBytes / 1024 / 1024,
        'percentageUsed': (totalSize / maxCacheSizeBytes) * 100,
        'timestampTracking': timestampsBox.length,
      };
    });
  }

  /// Clear all cached images and timestamps
  Future<void> clearImageCache() {
    return _withHive(() async {
      final box = Hive.box(_imagesCacheBox);
      final timestampsBox = Hive.box(_cacheTimestampsBox);
      await box.clear();
      await timestampsBox.clear();
      debugPrint('Image cache cleared');
    });
  }

  /// Remove old entries if cache is getting close to limit
  Future<void> performCacheMaintenance() async {
    final currentSize = await getCurrentCacheSize();

    if (currentSize > warningCacheSizeBytes) {
      debugPrint(
          'Cache size approaching limit (${(currentSize / 1024 / 1024).toStringAsFixed(2)}MB). Performing maintenance...');
      await _withHive(() => _evictLeastRecentlyUsed());
    }
  }

  List<T> _readAllInfoRecords<T>(final Box<dynamic> box,
      final T Function(String id, Map<String, dynamic> data) fromMap) {
    final List<T> results = <T>[];

    for (final key in box.keys) {
      final dynamic data = box.get(key);
      if (data is Map) {
        try {
          results.add(fromMap(key.toString(), Map<String, dynamic>.from(data)));
        } catch (e) {
          debugPrint('Error deserializing info cache entry $key: $e');
        }
      }
    }

    return results;
  }
}
