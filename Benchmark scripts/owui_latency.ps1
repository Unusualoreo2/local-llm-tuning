# Time-to-first-token and total time for chat messages sent through Open WebUI's own API (same path as the browser).
param([string]$Label = 'baseline', [string]$Model = 'qwen3-30b-instruct', [int]$Reps = 3, [string]$Out = 'C:\Users\Owner\llm\bench\latency.md')
Add-Type -AssemblyName System.Net.Http
$token = (Get-Content 'owui_token.txt' -Raw).Trim()
$client = New-Object System.Net.Http.HttpClient; $client.Timeout = [TimeSpan]::FromMinutes(5)
$client.DefaultRequestHeaders.Authorization = New-Object System.Net.Http.Headers.AuthenticationHeaderValue('Bearer', $token)
$prompts = [ordered]@{ joke = 'Tell me a short joke.'; explain = 'In three sentences, what is a race condition?' }
if (-not (Test-Path $Out)) { "| run | prompt | first token (s) | total (s) | prompt tokens seen by model | output tokens |`n|---|---|---|---|---|---|" | Out-File $Out -Encoding utf8 }
foreach ($k in $prompts.Keys) { foreach ($rep in 1..$Reps) {
  $body = @{ model = $Model; stream = $true; session_id = "latency-test-$rep"; messages = @(@{ role = 'user'; content = "$($prompts[$k]) (#$rep $(Get-Random))" }) } | ConvertTo-Json -Depth 5
  $req = New-Object System.Net.Http.HttpRequestMessage([System.Net.Http.HttpMethod]::Post, 'http://127.0.0.1:3000/api/chat/completions')
  $req.Content = New-Object System.Net.Http.StringContent($body, [Text.Encoding]::UTF8, 'application/json')
  $sw = [Diagnostics.Stopwatch]::StartNew(); $first = $null; $n = 0
  $resp = $client.SendAsync($req, [System.Net.Http.HttpCompletionOption]::ResponseHeadersRead).Result
  $reader = New-Object IO.StreamReader($resp.Content.ReadAsStreamAsync().Result)
  while (-not $reader.EndOfStream) { $line = $reader.ReadLine(); if ($line -match '"content":\s*"(?!")') { if (-not $first) { $first = $sw.Elapsed.TotalSeconds }; $n++ } }
  $sw.Stop()
  $slot = (Invoke-RestMethod "http://127.0.0.1:8080/slots?model=$Model" -TimeoutSec 5)[0]
  "| $Label | $k | {0:N2} | {1:N2} | {2} | ~{3} |" -f $first, $sw.Elapsed.TotalSeconds, $slot.n_prompt_tokens, $n | Out-File $Out -Append -Encoding utf8
} }
