# qwen3:30b sweep on a private Ollama server (:11435). Output -> sweep30b.txt
$sp = "$PSScriptRoot"
$out = "$sp\sweep30b.txt"
$exe = (Get-Command ollama).Source
function Run-Config([hashtable]$Env, [string]$Tag, [int[]]$Ctxs, [int[]]$Threads = @(0)) {
  $psi = New-Object System.Diagnostics.ProcessStartInfo $exe, 'serve'
  $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true; $psi.RedirectStandardError = $true; $psi.RedirectStandardOutput = $true
  $psi.EnvironmentVariables['OLLAMA_HOST'] = '127.0.0.1:11435'
  foreach ($k in $Env.Keys) { $psi.EnvironmentVariables[$k] = [string]$Env[$k] }
  $p = [System.Diagnostics.Process]::Start($psi); $err = $p.StandardError.ReadToEndAsync()
  try {
    for ($i = 0; $i -lt 60; $i++) { try { $null = Invoke-RestMethod http://127.0.0.1:11435/api/version; break } catch { Start-Sleep -Milliseconds 500 } }
    foreach ($c in $Ctxs) { foreach ($t in $Threads) {
      try { & "$sp\bench.ps1" -Model qwen3:30b -Port 11435 -Ctx $c -Threads $t -Runs 2 -LongLines 80 -Tag $Tag 2>&1 | Out-File $out -Append -Encoding utf8 }
      catch { "$Tag ctx=$c thr=$t FAILED: $_" | Out-File $out -Append -Encoding utf8 }
    } }
  } finally {
    if (-not $p.HasExited) { & taskkill.exe /PID $p.Id /T /F | Out-Null }
    Start-Sleep 1
    ($err.Result -split "`n") | Select-String 'overflowing|offloaded|llama_kv_cache: size|n_threads' | Select-Object -Last 4 | ForEach-Object { '   log: ' + $_.Line.Substring(0, [math]::Min(200, $_.Line.Length)) } | Out-File $out -Append -Encoding utf8
  }
}
"=== sweep start $(Get-Date -f HH:mm:ss)" | Out-File $out -Encoding utf8
$vk = @{OLLAMA_VULKAN='1'; HIP_VISIBLE_DEVICES='-1'}
Run-Config @{} 'rocm' @(8192, 32768)
Run-Config @{OLLAMA_FLASH_ATTENTION='1'; OLLAMA_KV_CACHE_TYPE='q8_0'} 'rocm-fa-q8' @(8192, 32768)
Run-Config @{OLLAMA_FLASH_ATTENTION='1'; OLLAMA_KV_CACHE_TYPE='q8_0'; LLAMA_ARG_FIT_TARGET='512'} 'rocm-fa-q8-m512' @(32768)
Run-Config ($vk + @{OLLAMA_FLASH_ATTENTION='1'; OLLAMA_KV_CACHE_TYPE='q8_0'}) 'vk-fa-q8' @(8192, 32768)
Run-Config @{OLLAMA_FLASH_ATTENTION='1'; OLLAMA_KV_CACHE_TYPE='q8_0'} 'rocm-fa-q8-thr' @(32768) @(8, 12, 16)
"=== sweep done $(Get-Date -f HH:mm:ss)" | Out-File $out -Append -Encoding utf8
