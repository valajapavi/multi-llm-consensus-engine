import os
from typing import Optional
import chromadb
from chromadb.config import Settings as ChromaSettings


class RAGService:
    def __init__(self):
        self.client = chromadb.Client(ChromaSettings(
            chroma_db_impl="duckdb+parquet",
            persist_directory="./chroma_db",
            anonymized_telemetry=False
        ))
        try:
            self.collection = self.client.get_collection("documents")
        except Exception:
            self.collection = self.client.create_collection("documents")

    def add_document(self, user_id: int, file_id: int, text: str, filename: str):
        """Chunk and store document in vector DB"""
        chunks = self._chunk_text(text)
        ids = [f"user{user_id}_file{file_id}_chunk{i}" for i in range(len(chunks))]
        metas = [{"user_id": user_id, "file_id": file_id, "filename": filename, "chunk": i}
                 for i in range(len(chunks))]
        self.collection.add(documents=chunks, ids=ids, metadatas=metas)

    def get_context(self, user_id: int, query: str, n_results: int = 5) -> str:
        """Retrieve relevant context for a query"""
        try:
            results = self.collection.query(
                query_texts=[query],
                n_results=n_results,
                where={"user_id": user_id},
            )
            docs = results.get("documents", [[]])[0]
            if docs:
                return "\n\n".join(docs)
        except Exception:
            pass
        return ""

    def _chunk_text(self, text: str, chunk_size: int = 500, overlap: int = 50) -> list:
        words = text.split()
        chunks = []
        for i in range(0, len(words), chunk_size - overlap):
            chunk = " ".join(words[i:i + chunk_size])
            if chunk:
                chunks.append(chunk)
        return chunks or [text]

    def delete_user_docs(self, user_id: int):
        try:
            results = self.collection.get(where={"user_id": user_id})
            if results["ids"]:
                self.collection.delete(ids=results["ids"])
        except Exception:
            pass


rag_service = RAGService()
