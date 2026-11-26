$sp = "$PSScriptRoot"
$out = "$sp\repeat.txt"; $m = 'qwen3-30b-max'
function Mem { $c = Get-Counter '\GPU Adapter Memory(*)\Dedicated Usage','\GPU Adapter Memory(*)\Shared Usage' -ErrorAction SilentlyContinue
  $d = ($c.CounterSamples | Where-Object Path -like '*dedicated*' | Measure-Object CookedValue -Maximum).Maximum
  $s = ($c.CounterSamples | Where-Object Path -like '*shared*' | Measure-Object CookedValue -Maximum).Maximum
  "dedicated {0:N2} GiB, shared {1:N2} GiB" -f ($d/1GB), ($s/1GB) }
"=== repeat start $(Get-Date -f HH:mm:ss)  idle: $(Mem)" | Out-File $out -Encoding utf8
foreach ($rep in 1..3) {
  foreach ($c in @(32768, 24576, 16384)) {
    ollama stop $m | Out-Null; Start-Sleep 3
    $r = & "$sp\bench.ps1" -Model $m -Ctx $c -Batch 512 -Runs 2 -LongLines 80 -Tag "rep$rep"
    $proc = (ollama ps | Select-String $m).Line -replace '\s{2,}', ' | '
    "$r | $(Mem) | $proc" | Out-File $out -Append -Encoding utf8
  }
}
"=== repeat done $(Get-Date -f HH:mm:ss)" | Out-File $out -Append -Encoding utf8
