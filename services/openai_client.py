import logging

from fastapi import HTTPException
from openai import OpenAI

from config import settings


logger = logging.getLogger("meeting_summary")


def get_openai_client() -> OpenAI:
    if not settings.openai_api_key:
        logger.error("openai_api_key_missing")
        raise HTTPException(status_code=500, detail="OPENAI_API_KEY is not set.")
    return OpenAI(api_key=settings.openai_api_key)
