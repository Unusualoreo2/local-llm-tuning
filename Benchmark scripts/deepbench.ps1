# Deep-context benchmark in llama-server: generation speed once the context is actually filled.
$srv = 'C:\Users\Owner\llm\llama-vulkan\llama-server.exe'
$m = 'C:\Users\Owner\llm\models\Qwen3-30B-A3B-Thinking-2507-UD-Q3_K_XL.gguf'
$out = 'C:\Users\Owner\llm\bench\deep.md'
$port = 8090
$common = @('-m', $m, '-ngl', '99', '-fa', 'on', '--jinja', '--port', "$port", '--host', '127.0.0.1', '-np', '1', '--no-webui', '-t', '8', '-b', '2048', '--cache-ram', '0')
$ad = "Software Engineering Intern (Summer). Requirements: studying Computer Science; Python, Linux and Git; interest in HPC, performance optimisation and cloud infrastructure; good communication; agile teamwork. Responsibilities: write and test production code, profile services, improve CI pipelines, document findings. Benefits: mentoring, hybrid working in Belfast, stipend."
function Prompt($n) { "JOB ADVERTS:`n" + ((1..$n | ForEach-Object { "Advert ${_} (company $_): $ad" }) -join "`n") + "`n`nIn two sentences, what do these adverts have in common?" }
function Mem { $c = (Get-Counter '\GPU Adapter Memory(*)\Dedicated Usage','\GPU Adapter Memory(*)\Shared Usage' -ErrorAction SilentlyContinue).CounterSamples
  "{0:N2}/{1:N2}" -f (($c | Where-Object Path -like '*dedicated*' | Measure-Object CookedValue -Maximum).Maximum/1GB), (($c | Where-Object Path -like '*shared*' | Measure-Object CookedValue -Maximum).Maximum/1GB) }
$tests = [ordered]@{
  '32k q8 ncmoe1 (current)' = @('-c 32768 -ctk q8_0 -ctv q8_0 -ncmoe 1 -ub 512', @(280))
  '32k q8 ncmoe2'           = @('-c 32768 -ctk q8_0 -ctv q8_0 -ncmoe 2 -ub 512', @(280))
  '32k q8 ncmoe3'           = @('-c 32768 -ctk q8_0 -ctv q8_0 -ncmoe 3 -ub 512', @(280))
  '32k q8 ncmoe4'           = @('-c 32768 -ctk q8_0 -ctv q8_0 -ncmoe 4 -ub 512', @(280))
  '32k q4 ncmoe1'           = @('-c 32768 -ctk q4_0 -ctv q4_0 -ncmoe 1 -ub 512', @(280))
  '64k q8 ncmoe9'           = @('-c 65536 -ctk q8_0 -ctv q8_0 -ncmoe 9 -ub 512', @(280, 740))
  '64k q4 ncmoe3'           = @('-c 65536 -ctk q4_0 -ctv q4_0 -ncmoe 3 -ub 512', @(280, 740))
  '128k q4 ncmoe12'         = @('-c 131072 -ctk q4_0 -ctv q4_0 -ncmoe 12 -ub 512', @(280, 740))
}
"# deep context $(Get-Date)`n`n| config | prompt tok | prefill tok/s | gen tok/s @ depth | GPU ded/shared GiB after |`n|---|---|---|---|---|" | Out-File $out -Encoding utf8
foreach ($k in $tests.Keys) {
  $log = "C:\Users\Owner\llm\bench\deep-$($k -replace '\W','_').log"
  $p = Start-Process $srv -ArgumentList ($common + ($tests[$k][0] -split ' ')) -RedirectStandardError $log -RedirectStandardOutput "$log.out" -WindowStyle Hidden -PassThru
  try {
    $ok = $false
    for ($i = 0; $i -lt 180; $i++) { try { if ((Invoke-RestMethod "http://127.0.0.1:$port/health" -TimeoutSec 2).status -eq 'ok') { $ok = $true; break } } catch {}; if ($p.HasExited) { break }; Start-Sleep 1 }
    if (-not $ok) { "| $k | FAILED: $((Get-Content $log -Tail 2) -join ' / ') ||||" | Out-File $out -Append -Encoding utf8; continue }
    foreach ($n in $tests[$k][1]) {
      $body = @{ messages = @(@{ role = 'user'; content = (Prompt $n) }); max_tokens = 300; temperature = 0.6; top_p = 0.95; top_k = 20; min_p = 0 } | ConvertTo-Json -Depth 5
      try { $t = (Invoke-RestMethod "http://127.0.0.1:$port/v1/chat/completions" -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 1800).timings
        "| $k | {0} | {1:N0} | {2:N1} | {3} |" -f $t.prompt_n, $t.prompt_per_second, $t.predicted_per_second, (Mem) | Out-File $out -Append -Encoding utf8 }
      catch { "| $k | $n ads | ERROR $_ ||||" | Out-File $out -Append -Encoding utf8 }
    }
  } finally { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }; Start-Sleep 3 }
}
"`n# done $(Get-Date -f HH:mm:ss)" | Out-File $out -Append -Encoding utf8
