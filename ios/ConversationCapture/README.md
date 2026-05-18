# Conversation Capture iOS

Native SwiftUI MVP for one-tap informal conversation capture.

## What It Does

- Records `.m4a` audio with `AVAudioRecorder`
- Uploads the recording to the FastAPI `POST /analyze` endpoint
- Shows extracted tasks, decisions, and open questions
- Saves processed conversations locally with SQLite via GRDB
- Deletes raw audio after successful processing
- Keeps failed recordings temporarily so you can retry or discard

## Run

1. Open `ConversationCapture.xcodeproj` on your Mac.
2. Let Xcode resolve the GRDB Swift Package dependency.
3. Start the backend:

   ```powershell
   uvicorn main:app --host 0.0.0.0 --port 8000 --reload
   ```

4. In the iOS app, set the backend URL:
   - iOS Simulator on the same machine as the backend: `http://127.0.0.1:8000`
   - Physical iPhone: `http://<backend-machine-lan-ip>:8000`

5. Tap **Start Recording**, then **Stop and Process**.

## Notes

- The app currently allows arbitrary HTTP loads for local MVP testing.
- Before shipping, remove arbitrary HTTP loads and use HTTPS.
- Raw audio is stored only in the temporary directory and deleted after successful analysis.
- Local SQLite data is stored in Application Support.
