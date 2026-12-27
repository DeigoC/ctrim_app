// Firebase Cloud Messaging Service Worker for Web Push Notifications
importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.7.0/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyCqZuLrFFe8IB3s-eNt_wNhev__jw9-sj8',
  authDomain: 'ctrim-8b49b.firebaseapp.com',
  projectId: 'ctrim-8b49b',
  storageBucket: 'ctrim-8b49b.appspot.com',
  messagingSenderId: '92089281469',
  appId: '1:92089281469:web:4b511a3216878d527680d4',
  measurementId: 'G-12R3WV90ZL',
});

function hasNavigableTarget(data) {
  return !!(data && (data.PostID || data.InfoPage || data.SurveyID || data.Devotional));
}

// FCM auto-displayed (notification+data) clicks wrap custom keys under FCM_MSG.
function extractAppData(notificationData) {
  if (!notificationData || typeof notificationData !== 'object') {
    return {};
  }
  if (hasNavigableTarget(notificationData)) {
    return notificationData;
  }
  const fcm = notificationData.FCM_MSG;
  if (fcm && typeof fcm === 'object') {
    if (fcm.data && typeof fcm.data === 'object' && hasNavigableTarget(fcm.data)) {
      return fcm.data;
    }
    if (hasNavigableTarget(fcm)) {
      return fcm;
    }
  }
  return notificationData;
}

function targetUrlFromData(data) {
  const origin = self.location.origin;
  if (data.PostID) {
    return `${origin}/post/${encodeURIComponent(data.PostID)}`;
  }
  if (data.InfoPage) {
    return `${origin}/info/${encodeURIComponent(data.InfoPage)}`;
  }
  if (data.SurveyID) {
    const path = `${origin}/personal/surveys/${encodeURIComponent(data.SurveyID)}`;
    const review = String(data.SurveyReview || '').trim().toLowerCase();
    return review === '1' || review === 'true' ? `${path}?review=1` : path;
  }
  const devotionals = String(data.Devotional || '').trim().toLowerCase();
  if (devotionals === '1' || devotionals === 'true') {
    return `${origin}/personal/devotionals`;
  }
  return '';
}

// FCM may leave the deep link only on fcmOptions.link. Keep the path on this origin.
function sameOriginClickUrl(link) {
  if (!link || typeof link !== 'string') {
    return '';
  }
  try {
    const parsed = new URL(link, self.location.origin);
    return `${self.location.origin}${parsed.pathname}${parsed.search}`;
  } catch (e) {
    return '';
  }
}

function targetUrlFromNotification(notificationData) {
  const data = extractAppData(notificationData);
  const fromData = targetUrlFromData(data);
  if (fromData) {
    return fromData;
  }
  const fcm = notificationData && notificationData.FCM_MSG;
  const link =
    (notificationData && notificationData.fcmOptions && notificationData.fcmOptions.link) ||
    (fcm && fcm.fcmOptions && fcm.fcmOptions.link) ||
    '';
  const fromLink = sameOriginClickUrl(link);
  if (fromLink && fromLink !== `${self.location.origin}/`) {
    return fromLink;
  }
  return '';
}

async function focusClient(client) {
  if (client && 'focus' in client) {
    try {
      return await client.focus();
    } catch (err) {
      console.log('[NOTIF] SW focus failed', err);
    }
  }
  return client;
}

async function openOrNavigate(urlToOpen, data) {
  const clientList = await clients.matchAll({ type: 'window', includeUncontrolled: true });
  for (const client of clientList) {
    if (!client.url.includes(self.location.origin)) {
      continue;
    }
    if (urlToOpen && 'navigate' in client) {
      try {
        // Navigate requires this worker to control the tab. First paint often
        // registers the worker after load, so claim before navigating.
        await clients.claim();
        const navigated = await client.navigate(urlToOpen);
        return focusClient(navigated || client);
      } catch (err) {
        console.log('[NOTIF] SW navigate failed', err);
      }
    }
    client.postMessage({
      type: 'NOTIFICATION_CLICKED',
      data: data,
    });
    return focusClient(client);
  }
  if (urlToOpen && clients.openWindow) {
    return clients.openWindow(urlToOpen);
  }
  if (clients.openWindow) {
    return clients.openWindow(`${self.location.origin}/`);
  }
}

// Must be registered BEFORE firebase.messaging(). FCM's own click handler
// stopImmediatePropagation()s and, with no fcmOptions.link, does nothing.
self.addEventListener('notificationclick', (event) => {
  console.log('[NOTIF] SW notificationclick', event);

  event.stopImmediatePropagation();
  event.notification.close();

  if (event.action === 'close') {
    return;
  }

  const data = extractAppData(event.notification.data);
  const urlToOpen = targetUrlFromNotification(event.notification.data);

  event.waitUntil(openOrNavigate(urlToOpen, data));
});

// First load registers this worker after paint, so the open tab stays
// uncontrolled until claim. WindowClient.navigate requires control.
self.addEventListener('install', (event) => {
  self.skipWaiting();
});
self.addEventListener('activate', (event) => {
  event.waitUntil(self.clients.claim());
});

const messaging = firebase.messaging();

function buildNotificationOptions(payload) {
  const appData = payload.data || {};
  const options = {
    body: payload.notification?.body || appData.body || 'You have a new notification',
    icon: '/icons/Icon-192.png',
    badge: '/icons/Icon-192.png',
    data: appData,
    tag: appData.PostID || appData.InfoPage || appData.SurveyID || appData.Devotional || appData.TestNotif || 'ctrim-notification',
    requireInteraction: false,
    vibrate: [200, 100, 200],
  };

  if (appData.PostID) {
    options.actions = [
      { action: 'open', title: 'View post' },
      { action: 'close', title: 'Dismiss' },
    ];
  } else if (appData.InfoPage) {
    options.actions = [
      { action: 'open', title: 'View page' },
      { action: 'close', title: 'Dismiss' },
    ];
  } else if (appData.SurveyID) {
    options.actions = [
      { action: 'open', title: 'View survey' },
      { action: 'close', title: 'Dismiss' },
    ];
  } else if (appData.Devotional) {
    options.actions = [
      { action: 'open', title: 'View journal' },
      { action: 'close', title: 'Dismiss' },
    ];
  }

  return options;
}

messaging.onBackgroundMessage((payload) => {
  console.log('[NOTIF] SW onBackgroundMessage', payload);

  // When the FCM payload includes a `notification` block, the browser already
  // displays it. Showing again here doubles the banner (common on iOS PWA / Safari).
  if (payload.notification?.title || payload.notification?.body) {
    console.log('[NOTIF] SW skip showNotification — browser handles notification payload');
    return;
  }

  const notificationTitle = payload.data?.title || 'CTRIM App Notification';
  const notificationOptions = buildNotificationOptions(payload);

  return self.registration.showNotification(notificationTitle, notificationOptions)
    .then(() => console.log('[NOTIF] SW showNotification OK:', notificationTitle))
    .catch((err) => console.error('[NOTIF] SW showNotification FAILED:', err, notificationOptions));
});

// Chrome only fires beforeinstallprompt when this worker has a fetch handler.
// Pass the request through. An empty listener is treated as a no-op and ignored.
self.addEventListener('fetch', (event) => {
  if (event.request.cache === 'only-if-cached' && event.request.mode !== 'same-origin') {
    return;
  }
  event.respondWith(fetch(event.request));
});
