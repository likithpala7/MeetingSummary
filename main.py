import logging
import os
import uuid
from contextlib import asynccontextmanager

from fastapi import FastAPI, File, HTTPException, UploadFile

from config import configure_logging, settings
from schemas import AnalyzeResponse, AnalyzeTranscriptRequest
from services.analysis import analyze_transcript
from services.openai_client import get_openai_client
from services.transcription import transcribe_audio


configure_logging()
logger = logging.getLogger("meeting_summary")


@asynccontextmanager
async def lifespan(app: FastAPI):
    logger.info(
        "app_started transcription_model=%s analysis_model=%s openai_key_configured=%s log_outputs=%s",
        settings.transcription_model,
        settings.analysis_model,
        bool(settings.openai_api_key),
        settings.log_outputs,
    )
    yield
    logger.info("app_stopped")


app = FastAPI(title="Meeting Summary MVP", lifespan=lifespan)


@app.get("/health")
def health() -> dict:
    return {"ok": True}


@app.post("/analyze", response_model=AnalyzeResponse)
async def analyze(file: UploadFile = File(...)) -> AnalyzeResponse:
    request_id = uuid.uuid4().hex[:8]
    extension = os.path.splitext(file.filename or "")[1].lower()
    logger.info(
        "analyze_request_started request_id=%s filename=%s content_type=%s",
        request_id,
        file.filename,
        file.content_type,
    )

    if (
        file.content_type
        and not file.content_type.startswith("audio/")
        and extension not in settings.supported_audio_extensions
    ):
        logger.warning(
            "invalid_upload request_id=%s filename=%s content_type=%s extension=%s",
            request_id,
            file.filename,
            file.content_type,
            extension,
        )
        raise HTTPException(status_code=400, detail="Upload an audio file.")

    try:
        openai_client = get_openai_client()
        transcript = transcribe_audio(openai_client, file, request_id)
        analysis = analyze_transcript(openai_client, transcript, request_id)
        logger.info("analyze_request_completed request_id=%s", request_id)
        return AnalyzeResponse(transcript=transcript, analysis=analysis)
    except HTTPException:
        raise
    except Exception as exc:
        logger.exception("analyze_request_failed request_id=%s", request_id)
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@app.post("/analyze-transcript", response_model=AnalyzeResponse)
async def analyze_transcript_endpoint(payload: AnalyzeTranscriptRequest) -> AnalyzeResponse:
    request_id = uuid.uuid4().hex[:8]
    transcript = payload.transcript.strip()
    logger.info(
        "analyze_transcript_request_started request_id=%s transcript_chars=%s",
        request_id,
        len(transcript),
    )

    if not transcript:
        raise HTTPException(status_code=400, detail="Transcript cannot be empty.")

    try:
        openai_client = get_openai_client()
        analysis = analyze_transcript(openai_client, transcript, request_id)
        logger.info("analyze_transcript_request_completed request_id=%s", request_id)
        return AnalyzeResponse(transcript=transcript, analysis=analysis)
    except HTTPException:
        raise
    except Exception as exc:
        logger.exception("analyze_transcript_request_failed request_id=%s", request_id)
        raise HTTPException(status_code=500, detail=str(exc)) from exc
