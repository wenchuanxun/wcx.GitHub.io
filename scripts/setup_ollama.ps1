# install Ollama on Windows, pull a starter model and smoke-test it
# usage: powershell -ExecutionPolicy Bypass -File scripts\setup_ollama.ps1
# note: not all Ryzen APUs are auto-detected by Ollama; if `ollama ps`
#       shows CPU-only, fall back to LM Studio / llama.cpp (docs/02)

$ErrorActionPreference = "Stop"

# --- install ---
$cmd = Get-Command ollama -ErrorAction SilentlyContinue
if ($cmd) {
    Write-Host "Ollama already installed: $($cmd.Source)" -ForegroundColor Green
} else {
    Write-Host "Installing Ollama via winget..." -ForegroundColor Cyan
    winget install --id Ollama.Ollama -e --accept-source-agreements --accept-package-agreements
    # refresh PATH for the current session
    $env:PATH = [Environment]::GetEnvironmentVariable("PATH", "Machine") + ";" + [Environment]::GetEnvironmentVariable("PATH", "User")
}

# --- pick starter model by available RAM ---
$ramGB = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 0)
if ($ramGB -ge 32) {
    $model = "qwen3:14b"           # good floor for 32GB shared-memory machines
} elseif ($ramGB -ge 16) {
    $model = "qwen2.5:7b-instruct-q4_K_M"
} else {
    $model = "qwen2.5:3b-instruct-q4_K_M"
}
Write-Host "Detected ${ramGB}GB RAM -> pulling starter model: $model" -ForegroundColor Cyan

ollama pull $model

# --- smoke test ---
Write-Host "`nSmoke test: asking the model to introduce itself in one sentence..." -ForegroundColor Cyan
ollama run $model "Reply with exactly: AMD APU LLM pipeline is working."

Write-Host "`nCheck where the model actually ran (GPU vs CPU):" -ForegroundColor Cyan
ollama ps

Write-Host "`nDone. Start the bundled chat client with:  python examples\chat_cli.py" -ForegroundColor Green
