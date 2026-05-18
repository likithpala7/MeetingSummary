import json
import sys
from pathlib import Path
from urllib import error, request


BASE_URL = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8000"
TRANSCRIPT_DIR = Path(__file__).resolve().parents[1] / "evals" / "transcripts"


def post_transcript(transcript: str) -> dict:
    payload = json.dumps({"transcript": transcript}).encode("utf-8")
    req = request.Request(
        f"{BASE_URL.rstrip('/')}/analyze-transcript",
        data=payload,
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with request.urlopen(req, timeout=90) as response:
        return json.loads(response.read().decode("utf-8"))


def main() -> int:
    failures = 0
    for path in sorted(TRANSCRIPT_DIR.glob("*.json")):
        case = json.loads(path.read_text(encoding="utf-8"))
        try:
            result = post_transcript(case["transcript"])
        except error.URLError as exc:
            print(f"{case['name']}: request failed: {exc}")
            return 1

        analysis = result["analysis"]
        expected = case["expected"]
        checks = {
            "tasks": len(analysis["tasks"]) >= expected["min_tasks"],
            "decisions": len(analysis["decisions"]) >= expected["min_decisions"],
            "open_questions": len(analysis["open_questions"]) >= expected["min_open_questions"],
        }
        passed = all(checks.values())
        status = "PASS" if passed else "FAIL"
        print(
            f"{status} {case['name']}: "
            f"tasks={len(analysis['tasks'])}, "
            f"decisions={len(analysis['decisions'])}, "
            f"open_questions={len(analysis['open_questions'])}"
        )
        if not passed:
            failures += 1
            print(json.dumps(analysis, indent=2))

    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
