# Real-use benchmark through llama-server (Vulkan): short chat + long-context (CV + job ads, ~7k tokens) prompts.
# Usage: serverbench.ps1 -Out file.md -Configs @{ 'label' = '-ncmoe 1 -c 32768' ; ... }
param([string]$Out = 'C:\Users\Owner\llm\bench\serverbench.md', [System.Collections.Specialized.OrderedDictionary]$Configs, [string]$Model = 'C:\Users\Owner\.ollama\models\blobs\sha256-490cf1f7bbb9d8c7e3f9b257d7f4ff77165da15532d08c1850fb2170240fbcb9', [int]$MaxTokens = 500)
$srv = 'C:\Users\Owner\llm\llama-vulkan\llama-server.exe'
$port = 8090
$common = @('-m', $Model, '-ngl', '99', '-fa', 'on', '--jinja', '--port', "$port", '--host', '127.0.0.1', '-np', '1', '--no-webui', '-ub', '2048', '-b', '2048')

# ~7k-token realistic long prompt: CV + several job ads
$ad = "Software Engineering Intern (Summer). Requirements: currently studying Computer Science; experience with Python, Linux and Git; interest in high-performance computing, performance optimisation and cloud infrastructure; strong communication skills; ability to work in an agile team. Responsibilities include writing and testing production code, profiling services, improving CI pipelines, and documenting findings. Benefits: mentoring, hybrid working in Belfast, competitive stipend."
$long = "MY CV:`nBSc Computer Science, Example University. Projects: Slurm job automation in Bash; roofline-model benchmarking of a stencil kernel; Python/numpy data analysis. Skills: Python, Bash, Linux, Slurm, Git, some C.`n`nJOB ADVERTS:`n" + ((1..40 | ForEach-Object { "Advert ${_} (company $_): $ad" }) -join "`n") + "`n`nWhich three adverts fit my CV best and why? Then write three tailored CV bullet points for the best one."
$short = 'Explain the difference between a process and a thread in an operating system, with one concrete example of each. Be concise.'

function Ask($content, $seed) {
  $body = @{ messages = @(@{ role = 'user'; content = $content }); max_tokens = $MaxTokens; temperature = 0.6; top_p = 0.95; top_k = 20; min_p = 0; seed = $seed } | ConvertTo-Json -Depth 5
  (Invoke-RestMethod "http://127.0.0.1:$port/v1/chat/completions" -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 900).timings
}
function GpuMem { $c = (Get-Counter '\GPU Adapter Memory(*)\Dedicated Usage','\GPU Adapter Memory(*)\Shared Usage' -ErrorAction SilentlyContinue).CounterSamples
  "ded {0:N2} / shared {1:N2} GiB" -f (($c | Where-Object Path -like '*dedicated*' | Measure-Object CookedValue -Maximum).Maximum/1GB), (($c | Where-Object Path -like '*shared*' | Measure-Object CookedValue -Maximum).Maximum/1GB) }

"# serverbench $(Get-Date)`n| config | short gen | long prefill | long gen | long prompt tok | GPU mem (loaded) |`n|---|---|---|---|---|---|" | Out-File $Out -Encoding utf8
foreach ($label in $Configs.Keys) {
  $log = "C:\Users\Owner\llm\bench\sb-$($label -replace '\W','_').log"
  $p = Start-Process $srv -ArgumentList ($common + ($Configs[$label] -split ' ')) -RedirectStandardError $log -RedirectStandardOutput "$log.out" -WindowStyle Hidden -PassThru
  try {
    $ok = $false
    for ($i = 0; $i -lt 180; $i++) { try { if ((Invoke-RestMethod "http://127.0.0.1:$port/health" -TimeoutSec 2).status -eq 'ok') { $ok = $true; break } } catch {}; if ($p.HasExited) { break }; Start-Sleep 1 }
    if (-not $ok) { "| $label | FAILED TO START: $((Get-Content $log -Tail 3) -join ' / ') |||||" | Out-File $Out -Append -Encoding utf8; continue }
    $mem = GpuMem
    $s = @(); foreach ($r in 1..2) { $s += (Ask $short $r).predicted_per_second }
    $l = @(); foreach ($r in 1..2) { $l += Ask ("Session $r. " + $long) $r }
    "| $label | {0:N1} | {1:N0} | {2:N1} | {3} | {4} |" -f ($s | Measure-Object -Average).Average, ($l.prompt_per_second | Measure-Object -Average).Average, ($l.predicted_per_second | Measure-Object -Average).Average, $l[0].prompt_n, $mem | Out-File $Out -Append -Encoding utf8
  } catch { "| $label | ERROR: $_ |||||" | Out-File $Out -Append -Encoding utf8 }
  finally { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }; Start-Sleep 3 }
}
"# done $(Get-Date -f HH:mm:ss)" | Out-File $Out -Append -Encoding utf8
