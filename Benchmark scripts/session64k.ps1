# 64k-context preset search + VRAM-overclock baseline. Stops Local AI first; guard aborts if anything else uses the GPU.
$ErrorActionPreference = 'Continue'
$srv = 'C:\Users\Owner\llm\llama-vulkan\llama-server.exe'
$lb  = 'C:\Users\Owner\llm\llama-vulkan\llama-bench.exe'
$m   = 'C:\Users\Owner\llm\models\Qwen3-30B-A3B-Instruct-2507-UD-Q3_K_XL.gguf'
$out = 'C:\Users\Owner\llm\bench\session64k.md'
$port = 8090

& C:\Users\Owner\llm\Stop-LocalAI.ps1 | Out-Null; Start-Sleep 4

function Guard {
  foreach ($p in 8080, 3000) { try { $null = Invoke-WebRequest "http://127.0.0.1:$p/health" -UseBasicParsing -TimeoutSec 1; return "port $p is in use (Local AI running)" } catch {} }
  $other = Get-CimInstance Win32_Process -Filter "Name='llama-server.exe'" | Where-Object { $_.CommandLine -notlike "*--port $port*" }
  if ($other) { return "another llama-server is running (pid $($other.ProcessId -join ','))" }
  try { if (@((Invoke-RestMethod http://127.0.0.1:11434/api/ps -TimeoutSec 1).models).Count -gt 0) { return 'Ollama has a model loaded' } } catch {}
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
  $log = "C:\Users\Owner\llm\bench\s64-$($label -replace '\W','_').log"
  $common = @('-m', $m, '-ngl', '99', '-fa', 'on', '--jinja', '--port', "$port", '--host', '127.0.0.1', '-np', '1', '--no-webui', '-t', '8', '-ub', '512', '-b', '2048', '--cache-ram', '0', '-ctk', 'q4_0', '-ctv', 'q4_0')
  $p = Start-Process $srv -ArgumentList ($common + ($args2 -split ' ')) -RedirectStandardError $log -RedirectStandardOutput "$log.out" -WindowStyle Hidden -PassThru
  try {
    $ok = $false
    for ($i = 0; $i -lt 180; $i++) { try { if ((Invoke-RestMethod "http://127.0.0.1:$port/health" -TimeoutSec 2).status -eq 'ok') { $ok = $true; break } } catch {}; if ($p.HasExited) { break }; Start-Sleep 1 }
    if (-not $ok) { "| $label | FAILED TO START: $((Get-Content $log -Tail 2) -join ' / ') |||||" | Out-File $out -Append -Encoding utf8; return }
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

"# 64k context search + OC baseline $(Get-Date)`nInstruct-2507 UD-Q3_K_XL, q4_0 KV, ubatch 512, 8 threads. Local AI stopped; guard on.`n`n## A. 64k context: experts kept in RAM vs speed at depth`n`n| config | context tok | prefill tok/s | gen tok/s | recall | GPU ded/shared GiB |`n|---|---|---|---|---|---|" | Out-File $out -Encoding utf8
Run-Server '64k ncmoe0' '-c 65536 -ncmoe 0' @(40, 280, 640)
Run-Server '64k ncmoe2' '-c 65536 -ncmoe 2' @(40, 280, 640)
Run-Server '64k ncmoe4' '-c 65536 -ncmoe 4' @(40, 280, 640)
Run-Server '64k ncmoe6' '-c 65536 -ncmoe 6' @(40, 280, 640)

"`n## B. VRAM-overclock baseline (llama-bench, final 32k settings, 5 reps)`n" | Out-File $out -Append -Encoding utf8
$g = Guard; if ($g) { "ABORTED: $g" | Out-File $out -Append -Encoding utf8 } else {
  & $lb -m $m -ngl 99 -fa on -ctk q4_0 -ctv q4_0 -ncmoe 0 -ub 512 -t 8 -p 512 -n 128 -d '0,8192' -r 5 -o md 2>$null | Select-String 'Vulkan' | ForEach-Object { $_.Line } | Out-File $out -Append -Encoding utf8
  $clk = (Get-CimInstance Win32_VideoController | Where-Object Name -like '*9060*').Name
  "GPU: $clk; driver $((Get-CimInstance Win32_VideoController | Where-Object Name -like '*9060*').DriverVersion)" | Out-File $out -Append -Encoding utf8
}
"`n# done $(Get-Date -f HH:mm:ss)" | Out-File $out -Append -Encoding utf8
