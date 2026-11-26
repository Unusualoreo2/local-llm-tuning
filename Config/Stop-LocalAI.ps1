# Stop the local AI (llama-server + Open WebUI) and free the GPU.
$root = 'C:\Users\Owner\llm'
Get-CimInstance Win32_Process | Where-Object {
  ($_.ExecutablePath -like "$root\llama-vulkan\*") -or
  ($_.ExecutablePath -like "$root\openwebui\*") -or
  ($_.Name -eq 'python.exe' -and $_.CommandLine -like '*open-webui*serve*')
} | ForEach-Object { Write-Host "Stopping $($_.Name) ($($_.ProcessId))"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Write-Host 'Local AI stopped.'
