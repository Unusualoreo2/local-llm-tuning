param([hashtable]$Env = @{}, [string]$Tag = 'alt', [int[]]$Ctxs = @(8192, 32768), [int[]]$Batches = @(0))
$sp = "$PSScriptRoot"
$exe = (Get-Command ollama).Source
$psi = New-Object System.Diagnostics.ProcessStartInfo $exe, 'serve'
$psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
$psi.RedirectStandardError = $true; $psi.RedirectStandardOutput = $true
$psi.EnvironmentVariables['OLLAMA_HOST'] = '127.0.0.1:11435'
foreach ($k in $Env.Keys) { $psi.EnvironmentVariables[$k] = [string]$Env[$k] }
$p = [System.Diagnostics.Process]::Start($psi)
$errTask = $p.StandardError.ReadToEndAsync()
try {
  for ($i = 0; $i -lt 60; $i++) { try { $null = Invoke-RestMethod http://127.0.0.1:11435/api/version; break } catch { Start-Sleep -Milliseconds 500 } }
  foreach ($c in $Ctxs) { foreach ($bt in $Batches) { & "$sp\bench.ps1" -Port 11435 -Ctx $c -Batch $bt -Runs 2 -LongLines 80 -Tag $Tag } }
} finally {
  if (-not $p.HasExited) { & taskkill.exe /PID $p.Id /T /F | Out-Null } else { '   (alt server exited early, code ' + $p.ExitCode + ')' }
  Start-Sleep 1
  $log = $errTask.Result
  ($log -split "`n") | Select-String 'inference compute|flash_attn|llama_kv_cache: size|library=' | Select-Object -First 4 | ForEach-Object { '   log: ' + $_.Line.Substring(0, [math]::Min(220, $_.Line.Length)) }
}
