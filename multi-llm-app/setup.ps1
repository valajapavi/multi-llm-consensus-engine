# ============================================================
# MultiLLM App - Windows PowerShell Setup Script
# Run this script in PowerShell as Administrator
# ============================================================

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  MultiLLM App - Setup Script" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# ─── CHECK PREREQUISITES ─────────────────────────────────────
function Check-Command($cmd) {
    return [bool](Get-Command $cmd -ErrorAction SilentlyContinue)
}

Write-Host "[1/6] Checking prerequisites..." -ForegroundColor Yellow

if (-not (Check-Command "python")) {
    Write-Host "ERROR: Python not found. Install Python 3.10+ from https://python.org" -ForegroundColor Red
    exit 1
}

if (-not (Check-Command "flutter")) {
    Write-Host "ERROR: Flutter not found. Install from https://flutter.dev" -ForegroundColor Red
    exit 1
}

Write-Host "  Python: OK" -ForegroundColor Green
Write-Host "  Flutter: OK" -ForegroundColor Green

# ─── CREATE DIRECTORY STRUCTURE ─────────────────────────────
Write-Host ""
Write-Host "[2/6] Creating project structure..." -ForegroundColor Yellow

$base = "multi-llm-app"
$dirs = @(
    "$base/backend/app/api/routes",
    "$base/backend/app/core",
    "$base/backend/app/models",
    "$base/backend/app/services",
    "$base/backend/app/utils",
    "$base/backend/uploads",
    "$base/frontend/lib/screens/auth",
    "$base/frontend/lib/screens/chat",
    "$base/frontend/lib/screens/home",
    "$base/frontend/lib/screens/files",
    "$base/frontend/lib/screens/history",
    "$base/frontend/lib/screens/profile",
    "$base/frontend/lib/providers",
    "$base/frontend/lib/services",
    "$base/frontend/lib/widgets",
    "$base/frontend/lib/models",
    "$base/frontend/assets/images",
    "$base/frontend/assets/animations"
)

foreach ($dir in $dirs) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
}

Write-Host "  Directories created" -ForegroundColor Green

# ─── BACKEND SETUP ───────────────────────────────────────────
Write-Host ""
Write-Host "[3/6] Setting up Python backend..." -ForegroundColor Yellow

Set-Location "$base/backend"

# Create virtual environment
python -m venv venv
Write-Host "  Virtual environment created" -ForegroundColor Green

# Activate and install
& ".\venv\Scripts\Activate.ps1"
pip install --upgrade pip -q
pip install -r requirements.txt -q
Write-Host "  Dependencies installed" -ForegroundColor Green

# Create __init__ files
$initFiles = @(
    "app/__init__.py",
    "app/core/__init__.py",
    "app/models/__init__.py",
    "app/api/__init__.py",
    "app/api/routes/__init__.py",
    "app/services/__init__.py",
    "app/utils/__init__.py"
)
foreach ($f in $initFiles) {
    New-Item -Force -Path $f -ItemType File | Out-Null
}

Set-Location "../.."

# ─── FLUTTER SETUP ───────────────────────────────────────────
Write-Host ""
Write-Host "[4/6] Setting up Flutter frontend..." -ForegroundColor Yellow

Set-Location "$base/frontend"
flutter pub get
Write-Host "  Flutter dependencies installed" -ForegroundColor Green

Set-Location "../.."

# ─── FINAL INSTRUCTIONS ──────────────────────────────────────
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  SETUP COMPLETE!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "NEXT STEPS:" -ForegroundColor Yellow
Write-Host ""
Write-Host "1. Add your API keys to: multi-llm-app/backend/.env" -ForegroundColor White
Write-Host "   - GROQ_API_KEY=...     (get from console.groq.com)" -ForegroundColor Gray
Write-Host "   - GEMINI_API_KEY=...   (get from ai.google.dev)" -ForegroundColor Gray
Write-Host "   - HUGGINGFACE_API_KEY= (get from huggingface.co)" -ForegroundColor Gray
Write-Host ""
Write-Host "2. Start the backend:" -ForegroundColor White
Write-Host "   cd multi-llm-app\backend" -ForegroundColor Gray
Write-Host "   .\venv\Scripts\Activate.ps1" -ForegroundColor Gray
Write-Host "   uvicorn main:app --reload --port 8000" -ForegroundColor Gray
Write-Host ""
Write-Host "3. Start the Flutter app (new terminal):" -ForegroundColor White
Write-Host "   cd multi-llm-app\frontend" -ForegroundColor Gray
Write-Host "   flutter run -d chrome           (for web)" -ForegroundColor Gray
Write-Host "   flutter run -d windows          (for desktop)" -ForegroundColor Gray
Write-Host "   flutter run                     (for mobile)" -ForegroundColor Gray
Write-Host ""
Write-Host "4. (Optional) Install Ollama for local LLM:" -ForegroundColor White
Write-Host "   Download from https://ollama.ai" -ForegroundColor Gray
Write-Host "   ollama pull llama3" -ForegroundColor Gray
Write-Host "   ollama serve" -ForegroundColor Gray
Write-Host ""
Write-Host "API Docs: http://localhost:8000/docs" -ForegroundColor Cyan
