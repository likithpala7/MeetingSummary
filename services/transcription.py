import logging
import os
import tempfile
import time

from fastapi import UploadFile
from openai import OpenAI

from config import settings, truncate_for_log


logger = logging.getLogger("meeting_summary")


def transcribe_audio(client: OpenAI, audio_file: UploadFile, request_id: str) -> str:
    suffix = os.path.splitext(audio_file.filename or "")[1] or ".mp3"
    audio_bytes = audio_file.file.read()

    logger.info(
        "transcription_started request_id=%s model=%s filename=%s content_type=%s bytes=%s",
        request_id,
        settings.transcription_model,
        audio_file.filename,
        audio_file.content_type,
        len(audio_bytes),
    )

    with tempfile.NamedTemporaryFile(delete=False, suffix=suffix) as tmp:
        tmp.write(audio_bytes)
        tmp_path = tmp.name

    try:
        started_at = time.perf_counter()
        with open(tmp_path, "rb") as audio:
            transcription = client.audio.transcriptions.create(
                model=settings.transcription_model,
                file=audio,
            )
        elapsed = time.perf_counter() - started_at
        logger.info(
            "transcription_completed request_id=%s duration_seconds=%.2f transcript_chars=%s",
            request_id,
            elapsed,
            len(transcription.text),
        )
        if settings.log_outputs:
            logger.info(
                "transcription_output request_id=%s transcript=%s",
                request_id,
                truncate_for_log(transcription.text),
            )
        return transcription.text
    finally:
        os.unlink(tmp_path)
