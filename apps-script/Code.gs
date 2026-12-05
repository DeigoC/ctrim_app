/**
 * Public image upload for the CTRIM web app.
 *
 * Script properties (Project settings → Script properties):
 *   FOLDER_ID      Drive root for every user-uploaded file
 *   UPLOAD_SECRET  shared secret the web app sends in the JSON body
 *
 * Tree: FOLDER_ID / {user folder} / {yyyy-mm} / files
 *
 * Flutter web posts a JSON string with Content-Type: text/plain.
 * Apps Script web apps do not answer OPTIONS, so application/json
 * would be blocked by the browser before this function runs.
 *
 * doPost actions:
 *   ensureFolder — create a child under a parent (defaults to FOLDER_ID)
 *   upload (default) — create a shared file in folderId
 *
 * doGet — list images in folderId (newest first, capped)
 *
 * Any folderId must sit under FOLDER_ID (root or a descendant). The script
 * does not decide which user may use which folder; the app does.
 */

var MAX_UPLOAD_BYTES = 15 * 1024 * 1024;
var LIST_LIMIT = 50;
var MAX_PARENT_WALK = 20;
var ALLOWED_MIME = {
  'image/jpeg': true,
  'image/png': true,
  'image/webp': true,
  'image/gif': true
};

function doPost(e) {
  try {
    if (!e || !e.postData || !e.postData.contents) {
      return jsonResponse_({ success: false, error: 'Empty request.' });
    }
    var body = JSON.parse(e.postData.contents);
    if (!secretMatches_(body.secret)) {
      return jsonResponse_({ success: false, error: 'Unauthorized.' });
    }

    var action = String(body.action || 'upload').trim();
    if (action === 'ensureFolder') {
      return ensureFolderResponse_(body);
    }
    if (action !== 'upload') {
      return jsonResponse_({ success: false, error: 'Unknown action.' });
    }
    return uploadResponse_(body);
  } catch (err) {
    return jsonResponse_({ success: false, error: errorMessage_(err) });
  }
}

function doGet(e) {
  try {
    var params = e && e.parameter ? e.parameter : {};
    if (!secretMatches_(params.secret)) {
      return jsonResponse_({ success: false, error: 'Unauthorized.' });
    }

    var folderId = String(params.folderId || '').trim();
    if (!folderId) {
      return jsonResponse_({ success: false, error: 'Missing folderId.' });
    }
    var folder = folderUnderRoot_(folderId);

    var iterator = folder.getFiles();
    var images = [];
    while (iterator.hasNext()) {
      var file = iterator.next();
      if (!ALLOWED_MIME[file.getMimeType()]) continue;
      var created = file.getDateCreated();
      images.push({
        fileId: file.getId(),
        name: file.getName(),
        url: publicImageUrl_(file.getId()),
        createdTime: created.toISOString(),
        createdMs: created.getTime()
      });
    }
    images.sort(function(a, b) {
      return b.createdMs - a.createdMs;
    });
    if (images.length > LIST_LIMIT) {
      images = images.slice(0, LIST_LIMIT);
    }
    var files = images.map(function(item) {
      return {
        fileId: item.fileId,
        name: item.name,
        url: item.url,
        createdTime: item.createdTime
      };
    });
    return jsonResponse_({ success: true, files: files });
  } catch (err) {
    return jsonResponse_({ success: false, error: errorMessage_(err) });
  }
}

function ensureFolderResponse_(body) {
  var name = String(body.name || '').trim();
  if (!name) {
    return jsonResponse_({ success: false, error: 'Missing folder name.' });
  }
  var parentId = String(body.parentFolderId || '').trim();
  var parent = parentId ? folderUnderRoot_(parentId) : rootFolder_();
  var folder = parent.createFolder(safeFolderName_(name));
  var id = folder.getId();
  return jsonResponse_({
    success: true,
    folderId: id,
    url: folderUrl_(id),
    name: folder.getName()
  });
}

function uploadResponse_(body) {
  var fileName = String(body.fileName || '').trim();
  var mimeType = String(body.mimeType || '').trim().toLowerCase();
  var base64 = stripDataUrl_(body.base64);
  var folderId = String(body.folderId || '').trim();
  if (!fileName || !mimeType || !base64) {
    return jsonResponse_({
      success: false,
      error: 'Missing fileName, mimeType, or base64.'
    });
  }
  if (!folderId) {
    return jsonResponse_({ success: false, error: 'Missing folderId.' });
  }
  if (!ALLOWED_MIME[mimeType]) {
    return jsonResponse_({ success: false, error: 'Unsupported image type.' });
  }

  var bytes = Utilities.base64Decode(base64);
  if (!bytes || bytes.length === 0) {
    return jsonResponse_({ success: false, error: 'Empty image.' });
  }
  if (bytes.length > MAX_UPLOAD_BYTES) {
    return jsonResponse_({ success: false, error: 'File is over 15 MB.' });
  }

  var folder = folderUnderRoot_(folderId);
  var blob = Utilities.newBlob(bytes, mimeType, safeFileName_(fileName));
  var file = folder.createFile(blob);
  file.setSharing(DriveApp.Access.ANYONE_WITH_LINK, DriveApp.Permission.VIEW);
  var id = file.getId();
  return jsonResponse_({
    success: true,
    fileId: id,
    url: publicImageUrl_(id),
    name: file.getName()
  });
}

function rootFolderId_() {
  var folderId = PropertiesService.getScriptProperties().getProperty('FOLDER_ID');
  if (!folderId) {
    throw new Error('Upload folder is not configured.');
  }
  return folderId;
}

function rootFolder_() {
  return DriveApp.getFolderById(rootFolderId_());
}

/**
 * Returns the folder when it is FOLDER_ID or a descendant.
 * Walks parents with a depth cap so month folders (and deeper nests) work.
 */
function folderUnderRoot_(folderId) {
  var id = String(folderId || '').trim();
  if (!id) {
    throw new Error('Missing folderId.');
  }
  var rootId = rootFolderId_();
  if (id === rootId) {
    return DriveApp.getFolderById(id);
  }
  if (!isUnderRoot_(id, rootId)) {
    throw new Error('Folder is outside the upload root.');
  }
  return DriveApp.getFolderById(id);
}

function isUnderRoot_(folderId, rootId) {
  var current;
  try {
    current = DriveApp.getFolderById(folderId);
  } catch (err) {
    throw new Error('Folder was not found.');
  }
  var depth = 0;
  while (depth < MAX_PARENT_WALK) {
    var parents = current.getParents();
    if (!parents.hasNext()) {
      return false;
    }
    var parent = parents.next();
    if (parent.getId() === rootId) {
      return true;
    }
    current = parent;
    depth++;
  }
  return false;
}

function secretMatches_(provided) {
  var expected = PropertiesService.getScriptProperties().getProperty('UPLOAD_SECRET') || '';
  if (!expected) return false;
  var given = String(provided == null ? '' : provided);
  var length = Math.max(expected.length, given.length);
  var mismatch = expected.length === given.length ? 0 : 1;
  for (var i = 0; i < length; i++) {
    var expectedCode = i < expected.length ? expected.charCodeAt(i) : 0;
    var givenCode = i < given.length ? given.charCodeAt(i) : 0;
    mismatch |= expectedCode ^ givenCode;
  }
  return mismatch === 0;
}

function stripDataUrl_(value) {
  var text = String(value || '').replace(/\s/g, '');
  var marker = 'base64,';
  var index = text.indexOf(marker);
  if (index !== -1) return text.substring(index + marker.length);
  return text;
}

function safeFileName_(name) {
  var cleaned = String(name || '')
    .replace(/[\\/:*?"<>|]/g, '_')
    .replace(/\s+/g, ' ')
    .trim();
  if (!cleaned || cleaned === '.' || cleaned === '..') cleaned = 'photo.jpg';
  if (cleaned.length > 120) cleaned = cleaned.substring(0, 120);
  return cleaned;
}

function safeFolderName_(name) {
  var cleaned = String(name || '')
    .replace(/[\\/:*?"<>|]/g, '_')
    .replace(/\s+/g, ' ')
    .trim();
  if (!cleaned || cleaned === '.' || cleaned === '..') cleaned = 'folder';
  if (cleaned.length > 100) cleaned = cleaned.substring(0, 100);
  return cleaned;
}

function publicImageUrl_(fileId) {
  return 'https://lh3.googleusercontent.com/d/' + fileId;
}

function folderUrl_(folderId) {
  return 'https://drive.google.com/drive/folders/' + folderId;
}

function jsonResponse_(payload) {
  return ContentService.createTextOutput(JSON.stringify(payload))
    .setMimeType(ContentService.MimeType.JSON);
}

function errorMessage_(err) {
  if (err && err.message) return String(err.message);
  return String(err || 'Upload failed.');
}
