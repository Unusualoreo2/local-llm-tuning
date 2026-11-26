# llama.cpp Vulkan sweep for Qwen3-30B-A3B-Thinking-2507 UD-Q3_K_XL on RX 9060 XT 16 GB
$lb = 'C:\Users\Owner\llm\llama-vulkan\llama-bench.exe'
$m = 'C:\Users\Owner\.ollama\models\blobs\sha256-490cf1f7bbb9d8c7e3f9b257d7f4ff77165da15532d08c1850fb2170240fbcb9'
$out = 'C:\Users\Owner\llm\bench\sweep1.md'
function LB([string]$label, [string[]]$a) {
  "`n### $label  ($(Get-Date -f HH:mm:ss))`n``llama-bench $($a -join ' ')``" | Out-File $out -Append -Encoding utf8
  & $lb -m $m -r 3 -o md @a 2>$null | Out-File $out -Append -Encoding utf8
}
"# sweep1 $(Get-Date)" | Out-File $out -Encoding utf8
$base = @('-ngl','99','-fa','on','-ctk','q8_0','-ctv','q8_0')
# 1) placement: experts of N layers on CPU (0 = all on GPU), at empty and 8k-deep context
LB 'placement (n-cpu-moe)' ($base + @('-ncmoe','0,1,2,4','-p','2048','-n','128','-d','0,8192'))
# 2) micro-batch size for prefill
LB 'ubatch' ($base + @('-ncmoe','0','-ub','256,512,1024,2048','-p','2048','-n','0'))
# 3) load mode
LB 'load mode' ($base + @('-ncmoe','0','-lm','mmap,none','-p','512','-n','128'))
"`n# done $(Get-Date -f HH:mm:ss)" | Out-File $out -Append -Encoding utf8
