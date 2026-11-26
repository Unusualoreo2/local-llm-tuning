# Round C: trade micro-batch working memory against expert placement, in the real server (32k q8 KV reserved).
$sb = 'C:\Users\Owner\llm\bench\serverbench.ps1'
$q8 = '-c 32768 -ctk q8_0 -ctv q8_0 -t 8'
$cfg = [ordered]@{
  'ub512 ncmoe1'  = "$q8 -ncmoe 1 -ub 512"
  'ub1024 ncmoe1' = "$q8 -ncmoe 1 -ub 1024"
  'ub512 ncmoe2'  = "$q8 -ncmoe 2 -ub 512"
  'ub1024 ncmoe2' = "$q8 -ncmoe 2 -ub 1024"
  'ub2048 ncmoe2' = "$q8 -ncmoe 2 -ub 2048"
  'ub2048 ncmoe3' = "$q8 -ncmoe 3 -ub 2048"
}
& $sb -Out 'C:\Users\Owner\llm\bench\roundC.md' -Configs $cfg
