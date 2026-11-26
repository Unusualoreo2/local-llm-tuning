# Deep-context follow-up: KV-cache type vs speed AND recall (a planted "needle" advert in the middle of the context).
$srv = 'C:\Users\Owner\llm\llama-vulkan\llama-server.exe'
$m = 'C:\Users\Owner\llm\models\Qwen3-30B-A3B-Thinking-2507-UD-Q3_K_XL.gguf'
$out = 'C:\Users\Owner\llm\bench\deep2.md'
$port = 8090
$common = @('-m', $m, '-ngl', '99', '-fa', 'on', '--jinja', '--port', "$port", '--host', '127.0.0.1', '-np', '1', '--no-webui', '-t', '8', '-b', '2048', '-ub', '512', '--cache-ram', '0', '-c', '32768')
$ad = "Software Engineering Intern (Summer). Requirements: studying Computer Science; Python, Linux and Git; interest in HPC, performance optimisation and cloud infrastructure; good communication; agile teamwork. Responsibilities: write and test production code, profile services, improve CI pipelines, document findings. Benefits: mentoring, hybrid working in Belfast, stipend."
$needle = "HPC Research Intern at Lagan Analytics, based in Derry. Stipend 3,150 pounds per month. Applications close on 14 March. Requires experience with Slurm and the roofline model."
function Prompt($n) {
  $mid = [math]::Floor($n / 2)
  $lines = 1..$n | ForEach-Object { if ($_ -eq $mid) { "Advert ${_} (Lagan Analytics): $needle" } else { "Advert ${_} (company $_): $ad" } }
  "JOB ADVERTS:`n" + ($lines -join "`n") + "`n`nOne advert is from Lagan Analytics. Give its location, monthly stipend and closing date, in one line."
}
function Mem { $c = (Get-Counter '\GPU Adapter Memory(*)\Dedicated Usage','\GPU Adapter Memory(*)\Shared Usage' -ErrorAction SilentlyContinue).CounterSamples
  "{0:N2}/{1:N2}" -f (($c | Where-Object Path -like '*dedicated*' | Measure-Object CookedValue -Maximum).Maximum/1GB), (($c | Where-Object Path -like '*shared*' | Measure-Object CookedValue -Maximum).Maximum/1GB) }
$tests = [ordered]@{
  'K q8 / V q8, ncmoe1'   = '-ctk q8_0 -ctv q8_0 -ncmoe 1'
  'K q4 / V q4, ncmoe1'   = '-ctk q4_0 -ctv q4_0 -ncmoe 1'
  'K q8 / V q4, ncmoe1'   = '-ctk q8_0 -ctv q4_0 -ncmoe 1'
  'K q4 / V q4, ncmoe0'   = '-ctk q4_0 -ctv q4_0 -ncmoe 0'
  'K f16 / V f16, ncmoe7' = '-ctk f16 -ctv f16 -ncmoe 7'
}
"# deep2 (speed + recall) $(Get-Date)`n`n| KV cache, placement | context tok | prefill tok/s | gen tok/s | recall (Derry / 3,150 / 14 March) | GPU ded/shared GiB |`n|---|---|---|---|---|---|" | Out-File $out -Encoding utf8
foreach ($k in $tests.Keys) {
  $log = "C:\Users\Owner\llm\bench\deep2-$($k -replace '\W','_').log"
  $p = Start-Process $srv -ArgumentList ($common + ($tests[$k] -split ' ')) -RedirectStandardError $log -RedirectStandardOutput "$log.out" -WindowStyle Hidden -PassThru
  try {
    $ok = $false
    for ($i = 0; $i -lt 180; $i++) { try { if ((Invoke-RestMethod "http://127.0.0.1:$port/health" -TimeoutSec 2).status -eq 'ok') { $ok = $true; break } } catch {}; if ($p.HasExited) { break }; Start-Sleep 1 }
    if (-not $ok) { "| $k | FAILED: $((Get-Content $log -Tail 2) -join ' / ') |||||" | Out-File $out -Append -Encoding utf8; continue }
    foreach ($n in 280, 380) {
      $body = @{ messages = @(@{ role = 'user'; content = (Prompt $n) }); max_tokens = 1500; temperature = 0.6; top_p = 0.95; top_k = 20; min_p = 0; seed = 7 } | ConvertTo-Json -Depth 5
      try { $r = Invoke-RestMethod "http://127.0.0.1:$port/v1/chat/completions" -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 1800
        $t = $r.timings; $a = $r.choices[0].message.content
        $hits = @('Derry', '3,150', '14 March') | Where-Object { $a -match [regex]::Escape($_) -or ($_ -eq '3,150' -and $a -match '3150') }
        $rec = "$($hits.Count)/3" + $(if ($hits.Count -lt 3) { ": " + (($a -replace '\s+', ' ').Substring(0, [math]::Min(80, $a.Length))) } else { '' })
        "| $k | {0} | {1:N0} | {2:N1} | {3} | {4} |" -f $t.prompt_n, $t.prompt_per_second, $t.predicted_per_second, $rec, (Mem) | Out-File $out -Append -Encoding utf8 }
      catch { "| $k | $n ads | ERROR $_ ||||" | Out-File $out -Append -Encoding utf8 }
    }
  } finally { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }; Start-Sleep 3 }
}
"`n# done $(Get-Date -f HH:mm:ss)" | Out-File $out -Append -Encoding utf8
