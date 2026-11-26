# Sweep 2: ubatch and CPU threads with the stable placement (experts of 1-2 layers on CPU)
$lb = 'C:\Users\Owner\llm\llama-vulkan\llama-bench.exe'
$m = 'C:\Users\Owner\.ollama\models\blobs\sha256-490cf1f7bbb9d8c7e3f9b257d7f4ff77165da15532d08c1850fb2170240fbcb9'
$out = 'C:\Users\Owner\llm\bench\sweep2.md'
function LB([string]$label, [string[]]$a) {
  "`n### $label  ($(Get-Date -f HH:mm:ss))`n``llama-bench $($a -join ' ')``" | Out-File $out -Append -Encoding utf8
  & $lb -m $m -r 3 -o md @a 2>$null | Out-File $out -Append -Encoding utf8
}
"# sweep2 $(Get-Date)" | Out-File $out -Encoding utf8
$base = @('-ngl','99','-fa','on','-ctk','q8_0','-ctv','q8_0')
LB 'ubatch @ ncmoe 1' ($base + @('-ncmoe','1','-ub','512,1024,2048','-b','2048','-p','2048','-n','0','-d','0,8192'))
LB 'threads @ ncmoe 2 (8 = P-cores only)' ($base + @('-ncmoe','2','-t','6,8,12,16','-p','512','-n','128','-d','4096'))
LB 'deep context @ ncmoe 1' ($base + @('-ncmoe','1','-ub','2048','-b','2048','-p','512','-n','128','-d','16384,28672'))
"`n# done $(Get-Date -f HH:mm:ss)" | Out-File $out -Append -Encoding utf8
