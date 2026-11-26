# End-to-end verification against the running router (Start-LocalAI.ps1) on :8080.
$out = 'C:\Users\Owner\llm\bench\verify.md'
$u = 'http://127.0.0.1:8080/v1/chat/completions'
function Chat($model, $msgs, $max = 400) {
  $body = @{ model = $model; messages = $msgs; max_tokens = $max } | ConvertTo-Json -Depth 6
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $r = Invoke-RestMethod $u -Method Post -ContentType 'application/json; charset=utf-8' -Body ([Text.Encoding]::UTF8.GetBytes($body)) -TimeoutSec 1800
  $sw.Stop(); $r | Add-Member wall $sw.Elapsed.TotalSeconds; $r
}
function Line($label, $r) {
  $t = $r.timings; $rc = $r.choices[0].message.reasoning_content
  "| $label | {0} | {1:N0} | {2:N1} | {3} | {4} | {5:N1} s |" -f $t.prompt_n, $t.prompt_per_second, $t.predicted_per_second, $t.predicted_n, $(if ($rc) { "~$([math]::Round($rc.Length/4)) tok" } else { '-' }), $r.wall
}
$ad = "Software Engineering Intern (Summer). Requirements: studying Computer Science; Python, Linux and Git; interest in HPC, performance optimisation and cloud infrastructure; good communication; agile teamwork. Responsibilities: write and test production code, profile services, improve CI pipelines, document findings. Benefits: mentoring, hybrid working in Belfast, stipend."
$cv = "MY CV: BSc Computer Science, Example University. Projects: Slurm job automation in Bash; roofline-model benchmarking of a stencil kernel; Python/numpy analysis. Skills: Python, Bash, Linux, Slurm, Git, some C."
function Ads($n) { (1..$n | ForEach-Object { "Advert ${_} (company $_): $ad" }) -join "`n" }

"# verify $(Get-Date)`n`n| test | prompt tok processed | prefill tok/s | gen tok/s | gen tok | thinking | wall time |`n|---|---|---|---|---|---|---|" | Out-File $out -Encoding utf8
try {
  # 1) Multi-turn with prompt-cache reuse
  $m1 = @(@{ role = 'user'; content = "$cv`n`nJOB ADVERTS:`n$(Ads 40)`n`nWhich three adverts fit my CV best? One line each." })
  $r1 = Chat 'qwen3-30b-think' $m1 400; Line 'think: turn 1 (CV + 40 ads)' $r1 | Out-File $out -Append -Encoding utf8
  $m2 = $m1 + @(@{ role = 'assistant'; content = $r1.choices[0].message.content }, @{ role = 'user'; content = 'Write two CV bullet points tailored to the first one.' })
  $r2 = Chat 'qwen3-30b-think' $m2 400; Line 'think: turn 2 (follow-up, cache reuse)' $r2 | Out-File $out -Append -Encoding utf8
  # 2) Deep context ~25k tokens
  $r3 = Chat 'qwen3-30b-think' @(@{ role = 'user'; content = "$cv`n`nJOB ADVERTS:`n$(Ads 280)`n`nHow many adverts mention Belfast? Answer briefly." }) 300
  Line 'think: deep context (~25k tok)' $r3 | Out-File $out -Append -Encoding utf8
  # 3) Thinking budget preset (model swap)
  $q = @(@{ role = 'user'; content = 'A loop streams 3 arrays of 1e8 doubles at 50 GB/s and does 2 FLOP per element on a 500 GFLOP/s CPU. Memory or compute bound? Runtime?' })
  $r4 = Chat 'qwen3-30b-think-fast' $q 2500; Line 'think-fast: budget 1024 (incl. model swap)' $r4 | Out-File $out -Append -Encoding utf8
  # 4) Instruct preset (model swap) + speed
  $r5 = Chat 'qwen3-30b-instruct' @(@{ role = 'user'; content = "Rewrite each skill line of this CV as a concise bullet starting with an action verb:`n$cv" }) 300
  Line 'instruct: CV rewrite (incl. model swap)' $r5 | Out-File $out -Append -Encoding utf8
  $r6 = Chat 'qwen3-30b-instruct' @(@{ role = 'user'; content = 'Explain the difference between a process and a thread with one example each.' }) 400
  Line 'instruct: short question (warm)' $r6 | Out-File $out -Append -Encoding utf8
  "`nSample answer (instruct CV rewrite):`n" + $r5.choices[0].message.content | Out-File $out -Append -Encoding utf8
  "`nSample answer (think-fast roofline):`n" + $r4.choices[0].message.content | Out-File $out -Append -Encoding utf8
} catch { "ERROR: $_" | Out-File $out -Append -Encoding utf8 }
"`n# done $(Get-Date -f HH:mm:ss)" | Out-File $out -Append -Encoding utf8
