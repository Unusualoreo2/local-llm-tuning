param([string]$Model = 'qwen3.5:4b', [int]$Ctx = 8192, [int]$Gpu = -1, [int]$Threads = 0, [int]$Batch = 0, [int]$Runs = 2, [int]$Port = 11434, [int]$LongLines = 0, [string]$Tag = '')
$url = "http://127.0.0.1:$Port/api/generate"
$prompt = "Explain how the roofline model is used to analyse HPC kernel performance, with a worked example. About 300 words."
if ($LongLines -gt 0) { $prompt = ((1..$LongLines | ForEach-Object { "Line ${_}: The student optimised a Slurm batch job for stencil kernel variant $_, measuring memory bandwidth of $($_*3) GB/s and FLOP rate on node $($_ % 17)." }) -join "`n") + "`n`nSummarise the above in 300 words." }
$opts = @{ num_ctx = $Ctx; num_predict = 400; temperature = 0; seed = 1 }
if ($Gpu -ge 0) { $opts.num_gpu = $Gpu }
if ($Threads -gt 0) { $opts.num_thread = $Threads }
if ($Batch -gt 0) { $opts.num_batch = $Batch }
function Call($p) { Invoke-RestMethod $url -Method Post -ContentType 'application/json' -TimeoutSec 900 -Body (@{model=$Model;prompt=$p;stream=$false;think=$false;options=$opts} | ConvertTo-Json -Depth 5) }
$null = Call 'hi'
$pp = @(); $tg = @(); $n = 0
for ($i = 1; $i -le $Runs; $i++) {
  # vary prompt per run so the prompt cache cannot skip prefill
  $r = Call ("Run $i $(Get-Random). " + $prompt)
  $pp += $r.prompt_eval_count / ($r.prompt_eval_duration/1e9); $tg += $r.eval_count / ($r.eval_duration/1e9); $n = $r.prompt_eval_count
}
$ps = (Invoke-RestMethod "http://127.0.0.1:$Port/api/ps").models | Where-Object { $_.name -eq $Model -or $_.name -eq "${Model}:latest" } | Select-Object -First 1
"{0,-22} ctx={1,-6} batch={2,-4} thr={3,-2} | prefill {4,7:N0} tok/s ({5} tok) | gen {6,6:N1} tok/s | VRAM {7:N2} GiB of {8:N2}" -f "$Model $Tag",$Ctx,$Batch,$Threads,($pp | Measure-Object -Average).Average,$n,($tg | Measure-Object -Average).Average,($ps.size_vram/1GB),($ps.size/1GB)
