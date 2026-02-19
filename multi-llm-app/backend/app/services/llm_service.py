import asyncio
import httpx
from typing import Optional
from app.core.config import settings


class LLMService:
    def __init__(self):
        self.groq_api_key = settings.GROQ_API_KEY
        self.gemini_api_key = settings.GEMINI_API_KEY
        self.hf_api_key = settings.HUGGINGFACE_API_KEY
        self.ollama_url = settings.OLLAMA_BASE_URL

    # ─── GROQ ────────────────────────────────────────────────────────────────
    async def query_groq(self, prompt: str, context: str = "") -> dict:
        try:
            full_prompt = f"{context}\n\n{prompt}" if context else prompt
            async with httpx.AsyncClient(timeout=30) as client:
                resp = await client.post(
                    "https://api.groq.com/openai/v1/chat/completions",
                    headers={"Authorization": f"Bearer {self.groq_api_key}"},
                    json={
                        "model": "llama3-70b-8192",
                        "messages": [{"role": "user", "content": full_prompt}],
                        "max_tokens": 2048,
                        "temperature": 0.7,
                    },
                )
                data = resp.json()
                return {
                    "llm": "Groq (LLaMA3-70B)",
                    "response": data["choices"][0]["message"]["content"],
                    "model": "llama3-70b-8192",
                    "status": "success",
                }
        except Exception as e:
            return {"llm": "Groq", "response": f"Error: {str(e)}", "status": "error"}

    # ─── GEMINI ──────────────────────────────────────────────────────────────
    async def query_gemini(self, prompt: str, context: str = "") -> dict:
        try:
            full_prompt = f"{context}\n\n{prompt}" if context else prompt
            async with httpx.AsyncClient(timeout=30) as client:
                resp = await client.post(
                    f"https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key={self.gemini_api_key}",
                    json={"contents": [{"parts": [{"text": full_prompt}]}]},
                )
                data = resp.json()
                text = data["candidates"][0]["content"]["parts"][0]["text"]
                return {
                    "llm": "Gemini 1.5 Flash",
                    "response": text,
                    "model": "gemini-1.5-flash",
                    "status": "success",
                }
        except Exception as e:
            return {"llm": "Gemini", "response": f"Error: {str(e)}", "status": "error"}

    # ─── HUGGING FACE ────────────────────────────────────────────────────────
    async def query_huggingface(self, prompt: str, context: str = "") -> dict:
        try:
            full_prompt = f"{context}\n\n{prompt}" if context else prompt
            async with httpx.AsyncClient(timeout=60) as client:
                resp = await client.post(
                    "https://api-inference.huggingface.co/models/mistralai/Mistral-7B-Instruct-v0.3",
                    headers={"Authorization": f"Bearer {self.hf_api_key}"},
                    json={"inputs": full_prompt, "parameters": {"max_new_tokens": 1024}},
                )
                data = resp.json()
                if isinstance(data, list):
                    text = data[0].get("generated_text", "")
                    # Remove the prompt from the response
                    if full_prompt in text:
                        text = text.replace(full_prompt, "").strip()
                else:
                    text = str(data)
                return {
                    "llm": "HuggingFace (Mistral-7B)",
                    "response": text,
                    "model": "mistral-7b-instruct",
                    "status": "success",
                }
        except Exception as e:
            return {"llm": "HuggingFace", "response": f"Error: {str(e)}", "status": "error"}

    # ─── OLLAMA ──────────────────────────────────────────────────────────────
    async def query_ollama(self, prompt: str, context: str = "") -> dict:
        try:
            full_prompt = f"{context}\n\n{prompt}" if context else prompt
            async with httpx.AsyncClient(timeout=60) as client:
                resp = await client.post(
                    f"{self.ollama_url}/api/generate",
                    json={"model": "llama3", "prompt": full_prompt, "stream": False},
                )
                data = resp.json()
                return {
                    "llm": "Ollama (LLaMA3-local)",
                    "response": data.get("response", "No response"),
                    "model": "llama3",
                    "status": "success",
                }
        except Exception as e:
            return {"llm": "Ollama", "response": f"Error: {str(e)} (Make sure Ollama is running locally)", "status": "error"}

    # ─── JUDGE ───────────────────────────────────────────────────────────────
    async def judge_responses(self, prompt: str, responses: list) -> dict:
        """Use Groq to judge which response is best"""
        try:
            valid = [r for r in responses if r["status"] == "success"]
            if not valid:
                return {"best_llm": "None", "reasoning": "All LLMs failed", "scores": {}}

            comparison = "\n\n".join([
                f"**{r['llm']}**:\n{r['response'][:500]}..." for r in valid
            ])

            judge_prompt = f"""You are an expert AI judge. Compare these responses to the user's question and pick the BEST one.

User Question: {prompt}

Responses:
{comparison}

Evaluate each response on:
1. Accuracy & Correctness
2. Completeness 
3. Clarity & Structure
4. Helpfulness

Return JSON only:
{{
  "best_llm": "<name of best LLM>",
  "reasoning": "<2-3 sentence explanation>",
  "scores": {{
    "<llm_name>": {{"accuracy": 0-10, "completeness": 0-10, "clarity": 0-10, "helpfulness": 0-10, "total": 0-40}}
  }}
}}"""

            async with httpx.AsyncClient(timeout=30) as client:
                resp = await client.post(
                    "https://api.groq.com/openai/v1/chat/completions",
                    headers={"Authorization": f"Bearer {self.groq_api_key}"},
                    json={
                        "model": "llama3-70b-8192",
                        "messages": [{"role": "user", "content": judge_prompt}],
                        "max_tokens": 1024,
                        "temperature": 0.1,
                    },
                )
                data = resp.json()
                import json
                text = data["choices"][0]["message"]["content"]
                # Extract JSON
                start = text.find("{")
                end = text.rfind("}") + 1
                result = json.loads(text[start:end])
                return result
        except Exception as e:
            return {"best_llm": "Unknown", "reasoning": f"Judging failed: {str(e)}", "scores": {}}

    # ─── QUERY ALL ───────────────────────────────────────────────────────────
    async def query_all(self, prompt: str, context: str = "") -> dict:
        tasks = [
            self.query_groq(prompt, context),
            self.query_gemini(prompt, context),
            self.query_huggingface(prompt, context),
            self.query_ollama(prompt, context),
        ]
        responses = await asyncio.gather(*tasks, return_exceptions=True)
        clean = []
        for r in responses:
            if isinstance(r, Exception):
                clean.append({"llm": "Unknown", "response": str(r), "status": "error"})
            else:
                clean.append(r)

        judgment = await self.judge_responses(prompt, clean)
        return {"responses": clean, "judgment": judgment}


llm_service = LLMService()
