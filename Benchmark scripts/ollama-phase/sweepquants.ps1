# Benchmark the new Qwen3-30B quants on a private Ollama server (:11435). Output -> sweepquants.txt
$sp = "$PSScriptRoot"
$out = "$sp\sweepquants.txt"
$exe = (Get-Command ollama).Source
$Q3 = 'hf.co/unsloth/Qwen3-30B-A3B-Thinking-2507-GGUF:UD-Q3_K_XL'
$I4 = 'hf.co/unsloth/Qwen3-30B-A3B-Thinking-2507-GGUF:IQ4_XS'
function Run-Config([hashtable]$Env, [string]$Tag, [object[]]$Jobs) {
  $psi = New-Object System.Diagnostics.ProcessStartInfo $exe, 'serve'
  $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true; $psi.RedirectStandardError = $true; $psi.RedirectStandardOutput = $true
  $psi.EnvironmentVariables['OLLAMA_HOST'] = '127.0.0.1:11435'
  foreach ($k in $Env.Keys) { $psi.EnvironmentVariables[$k] = [string]$Env[$k] }
  $p = [System.Diagnostics.Process]::Start($psi); $err = $p.StandardError.ReadToEndAsync()
  try {
    for ($i = 0; $i -lt 60; $i++) { try { $null = Invoke-RestMethod http://127.0.0.1:11435/api/version; break } catch { Start-Sleep -Milliseconds 500 } }
    foreach ($j in $Jobs) {
      $short = if ($j.M -eq $Q3) { 'UD-Q3_K_XL' } else { 'IQ4_XS' }
      try { & "$sp\bench.ps1" -Model $j.M -Port 11435 -Ctx $j.C -Threads $j.T -Runs 2 -LongLines 80 -Tag "$short $Tag" 2>&1 | Out-File $out -Append -Encoding utf8 }
      catch { "$short $Tag ctx=$($j.C) thr=$($j.T) FAILED: $_" | Out-File $out -Append -Encoding utf8 }
      try { $null = Invoke-RestMethod http://127.0.0.1:11435/api/generate -Method Post -ContentType 'application/json' -Body (@{model=$j.M;keep_alive=0} | ConvertTo-Json) } catch {}
      Start-Sleep 2
    }
  } finally {
    if (-not $p.HasExited) { & taskkill.exe /PID $p.Id /T /F | Out-Null }
    Start-Sleep 1
    ($err.Result -split "`n") | Select-String 'overflowing|offloaded|llama_kv_cache: size' | Select-Object -Last 3 | ForEach-Object { '   log: ' + $_.Line.Substring(0, [math]::Min(200, $_.Line.Length)) } | Out-File $out -Append -Encoding utf8
  }
}
function J($m, $c, $t = 0) { @{M = $m; C = $c; T = $t} }
"=== quant sweep start $(Get-Date -f HH:mm:ss)" | Out-File $out -Encoding utf8
$fa = @{OLLAMA_FLASH_ATTENTION='1'; OLLAMA_KV_CACHE_TYPE='q8_0'}
$vk = $fa + @{OLLAMA_VULKAN='1'; HIP_VISIBLE_DEVICES='-1'}
Run-Config $fa 'rocm-fa-q8' @((J $Q3 32768), (J $Q3 65536), (J $I4 32768), (J $I4 32768 12))
Run-Config $vk 'vk-fa-q8'   @((J $Q3 32768), (J $Q3 65536), (J $I4 32768), (J $I4 32768 12))
"=== quant sweep done $(Get-Date -f HH:mm:ss)" | Out-File $out -Append -Encoding utf8
