# 📞 Flutter WebRTC + Odoo 18 Multi-Module Setup Guide

A complete production-ready setup for a real-time communication system.

---

## 1. ⚙️ Prerequisites

- **Flutter**: Ensure latest stable version is installed.
- **Node.js**: Required for the signaling server.
- **Odoo 18**: Installed instance (community or enterprise).
- **Firebase**: Project setup for FCM (Cloud Messaging).

---

## 2. ⚡ Signaling Server (Node.js)

The signaling server handles the "handshake" between users.

1. Go to the `server/` directory.
2. Update the `PORT` in `index.js` if necessary.
3. Run: `npm install`
4. Start: `node index.js` (or `npm start` if added to scripts).

---

## 3. 🧾 Odoo 18 Custom Module

Odoo manages users and call logs via JSON-RPC/routes.

1. Copy the `odoo/webrtc_integration/` folder to your Odoo `addons` path.
2. Update your `odoo.conf` to include this path.
3. Login as Admin → **Apps** → **Update App List**.
4. Search for "WebRTC Integration" and **Install**.
5. Flutter will connect to: `https://your-odoo.com/webrtc/login`

---

## 4. 📱 Flutter App Setup

Clean architecture with GetX and WebRTC.

1. Go to the `client/` directory.
2. Run: `flutter pub get`
3. Update API endpoints:
   - `OdooService`: Update `baseUrl`.
   - `SignalingService`: Update `serverUrl` (IP of your Node.js server).
4. **Android Setup**:
   - Add `PERMISSION_CAMERA`, `RECORD_AUDIO`, `MODIFY_AUDIO_SETTINGS` to `AndroidManifest.xml`.
   - Download `google-services.json` from Firebase and place in `android/app/`.
5. **iOS Setup**:
   - Add `NSCameraUsageDescription` and `NSMicrophoneUsageDescription` to `Info.plist`.
   - Download `GoogleService-Info.plist` and place in `Runner/`.

---

## 🏗️ Architecture

- **Odoo Service**: Handles authentication, user sync, and call log persistence.
- **Signaling Service**: Managed by Socket.io, exchanges WebRTC session descriptions (SDP) and ICE candidates.
- **Call Controller**: Core WebRTC logic (PeerConnection, Streams, Screen Sharing).
- **Notification Service**: FCM for background incoming calls.

---

## 🔒 Production Considerations

1. **TURN Server**: For 100% reliability, you MUST use a TURN server (e.g., Coturn). Add it to `iceServers` in `CallController.dart`.
2. **Foreground Service**: On Android, use a "Foreground Service" for ongoing calls to prevent the OS from killing the app process.
3. **App Lifecycle**: Handle app background/foreground transitions by modifying the socket connection state.
4. **Error Handling**: Currently simplified; implement retry logic for socket disconnections.
