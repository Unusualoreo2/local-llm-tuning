# Speculative-decoding test: real chat completions through llama-server (Vulkan), qwen3-30b UD-Q3_K_XL.
param([string]$ExtraBase = '')
$srv = 'C:\Users\Owner\llm\llama-vulkan\llama-server.exe'
$m = 'C:\Users\Owner\.ollama\models\blobs\sha256-490cf1f7bbb9d8c7e3f9b257d7f4ff77165da15532d08c1850fb2170240fbcb9'
$draft = 'C:\Users\Owner\llm\models\Qwen3-0.6B-Q8_0.gguf'
$out = 'C:\Users\Owner\llm\bench\spec.md'
$port = 8090
$base = @('-m', $m, '-c', '32768', '-ngl', '99', '-fa', 'on', '-ctk', 'q8_0', '-ctv', 'q8_0', '--jinja', '--port', "$port", '--host', '127.0.0.1', '-np', '1', '--no-webui')
if ($ExtraBase) { $base += ($ExtraBase -split ' ') }

$cv = @"
EDUCATION: BSc Computer Science, Example University, 2025-2029.
EXPERIENCE: Personal projects. Wrote Bash scripts to submit Slurm jobs. Benchmarked a stencil code and made roofline plots. Used Python and numpy. Know Linux well.
SKILLS: Python, Bash, Linux, Slurm, Git, some C.
"@
$prompts = [ordered]@{
  code   = 'Write a Python function that applies a 2D 5-point Jacobi stencil to a numpy array for N iterations, vectorised, with type hints and a docstring. Then write a Slurm batch script that runs it with 8 CPUs. Code only, no explanation.'
  cv     = "Rewrite this CV section so every bullet is concise and starts with an action verb. Keep all facts, invent nothing, and return the full CV section:`n`n$cv"
  reason = 'A cache line is 64 bytes and a double is 8 bytes. A loop reads two arrays and writes one, 10^8 doubles each, on a machine with 50 GB/s memory bandwidth and 500 GFLOP/s peak, doing 2 FLOPs per element. Is it compute or memory bound, and what is the expected runtime? Be concise.'
}
function Run-Server([string]$label, [string[]]$extra) {
  $args2 = $base + $extra
  "`n### $label  ($(Get-Date -f HH:mm:ss))`n``llama-server $($extra -join ' ')``" | Out-File $out -Append -Encoding utf8
  $log = "C:\Users\Owner\llm\bench\server-$($label -replace '\W','_').log"
  $p = Start-Process $srv -ArgumentList $args2 -RedirectStandardError $log -RedirectStandardOutput "$log.out" -WindowStyle Hidden -PassThru
  try {
    $ok = $false
    for ($i = 0; $i -lt 180; $i++) { try { $h = Invoke-RestMethod "http://127.0.0.1:$port/health" -TimeoutSec 2; if ($h.status -eq 'ok') { $ok = $true; break } } catch {}; if ($p.HasExited) { break }; Start-Sleep 1 }
    if (-not $ok) { "server failed to start; log tail:`n" + ((Get-Content $log -Tail 8) -join "`n") | Out-File $out -Append -Encoding utf8; return }
    "| prompt | rep | gen tok/s | prefill tok/s | tokens | draft accepted |`n|---|---|---|---|---|---|" | Out-File $out -Append -Encoding utf8
    foreach ($k in $prompts.Keys) { foreach ($rep in 1..2) {
      $body = @{ messages = @(@{ role = 'user'; content = $prompts[$k] }); max_tokens = 600; temperature = 0.6; top_p = 0.95; top_k = 20; min_p = 0; seed = $rep } | ConvertTo-Json -Depth 5
      try {
        $r = Invoke-RestMethod "http://127.0.0.1:$port/v1/chat/completions" -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 600
        $t = $r.timings
        $acc = if ($t.draft_n) { "{0}/{1} ({2:P0})" -f $t.draft_n_accepted, $t.draft_n, ($t.draft_n_accepted / [math]::Max(1, $t.draft_n)) } else { '-' }
        "| $k | $rep | {0:N1} | {1:N0} | {2} | {3} |" -f $t.predicted_per_second, $t.prompt_per_second, $t.predicted_n, $acc | Out-File $out -Append -Encoding utf8
      } catch { "| $k | $rep | ERROR $_ | | | |" | Out-File $out -Append -Encoding utf8 }
    } }
    ((Get-Content $log) | Select-String 'n_cpu_moe|overflow|offloaded|KV buffer size|draft' | Select-Object -First 6 | ForEach-Object { '    log: ' + $_.Line.Trim() }) -join "`n" | Out-File $out -Append -Encoding utf8
  } finally { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }; Start-Sleep 3 }
}
"# spec test $(Get-Date)" | Out-File $out -Encoding utf8
$d = @('-md', $draft, '-ngld', 'all', '-ctkd', 'q8_0', '-ctvd', 'q8_0', '--spec-draft-p-min', '0.75')
Run-Server 'baseline ncmoe1' @('-ncmoe', '1')
Run-Server 'baseline ncmoe2' @('-ncmoe', '2')
Run-Server 'ngram-mod ncmoe1' @('-ncmoe', '1', '--spec-type', 'ngram-mod')
Run-Server 'draft n8 ncmoe2' (@('-ncmoe', '2', '--spec-type', 'draft-simple', '--spec-draft-n-max', '8') + $d)
Run-Server 'draft n16 ncmoe2' (@('-ncmoe', '2', '--spec-type', 'draft-simple', '--spec-draft-n-max', '16') + $d)
Run-Server 'draft n8 + ngram ncmoe2' (@('-ncmoe', '2', '--spec-type', 'draft-simple,ngram-mod', '--spec-draft-n-max', '8') + $d)
"`n# done $(Get-Date -f HH:mm:ss)" | Out-File $out -Append -Encoding utf8
