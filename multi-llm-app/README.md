# 🤖 MultiLLM App

A full-stack multi-LLM comparison app — query Groq, Gemini, HuggingFace, and Ollama simultaneously, with AI-powered judging to find the best answer.

## ✨ Features
- 🔄 Query 4 LLMs simultaneously (Groq, Gemini, HuggingFace, Ollama)
- ⭐ AI Judge to pick the best response with scores
- 🔐 Auth: Login, Signup, Logout, Change Password/Email
- 🎤 Voice Search (speech-to-text via Groq Whisper)
- 📁 File Upload: PDFs, images, text files
- 🧠 RAG: Chat with your uploaded documents
- 📜 Search History with Archive & Delete
- 🌙 Dark/Light theme

## 🚀 Quick Start

### Step 1: Clone and Copy Files
Open PowerShell in VS Code terminal and run:
```powershell
# Navigate to where you want the project
cd C:\Users\YourName\Projects

# Run the setup script (after copying files)
.\multi-llm-app\setup.ps1
```

### Step 2: Add API Keys
Edit `multi-llm-app/backend/.env`:
```env
GROQ_API_KEY=gsk_...        # https://console.groq.com (FREE)
GEMINI_API_KEY=AIza...       # https://ai.google.dev (FREE)
HUGGINGFACE_API_KEY=hf_...  # https://huggingface.co/settings/tokens (FREE)
OLLAMA_BASE_URL=http://localhost:11434   # local, optional
```

### Step 3: Start Backend
```powershell
cd multi-llm-app\backend
.\venv\Scripts\Activate.ps1
uvicorn main:app --reload --port 8000
```

### Step 4: Start Flutter App
```powershell
# New terminal
cd multi-llm-app\frontend
flutter run -d chrome
```

### Step 5: (Optional) Ollama for Local LLM
```powershell
# Download from https://ollama.ai, then:
ollama pull llama3
ollama serve
```

## 📁 Project Structure
```
multi-llm-app/
├── backend/
│   ├── main.py                    # FastAPI entry point
│   ├── requirements.txt
│   ├── .env                       # ← Add your API keys here
│   └── app/
│       ├── api/routes/
│       │   ├── auth.py            # Login/Signup/Logout
│       │   ├── chat.py            # Main AI endpoint
│       │   ├── files.py           # File upload
│       │   ├── history.py         # Chat history
│       │   ├── users.py           # Profile management
│       │   └── voice.py           # Voice transcription
│       ├── core/
│       │   ├── config.py          # Settings
│       │   ├── database.py        # SQLite/Async SQLAlchemy
│       │   └── security.py        # JWT auth
│       ├── models/
│       │   ├── user.py
│       │   ├── chat.py
│       │   └── file_upload.py
│       └── services/
│           ├── llm_service.py     # All 4 LLMs + judging
│           └── rag_service.py     # ChromaDB vector store
└── frontend/
    ├── pubspec.yaml
    └── lib/
        ├── main.dart
        ├── providers/             # State management
        ├── screens/               # UI screens
        ├── widgets/               # Reusable widgets
        └── services/              # API calls
```

## 🔧 API Endpoints
| Method | URL | Description |
|--------|-----|-------------|
| POST | /api/auth/signup | Create account |
| POST | /api/auth/login | Login |
| POST | /api/chat/send | Send message to all LLMs |
| GET  | /api/history | Get chat history |
| POST | /api/files/upload | Upload PDF/image/text |
| POST | /api/voice/transcribe | Speech to text |
| PUT  | /api/users/me | Update profile |
| POST | /api/users/me/change-password | Change password |

Full docs: http://localhost:8000/docs
