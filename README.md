# Meeting Summary MVP

Minimal FastAPI backend that accepts an audio file at `/analyze`, transcribes it, sends the transcript to an LLM, and returns structured JSON with tasks, decisions, and open questions.

Default models are set for low-cost MVP testing:

- `gpt-4o-mini-transcribe` for speech-to-text
- `gpt-4.1-nano` for structured task extraction

## Project Structure

```text
main.py                  FastAPI app, routes, request validation
config.py                Environment settings, logging setup, log helpers
schemas.py               Pydantic request/response and analysis models
services/openai_client.py OpenAI client creation
services/transcription.py Audio transcription service
services/analysis.py     Transcript-to-structured-JSON service
ios/ConversationCapture  Native SwiftUI capture app
```

## Setup

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
# Edit .env and set OPENAI_API_KEY
uvicorn main:app --reload
```

## Test

```powershell
curl.exe -X POST "http://127.0.0.1:8000/analyze" `
  -F "file=@C:\path\to\conversation.mp3"
```

To test prompt quality without uploading audio:

```powershell
curl.exe -X POST "http://127.0.0.1:8000/analyze-transcript" `
  -H "Content-Type: application/json" `
  -d '{ "transcript": "Manager: Can you send the PCI update by Friday?\nEngineer: Yes, I will send it tomorrow." }'
```

Run the transcript eval harness:

```powershell
python scripts\run_transcript_evals.py http://127.0.0.1:8000
```

## Logs

The app logs key pipeline events to the terminal where `uvicorn` is running:

- request start and completion
- uploaded audio metadata and byte size
- transcription model, duration, and transcript length
- analysis model, duration, extracted item counts, and token usage when available
- transcription output and structured analysis output when `LOG_OUTPUTS=true`
- validation errors and unexpected failures

Set `LOG_LEVEL=DEBUG`, `INFO`, `WARNING`, or `ERROR` in `.env` to control verbosity.

Conversation content can be sensitive. Set `LOG_OUTPUTS=false` to stop logging transcripts and analysis JSON. Use `LOG_OUTPUT_MAX_CHARS` to cap long outputs.

The response shape is:

```json
{
  "transcript": "...",
  "analysis": {
    "tasks": [
      {
        "task": "Send revised proposal",
        "owner": "Maya",
        "deadline": "Friday"
      }
    ],
    "decisions": [
      "Use async validation jobs"
    ],
    "open_questions": [
      "What rollback strategy should be used?"
    ]
  }
}
```
