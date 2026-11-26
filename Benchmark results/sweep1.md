# sweep1 11/24/2026 23:03:11

### placement (n-cpu-moe)  (23:03:11)
`llama-bench -ngl 99 -fa on -ctk q8_0 -ctv q8_0 -ncmoe 0,1,2,4 -p 2048 -n 128 -d 0,8192`
| model                          |       size |     params | backend    | ngl |  n_cpu_moe | type_k | type_v |  fa |            test |                  t/s |
| ------------------------------ | ---------: | ---------: | ---------- | --: | ---------: | -----: | -----: | --: | --------------: | -------------------: |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          0 |   q8_0 |   q8_0 |   1 |          pp2048 |       2307.29 ┬▒ 5.21 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          0 |   q8_0 |   q8_0 |   1 |           tg128 |        125.86 ┬▒ 1.18 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          0 |   q8_0 |   q8_0 |   1 |  pp2048 @ d8192 |        435.84 ┬▒ 3.99 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          0 |   q8_0 |   q8_0 |   1 |   tg128 @ d8192 |         93.27 ┬▒ 0.55 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |   q8_0 |   q8_0 |   1 |          pp2048 |       1992.86 ┬▒ 8.63 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |   q8_0 |   q8_0 |   1 |           tg128 |        113.93 ┬▒ 1.08 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |   q8_0 |   q8_0 |   1 |  pp2048 @ d8192 |       1268.14 ┬▒ 2.53 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |   q8_0 |   q8_0 |   1 |   tg128 @ d8192 |         93.95 ┬▒ 0.84 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          2 |   q8_0 |   q8_0 |   1 |          pp2048 |      1780.80 ┬▒ 14.51 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          2 |   q8_0 |   q8_0 |   1 |           tg128 |        105.65 ┬▒ 2.10 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          2 |   q8_0 |   q8_0 |   1 |  pp2048 @ d8192 |       1176.19 ┬▒ 1.58 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          2 |   q8_0 |   q8_0 |   1 |   tg128 @ d8192 |         88.15 ┬▒ 0.77 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          4 |   q8_0 |   q8_0 |   1 |          pp2048 |       1451.26 ┬▒ 7.78 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          4 |   q8_0 |   q8_0 |   1 |           tg128 |         91.17 ┬▒ 1.75 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          4 |   q8_0 |   q8_0 |   1 |  pp2048 @ d8192 |       1020.92 ┬▒ 2.18 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          4 |   q8_0 |   q8_0 |   1 |   tg128 @ d8192 |         77.78 ┬▒ 1.21 |

build: 82dd97047 (12686)

### ubatch  (23:06:39)
`llama-bench -ngl 99 -fa on -ctk q8_0 -ctv q8_0 -ncmoe 0 -ub 256,512,1024,2048 -p 2048 -n 0`
| model                          |       size |     params | backend    | ngl | n_ubatch | type_k | type_v |  fa |            test |                  t/s |
| ------------------------------ | ---------: | ---------: | ---------- | --: | -------: | -----: | -----: | --: | --------------: | -------------------: |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |      256 |   q8_0 |   q8_0 |   1 |          pp2048 |       1862.25 ┬▒ 3.70 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |      512 |   q8_0 |   q8_0 |   1 |          pp2048 |       2300.14 ┬▒ 4.49 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |     1024 |   q8_0 |   q8_0 |   1 |          pp2048 |        459.52 ┬▒ 2.59 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |     2048 |   q8_0 |   q8_0 |   1 |          pp2048 |       2738.98 ┬▒ 5.11 |

build: 82dd97047 (12686)

### load mode  (23:07:27)
`llama-bench -ngl 99 -fa on -ctk q8_0 -ctv q8_0 -ncmoe 0 -lm mmap,none -p 512 -n 128`
| model                          |       size |     params | backend    | ngl | type_k | type_v |  fa |         lm |            test |                  t/s |
| ------------------------------ | ---------: | ---------: | ---------- | --: | -----: | -----: | --: | ---------: | --------------: | -------------------: |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |   q8_0 |   q8_0 |   1 |       mmap |           pp512 |      2408.13 ┬▒ 12.34 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |   q8_0 |   q8_0 |   1 |       mmap |           tg128 |        126.20 ┬▒ 1.39 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |   q8_0 |   q8_0 |   1 |       none |           pp512 |      2413.84 ┬▒ 10.98 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |   q8_0 |   q8_0 |   1 |       none |           tg128 |        126.70 ┬▒ 1.14 |

build: 82dd97047 (12686)

# done 23:08:01
