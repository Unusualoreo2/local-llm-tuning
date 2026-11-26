# Round 3 (overnight): micro-batch at 32k now that q4_0 KV freed VRAM; 64k with 3 layers' experts in RAM.
$ErrorActionPreference = 'Continue'
$srv = 'C:\Users\Owner\llm\llama-vulkan\llama-server.exe'
$m   = 'C:\Users\Owner\llm\models\Qwen3-30B-A3B-Instruct-2507-UD-Q3_K_XL.gguf'
$out = 'C:\Users\Owner\llm\bench\session3.md'
$port = 8090
& C:\Users\Owner\llm\Stop-LocalAI.ps1 | Out-Null; Start-Sleep 4
function Guard {
  foreach ($p in 8080, 3000) { try { $null = Invoke-WebRequest "http://127.0.0.1:$p/health" -UseBasicParsing -TimeoutSec 1; return "port $p is in use (Local AI running)" } catch {} }
  $other = Get-CimInstance Win32_Process -Filter "Name='llama-server.exe'" | Where-Object { $_.CommandLine -notlike "*--port $port*" }
  if ($other) { return "another llama-server is running (pid $($other.ProcessId -join ','))" }
  return $null
}
function Mem { $c = (Get-Counter '\GPU Adapter Memory(*)\Dedicated Usage','\GPU Adapter Memory(*)\Shared Usage' -ErrorAction SilentlyContinue).CounterSamples
  "{0:N2}/{1:N2}" -f (($c | Where-Object Path -like '*dedicated*' | Measure-Object CookedValue -Maximum).Maximum/1GB), (($c | Where-Object Path -like '*shared*' | Measure-Object CookedValue -Maximum).Maximum/1GB) }
$ad = "Software Engineering Intern (Summer). Requirements: studying Computer Science; Python, Linux and Git; interest in HPC, performance optimisation and cloud infrastructure; good communication; agile teamwork. Responsibilities: write and test production code, profile services, improve CI pipelines, document findings. Benefits: mentoring, hybrid working in Belfast, stipend."
$needle = "HPC Research Intern at Lagan Analytics, based in Derry. Stipend 3,150 pounds per month. Applications close on 14 March. Requires experience with Slurm and the roofline model."
function Prompt($n) {
  $mid = [math]::Floor($n / 2)
  $lines = 1..$n | ForEach-Object { if ($_ -eq $mid) { "Advert ${_} (Lagan Analytics): $needle" } else { "Advert ${_} (company $_): $ad" } }
  "Session $(Get-Random). JOB ADVERTS:`n" + ($lines -join "`n") + "`n`nOne advert is from Lagan Analytics. Give its location, monthly stipend and closing date, in one line."
}
function Run-Server([string]$label, [string]$args2, [int[]]$sizes) {
  $g = Guard; if ($g) { "| $label | ABORTED: $g |||||" | Out-File $out -Append -Encoding utf8; return }
  $log = "C:\Users\Owner\llm\bench\s3-$($label -replace '\W','_').log"
  $common = @('-m', $m, '-ngl', '99', '-fa', 'on', '--jinja', '--port', "$port", '--host', '127.0.0.1', '-np', '1', '--no-webui', '-t', '8', '-b', '2048', '--cache-ram', '0', '-ctk', 'q4_0', '-ctv', 'q4_0')
  $p = Start-Process $srv -ArgumentList ($common + ($args2 -split ' ')) -RedirectStandardError $log -RedirectStandardOutput "$log.out" -WindowStyle Hidden -PassThru
  try {
    $ok = $false
    for ($i = 0; $i -lt 180; $i++) { try { if ((Invoke-RestMethod "http://127.0.0.1:$port/health" -TimeoutSec 2).status -eq 'ok') { $ok = $true; break } } catch {}; if ($p.HasExited) { break }; Start-Sleep 1 }
    if (-not $ok) { "| $label | FAILED TO START |||||" | Out-File $out -Append -Encoding utf8; return }
    foreach ($n in $sizes) {
      $body = @{ messages = @(@{ role = 'user'; content = (Prompt $n) }); max_tokens = 200; temperature = 0.7; top_p = 0.8; top_k = 20; min_p = 0; seed = 7 } | ConvertTo-Json -Depth 5
      try { $r = Invoke-RestMethod "http://127.0.0.1:$port/v1/chat/completions" -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 1800
        $t = $r.timings; $a = [string]$r.choices[0].message.content
        $hits = @(@('Derry', '14 March') | Where-Object { $a -match [regex]::Escape($_) }); if ($a -match '3,?150') { $hits += '3150' }
        "| $label | {0} | {1:N0} | {2:N1} | {3}/3 | {4} |" -f $t.prompt_n, $t.prompt_per_second, $t.predicted_per_second, $hits.Count, (Mem) | Out-File $out -Append -Encoding utf8 }
      catch { "| $label | $n ads | ERROR $_ |||" | Out-File $out -Append -Encoding utf8 }
    }
  } finally { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }; Start-Sleep 3 }
}
"# Round 3 $(Get-Date)`n`n| config | context tok | prefill tok/s | gen tok/s | recall | GPU ded/shared GiB |`n|---|---|---|---|---|---|" | Out-File $out -Encoding utf8
Run-Server '32k ub512 (current)' '-c 32768 -ncmoe 0 -ub 512'  @(40, 280)
Run-Server '32k ub1024'          '-c 32768 -ncmoe 0 -ub 1024' @(40, 280)
Run-Server '32k ub2048'          '-c 32768 -ncmoe 0 -ub 2048' @(40, 280)
Run-Server '64k ncmoe3 ub512'    '-c 65536 -ncmoe 3 -ub 512'  @(40, 280, 640)
"`n# done $(Get-Date -f HH:mm:ss)" | Out-File $out -Append -Encoding utf8
# Always hand the GPU back: restart Local AI
$env:LOCALAI_NO_BROWSER = '1'; & C:\Users\Owner\llm\Start-LocalAI.ps1 *> $null
