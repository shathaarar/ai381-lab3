import json
from collections import Counter
from pathlib import Path


def test_golden_set_meets_lab_requirements():
    path = Path(__file__).resolve().parents[1] / "eval" / "golden.jsonl"
    rows = [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines() if line.strip()]
    assert len(rows) >= 20
    assert len({row["id"] for row in rows}) == len(rows)
    assert sum(row["lang"] == "ar" for row in rows) >= 5
    assert {"rag", "tool", "refusal"} <= set(Counter(row["type"] for row in rows))
    assert all(row["question"] and row["expected"] for row in rows)
