from typing import List, Optional

from pydantic import BaseModel, Field


class Task(BaseModel):
    task: str = Field(..., description="Concise action item, ideally 4-8 words.")
    owner: Optional[str] = Field(..., description="Person or speaker role responsible, if inferable.")
    deadline: Optional[str] = Field(..., description="Deadline or due date, if stated.")


class ConversationAnalysis(BaseModel):
    tasks: List[Task] = Field(...)
    decisions: List[str] = Field(...)
    open_questions: List[str] = Field(...)


class AnalyzeTranscriptRequest(BaseModel):
    transcript: str = Field(..., min_length=1, description="Conversation transcript to analyze.")


class AnalyzeResponse(BaseModel):
    transcript: str
    analysis: ConversationAnalysis
