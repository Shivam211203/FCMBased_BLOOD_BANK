const express = require('express');
const cors = require('cors');
const admin = require('firebase-admin');
require('dotenv').config();

const app = express();
app.use(cors());
app.use(express.json());

// Initialize Admin SDK
const credPath = process.env.GOOGLE_APPLICATION_CREDENTIALS;
if (!credPath) {
  console.error('Set GOOGLE_APPLICATION_CREDENTIALS in .env');
  process.exit(1);
}
admin.initializeApp({
  credential: admin.credential.cert(require(credPath)),
});
const messaging = admin.messaging();

const PORT = process.env.PORT || 3000;
const DEFAULT_TOPIC = process.env.DEFAULT_TOPIC || 'alerts';

function buildNotification({ title, body, data }) {
  return {
    notification: { title, body },
    android: { priority: 'high', notification: { channelId: 'alerts' } },
    data: data || {},
  };
}

app.get('/', (_, res) => res.json({ ok: true, msg: 'FCM server alive' }));

app.post('/send/topic', async (req, res) => {
  try {
    const { topic = DEFAULT_TOPIC, title = 'Hello', body = 'From Node server', data } = req.body || {};
    const id = await messaging.send({ topic, ...buildNotification({ title, body, data }) });
    res.json({ ok: true, id });
  } catch (e) {
    res.status(500).json({ ok: false, error: e.message });
  }
});

app.post('/send/token', async (req, res) => {
  try {
    const { token, title = 'Hello', body = 'Direct message', data } = req.body || {};
    if (!token) return res.status(400).json({ ok: false, error: 'token is required' });
    const id = await messaging.send({ token, ...buildNotification({ title, body, data }) });
    res.json({ ok: true, id });
  } catch (e) {
    res.status(500).json({ ok: false, error: e.message });
  }
});

// Send an alert when server starts
async function sendStartupAlert() {
  try {
    const id = await messaging.send({
      topic: DEFAULT_TOPIC,
      notification: { title: 'Blood Supply Expiring', body: 'Please check your stock some of them are expiring soon' },
      android: { priority: 'high', notification: { channelId: 'alerts' } },
      data: { kind: 'server_start', ts: Date.now().toString() },
    });
    console.log('Startup alert sent:', id);
  } catch (e) {
    console.warn('Startup alert failed:', e.message);
  }
}

app.listen(PORT, async () => {
  console.log(`Server listening on http://localhost:${PORT}`);
  await sendStartupAlert();
});
