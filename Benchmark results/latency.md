| run | prompt | first token (s) | total (s) | prompt tokens seen by model | output tokens |
|---|---|---|---|---|---|
| baseline (Open WebUI) | joke | 0.26 | 0.46 | 48 | ~19 |
| baseline (Open WebUI) | joke | 0.08 | 0.27 | 47 | ~18 |
| baseline (Open WebUI) | explain | 0.12 | 0.77 | 7187 | ~65 |
| baseline (Open WebUI) | explain | 1.75 | 2.32 | 90 | ~59 |
| BEFORE: browser session (built-in tools attached) | joke | 2.74 | 3.35 | 8024 | ~29 |
| AFTER: browser session, legacy tool mode | joke | 0.15 | 0.35 | 46 | ~18 |
| AFTER: browser session, legacy tool mode | joke | 0.10 | 0.28 | 46 | ~18 |
| AFTER: browser session, legacy tool mode | explain | 0.13 | 0.71 | 93 | ~62 |
| AFTER: browser session, legacy tool mode | explain | 0.09 | 0.65 | 91 | ~59 |
| FINAL: q4 KV, all on GPU, via chat page | joke | 0.22 | 0.49 | 58 | ~29 |
| FINAL: q4 KV, all on GPU, via chat page | joke | 0.09 | 0.25 | 47 | ~18 |
| FINAL: q4 KV, all on GPU, via chat page | explain | 0.11 | 0.68 | 99 | ~68 |
| FINAL: q4 KV, all on GPU, via chat page | explain | 0.09 | 0.64 | 98 | ~66 |
