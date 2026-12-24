from __future__ import annotations

import json
from pathlib import Path
from typing import Any


class AgriRagService:
    """Lightweight offline agricultural RAG retriever over verified ICAR/KVK/govt snippets."""

    def __init__(self, corpus_path: Path | None = None) -> None:
        default_path = Path(__file__).resolve().parents[2] / "data" / "agri_rag_corpus.json"
        self._path = corpus_path or default_path
        self._docs: list[dict[str, Any]] = []
        if self._path.exists():
            self._docs = json.loads(self._path.read_text(encoding="utf-8"))

    def retrieve(self, query: str, top_k: int = 2) -> list[dict[str, str]]:
        tokens = {t for t in query.lower().split() if len(t) >= 3}
        if not tokens or not self._docs:
            return []
        scored: list[tuple[int, dict[str, Any]]] = []
        for doc in self._docs:
            hay = f"{doc.get('topic', '')} {doc.get('content', '')}".lower()
            hits = sum(1 for tok in tokens if tok in hay)
            if hits > 0:
                scored.append((hits, doc))
        scored.sort(key=lambda pair: pair[0], reverse=True)
        return [
            {
                "id": str(d.get("id", "")),
                "source": str(d.get("source", "")),
                "content": str(d.get("content", "")),
            }
            for _, d in scored[:top_k]
        ]
