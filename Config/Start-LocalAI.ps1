# Start the tuned local AI: llama-server router (Vulkan) on :8080 + Open WebUI (web search) on :3000.
# Everything listens on 127.0.0.1 only (not reachable from other machines).
$ErrorActionPreference = 'Stop'
$root = 'C:\Users\Owner\llm'
$logs = Join-Path $root 'logs'; New-Item -ItemType Directory -Force $logs | Out-Null

function Test-Up($url) { try { $null = Invoke-WebRequest $url -UseBasicParsing -TimeoutSec 2; $true } catch { $false } }

# 1) Free VRAM: unload anything Ollama has loaded (it would push the 30B into slow shared memory)
try { (Invoke-RestMethod http://127.0.0.1:11434/api/ps -TimeoutSec 2).models | ForEach-Object {
  Invoke-RestMethod http://127.0.0.1:11434/api/generate -Method Post -ContentType 'application/json' -Body (@{ model = $_.name; keep_alive = 0 } | ConvertTo-Json) | Out-Null
  Write-Host "Unloaded Ollama model $($_.name)" } } catch {}

# 2) llama-server router: swaps between the presets in models.ini, one model in VRAM at a time
if (-not (Test-Up 'http://127.0.0.1:8080/health')) {
  Write-Host 'Starting llama-server (Vulkan)...'
  $a = @('--models-preset', "$root\models.ini", '--models-max', '1', '--host', '127.0.0.1', '--port', '8080',
         '--sleep-idle-seconds', '1800')   # unload after 30 min idle so the GPU is free for other things
  Start-Process "$root\llama-vulkan\llama-server.exe" -ArgumentList $a -WindowStyle Hidden `
    -RedirectStandardError "$logs\llama-server.log" -RedirectStandardOutput "$logs\llama-server.out.log"
  for ($i = 0; $i -lt 120 -and -not (Test-Up 'http://127.0.0.1:8080/health'); $i++) { Start-Sleep 1 }
  if (-not (Test-Up 'http://127.0.0.1:8080/health')) { throw "llama-server did not start; see $logs\llama-server.log" }
} else { Write-Host 'llama-server already running.' }

# 3) Open WebUI: chat UI with DuckDuckGo web search (no API key needed)
if (-not (Test-Up 'http://127.0.0.1:3000/health')) {
  Write-Host 'Starting Open WebUI (first start takes a minute)...'
  $env:DATA_DIR = "$root\openwebui-data"
  $env:WEBUI_AUTH = 'False'                     # single local user, no login
  $env:ENABLE_OLLAMA_API = 'False'
  $env:OPENAI_API_BASE_URLS = 'http://127.0.0.1:8080/v1'
  $env:OPENAI_API_KEYS = 'local'
  $env:DEFAULT_MODELS = 'qwen3-30b-instruct'   # only used on a fresh data dir; the live default is in webui.db
  $env:ENABLE_WEB_SEARCH = 'True'
  $env:WEB_SEARCH_ENGINE = 'duckduckgo'
  $env:WEB_SEARCH_RESULT_COUNT = '5'
  $env:BYPASS_WEB_SEARCH_EMBEDDING_AND_RETRIEVAL = 'True'   # feed results straight into the 32k context
  $env:ENABLE_FOLLOW_UP_GENERATION = 'False'                # skip extra GPU work after every reply
  $env:ENABLE_TAGS_GENERATION = 'False'
  $env:ANONYMIZED_TELEMETRY = 'False'; $env:DO_NOT_TRACK = 'True'; $env:SCARF_NO_ANALYTICS = 'true'
  Start-Process "$root\openwebui\Scripts\open-webui.exe" -ArgumentList @('serve', '--host', '127.0.0.1', '--port', '3000') `
    -WindowStyle Hidden -RedirectStandardError "$logs\open-webui.log" -RedirectStandardOutput "$logs\open-webui.out.log"
  for ($i = 0; $i -lt 300 -and -not (Test-Up 'http://127.0.0.1:3000/health'); $i++) { Start-Sleep 1 }
  if (-not (Test-Up 'http://127.0.0.1:3000/health')) { throw "Open WebUI did not start; see $logs\open-webui.log" }
} else { Write-Host 'Open WebUI already running.' }

Write-Host 'Ready: http://127.0.0.1:3000  (models: qwen3-30b-think, qwen3-30b-think-fast, qwen3-30b-instruct)'
if (-not $env:LOCALAI_NO_BROWSER) { Start-Process 'http://127.0.0.1:3000' }
