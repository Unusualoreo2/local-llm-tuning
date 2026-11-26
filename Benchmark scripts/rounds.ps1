# Round A: apps open. Round B: Discord / iCUE / Phone Link closed (user-approved), then reopened.
$sb = 'C:\Users\Owner\llm\bench\serverbench.ps1'
$cfg = [ordered]@{
  'q8 32k ncmoe1'       = '-c 32768 -ctk q8_0 -ctv q8_0 -ncmoe 1'
  'q8 32k ncmoe0'       = '-c 32768 -ctk q8_0 -ctv q8_0 -ncmoe 0'
  'f16 16k ncmoe1'      = '-c 16384 -ncmoe 1'
  'f16 16k ncmoe0'      = '-c 16384 -ncmoe 0'
  'q8 32k ncmoe1 ngram' = '-c 32768 -ctk q8_0 -ctv q8_0 -ncmoe 1 --spec-type ngram-mod'
}
& $sb -Out 'C:\Users\Owner\llm\bench\roundA-apps-open.md' -Configs $cfg

# Close VRAM-hungry background apps, remembering how to restart them
$names = 'Discord', 'iCUE', 'PhoneExperienceHost'
$restart = @{}
foreach ($n in $names) { Get-Process $n -ErrorAction SilentlyContinue | ForEach-Object { if ($_.Path -and -not $restart[$n]) { $restart[$n] = $_.Path } } }
$restart.GetEnumerator() | ForEach-Object { "$($_.Key)`t$($_.Value)" } | Out-File 'C:\Users\Owner\llm\bench\closed-apps.txt' -Encoding utf8
foreach ($n in $names) { Get-Process $n -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue }
Start-Sleep 5
$cfgB = [ordered]@{
  'q8 32k ncmoe1' = $cfg['q8 32k ncmoe1']
  'q8 32k ncmoe0' = $cfg['q8 32k ncmoe0']
  'f16 16k ncmoe0' = $cfg['f16 16k ncmoe0']
}
try { & $sb -Out 'C:\Users\Owner\llm\bench\roundB-apps-closed.md' -Configs $cfgB }
finally {
  # Reopen what was closed (Phone Link restarts itself on demand; Discord/iCUE start minimised where supported)
  foreach ($e in $restart.GetEnumerator()) {
    if ($e.Key -eq 'Discord') { $upd = Join-Path (Split-Path (Split-Path $e.Value)) 'Update.exe'; if (Test-Path $upd) { Start-Process $upd -ArgumentList '--processStart','Discord.exe','--process-start-args','--start-minimized' } else { Start-Process $e.Value } }
    elseif ($e.Key -eq 'iCUE') { Start-Process $e.Value -ArgumentList '--autorun' -ErrorAction SilentlyContinue }
  }
  "reopened: $($restart.Keys -join ', ')" | Out-File 'C:\Users\Owner\llm\bench\roundB-apps-closed.md' -Append -Encoding utf8
}
