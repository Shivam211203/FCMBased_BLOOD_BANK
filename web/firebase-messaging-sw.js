/* eslint-disable no-undef */
// Firebase Messaging service worker for Flutter web

importScripts('https://www.gstatic.com/firebasejs/9.22.2/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/9.22.2/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyAWLstYq90MI7DQ7-gQB1epIG6ku9nWwcA',
  appId: '1:1087455660243:web:58cc1914dbf44c04bf6c26',
  messagingSenderId: '1087455660243',
  projectId: 'jne2jpo4bnc2j9aq7zb24b12f2fip8',
});

const messaging = firebase.messaging();

// Handle background messages
messaging.onBackgroundMessage((payload) => {
  const title = payload.notification?.title || 'Blood Bank Alert';
  const options = {
    body: payload.notification?.body || 'You have a new notification',
    icon: '/icons/Icon-192.png',
    badge: '/icons/Icon-192.png',
    data: payload.data || {},
  };
  self.registration.showNotification(title, options);
});
