# Clean benchmark session 11/25/2026 00:40:05
Model: Qwen3-30B-A3B-Instruct-2507 UD-Q3_K_XL, llama-server b12686 Vulkan, 32k context, ubatch 512, 8 threads. Local AI stopped; guard checked before each config.

## A. KV cache type vs context depth

| config | context tok | prefill tok/s | gen tok/s | recall | GPU ded/shared GiB |
|---|---|---|---|---|---|
| KV q8/q8, ncmoe1 (current) | 3090 | 1,718 | 71.5 | 3/3 | 15.12/1.46 |
| KV q8/q8, ncmoe1 (current) | 21925 | 1,181 | 26.5 | 3/3 | 15.15/1.45 |
| KV q8/q8, ncmoe1 (current) | 29824 | 1,012 | 20.9 | 3/3 | 15.17/1.45 |
| KV q4/q4, ncmoe1 | 3090 | 1,571 | 95.8 | 3/3 | 14.96/0.85 |
| KV q4/q4, ncmoe1 | 21924 | 778 | 73.0 | 3/3 | 14.95/0.85 |
| KV q4/q4, ncmoe1 | 29825 | 630 | 62.5 | 3/3 | 14.97/0.85 |
| KV q4/q4, ncmoe0 | 3089 | 1,825 | 107.0 | 3/3 | 15.16/0.83 |
| KV q4/q4, ncmoe0 | 21925 | 833 | 78.9 | 3/3 | 15.16/0.83 |
| KV q4/q4, ncmoe0 | 29826 | 666 | 69.9 | 3/3 | 15.15/0.83 |
| KV q8/q4, ncmoe1 | 3090 | 1,475 | 95.8 | 3/3 | 15.27/0.85 |
| KV q8/q4, ncmoe1 | 21924 | 759 | 72.0 | 3/3 | 15.28/0.85 |
| KV q8/q4, ncmoe1 | 29826 | 608 | 65.2 | 3/3 | 15.27/0.85 |
| KV f16/f16, ncmoe7 | 3090 | 953 | 44.8 | 3/3 | 14.53/1.85 |
| KV f16/f16, ncmoe7 | 21924 | 764 | 13.3 | 3/3 | 14.53/1.85 |
| KV f16/f16, ncmoe7 | 29824 | 674 | 10.1 | 3/3 | 14.53/1.85 |

## B. Logical batch size (-b), KV q8/q8, ncmoe1

| config | context tok | prefill tok/s | gen tok/s | recall | GPU ded/shared GiB |
|---|---|---|---|---|---|
| b 8192 | 3089 | 1,750 | 68.1 | 3/3 | 15.05/1.45 |
| b 8192 | 21926 | 1,167 | 24.6 | 3/3 | 15.09/1.45 |
| b 16384 | 3088 | 1,762 | 71.1 | 3/3 | 15.05/1.45 |
| b 16384 | 21925 | 1,166 | 25.1 | 3/3 | 15.09/1.45 |

## C. Vulkan environment flags (llama-bench, ncmoe1, q8 KV, 3 reps)


### no flags (baseline)
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |           pp512 |       2036.45 ┬▒ 8.06 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |           tg128 |        113.85 ┬▒ 1.56 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |   pp512 @ d8192 |      1300.48 ┬▒ 16.72 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |   tg128 @ d8192 |         94.56 ┬▒ 1.62 |

### GGML_VK_ALLOW_GRAPHICS_QUEUE
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |           pp512 |      2056.96 ┬▒ 21.97 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |           tg128 |        114.24 ┬▒ 1.74 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |   pp512 @ d8192 |      1300.04 ┬▒ 18.19 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |   tg128 @ d8192 |         94.63 ┬▒ 1.45 |

### GGML_VK_DISABLE_MMVQ
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |           pp512 |      2044.89 ┬▒ 20.72 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |           tg128 |        115.78 ┬▒ 1.70 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |   pp512 @ d8192 |      1291.95 ┬▒ 14.42 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |   tg128 @ d8192 |         95.55 ┬▒ 1.55 |

### GGML_VK_ALLOW_GRAPHICS_QUEUE + GGML_VK_DISABLE_MMVQ
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |           pp512 |      2071.96 ┬▒ 28.72 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |           tg128 |        115.56 ┬▒ 1.19 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |   pp512 @ d8192 |      1285.28 ┬▒ 20.21 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |       8 |   q8_0 |   q8_0 |   1 |   tg128 @ d8192 |         94.48 ┬▒ 1.42 |

# done 00:50:23
