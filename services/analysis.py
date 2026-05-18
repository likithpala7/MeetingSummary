import json
import logging
import time

from openai import OpenAI

from config import settings, truncate_for_log
from schemas import ConversationAnalysis


logger = logging.getLogger("meeting_summary")


def analyze_transcript(client: OpenAI, transcript: str, request_id: str) -> ConversationAnalysis:
    prompt = f"""
Extract concise meeting intelligence from this informal conversation transcript.

Output contract:
- tasks: concrete action items only.
- decisions: agreed choices or directions.
- open_questions: unresolved questions, strategies, risks, or options that still need clarity.

Task quality rules:
- Make task text concise: usually 4-8 words.
- Prefer short action phrases like "Investigate X vs Y", "Check X and Y", "Design X approach", or "Send X summary".
- Remove filler like "whether", "current", "during peak hours", and long background clauses unless needed for meaning.
- Do not include evidence, status, explanations, or full sentences in task text.
- Do not create a task for vague exploratory strategy talk such as "think about options" when the actual decision/strategy is still unresolved. Put that in open_questions instead.

Ownership rules:
- Speaker labels count as valid owners, for example "Engineer", "Manager", or a named person.
- If a speaker says "I can", "I'll", "I will", "I'll look into", or accepts a request, set owner to that speaker.
- If one speaker asks "can you..." and the next speaker agrees, set owner to the agreeing speaker.
- Do not set owner to a person who is only mentioned as context, such as "Sarah mentioned...".
- Use null only when no responsible speaker or person can be inferred.

Deadline rules:
- Capture explicit deadlines exactly but normalize capitalization, for example "Tomorrow morning" and "Thursday".
- If the task owner promises to do something earlier than the requested deadline, keep the requested deadline unless the promise replaces it.
- Use null if no deadline is stated.

Decision rules:
- A decision is an agreed direction, not just a task. Include it even if follow-up design work remains.
- Keep decisions concise and declarative.

Open question rules:
- Use open_questions for unresolved strategies, risks, or choices.
- Convert speculative prompts like "we may need a rollback strategy" into a question.
- Do not duplicate an item as both a task and an open_question.

Examples:
- "I can pull Grafana metrics and compare consumer lag against API latency." -> task: "Investigate Kafka lag vs API latency", owner: speaker.
- "Let's discuss design options by Thursday." -> task deadline: "Thursday".
- "We should move validation off the synchronous request path." + agreement -> decision: "Move validation off synchronous request path".
- "We may need a rollback strategy. Think about feature flags or shadow traffic." -> open_question: "What rollback strategy should be used?"

Transcript:
{transcript}
"""

    logger.info(
        "analysis_started request_id=%s model=%s transcript_chars=%s",
        request_id,
        settings.analysis_model,
        len(transcript),
    )
    started_at = time.perf_counter()
    completion = client.beta.chat.completions.parse(
        model=settings.analysis_model,
        messages=[
            {
                "role": "system",
                "content": "You extract concise tasks, owners, deadlines, decisions, and open questions into structured JSON.",
            },
            {"role": "user", "content": prompt},
        ],
        response_format=ConversationAnalysis,
        temperature=0,
    )
    elapsed = time.perf_counter() - started_at

    parsed = completion.choices[0].message.parsed
    if parsed is None:
        content = completion.choices[0].message.content
        if not content:
            raise ValueError("LLM returned an empty analysis.")
        parsed = ConversationAnalysis.model_validate(json.loads(content))

    usage = completion.usage
    if usage:
        logger.info(
            "analysis_usage request_id=%s prompt_tokens=%s completion_tokens=%s total_tokens=%s",
            request_id,
            usage.prompt_tokens,
            usage.completion_tokens,
            usage.total_tokens,
        )
    logger.info(
        "analysis_completed request_id=%s duration_seconds=%.2f tasks=%s decisions=%s open_questions=%s",
        request_id,
        elapsed,
        len(parsed.tasks),
        len(parsed.decisions),
        len(parsed.open_questions),
    )
    if settings.log_outputs:
        logger.info(
            "analysis_output request_id=%s analysis=%s",
            request_id,
            truncate_for_log(parsed.model_dump_json()),
        )
    return parsed
