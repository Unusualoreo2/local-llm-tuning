# 64k context search + OC baseline 11/25/2026 01:30:51
Instruct-2507 UD-Q3_K_XL, q4_0 KV, ubatch 512, 8 threads. Local AI stopped; guard on.

## A. 64k context: experts kept in RAM vs speed at depth

| config | context tok | prefill tok/s | gen tok/s | recall | GPU ded/shared GiB |
|---|---|---|---|---|---|
| 64k ncmoe0 | 3089 | 1,670 | 78.0 | 3/3 | 14.96/1.84 |
| 64k ncmoe0 | 21925 | 602 | 28.2 | 3/3 | 14.95/1.84 |
| 64k ncmoe0 | 50364 | 297 | 13.4 | 3/3 | 15.01/1.86 |
| 64k ncmoe2 | 3090 | 1,299 | 70.4 | 3/3 | 14.87/1.60 |
| 64k ncmoe2 | 21924 | 586 | 33.4 | 3/3 | 14.85/1.60 |
| 64k ncmoe2 | 50365 | 310 | 18.2 | 3/3 | 14.84/1.60 |
| 64k ncmoe4 | 3089 | 1,101 | 72.7 | 3/3 | 15.00/0.88 |
| 64k ncmoe4 | 21926 | 668 | 63.0 | 3/3 | 15.01/0.88 |
| 64k ncmoe4 | 50365 | 387 | 45.8 | 3/3 | 15.00/0.88 |
| 64k ncmoe6 | 3090 | 962 | 69.6 | 3/3 | 14.51/0.88 |
| 64k ncmoe6 | 21925 | 623 | 54.4 | 3/3 | 14.52/0.88 |
| 64k ncmoe6 | 50366 | 370 | 42.9 | 3/3 | 14.51/0.90 |

## B. VRAM-overclock baseline (llama-bench, final 32k settings, 5 reps)

| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |       8 |   q4_0 |   q4_0 |   1 |           pp512 |       2308.38 ┬▒ 5.04 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |       8 |   q4_0 |   q4_0 |   1 |           tg128 |        126.73 ┬▒ 1.18 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |       8 |   q4_0 |   q4_0 |   1 |   pp512 @ d8192 |       944.66 ┬▒ 14.10 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |       8 |   q4_0 |   q4_0 |   1 |   tg128 @ d8192 |        104.20 ┬▒ 0.89 |
GPU: AMD Radeon RX 9060 XT; driver 32.0.32029.2010

# done 01:45:07
