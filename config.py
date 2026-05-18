import logging
import os
from dataclasses import dataclass, field

from dotenv import load_dotenv


load_dotenv()

TRUE_VALUES = {"1", "true", "yes", "on"}
DEFAULT_AUDIO_EXTENSIONS = {
    ".flac",
    ".m4a",
    ".mp3",
    ".mp4",
    ".mpeg",
    ".mpga",
    ".oga",
    ".ogg",
    ".wav",
    ".webm",
}


def get_bool_env(name: str, default: bool) -> bool:
    raw_value = os.getenv(name)
    if raw_value is None:
        return default
    return raw_value.lower() in TRUE_VALUES


def get_int_env(name: str, default: int) -> int:
    raw_value = os.getenv(name)
    if raw_value is None:
        return default
    try:
        return int(raw_value)
    except ValueError:
        return default


@dataclass(frozen=True)
class Settings:
    openai_api_key: str | None = os.getenv("OPENAI_API_KEY")
    transcription_model: str = os.getenv("OPENAI_TRANSCRIPTION_MODEL", "gpt-4o-mini-transcribe")
    analysis_model: str = os.getenv("OPENAI_ANALYSIS_MODEL", "gpt-4.1-nano")
    log_level: str = os.getenv("LOG_LEVEL", "INFO").upper()
    log_outputs: bool = get_bool_env("LOG_OUTPUTS", True)
    log_output_max_chars: int = get_int_env("LOG_OUTPUT_MAX_CHARS", 12000)
    supported_audio_extensions: frozenset[str] = field(
        default_factory=lambda: frozenset(DEFAULT_AUDIO_EXTENSIONS)
    )


settings = Settings()


def configure_logging() -> None:
    logging.basicConfig(
        level=settings.log_level,
        format="%(asctime)s %(levelname)s [%(name)s] %(message)s",
    )
    logging.getLogger("meeting_summary").setLevel(settings.log_level)


def truncate_for_log(value: str) -> str:
    if len(value) <= settings.log_output_max_chars:
        return value
    truncated_chars = len(value) - settings.log_output_max_chars
    return f"{value[:settings.log_output_max_chars]}... [truncated {truncated_chars} chars]"
