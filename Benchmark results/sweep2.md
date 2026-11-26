# sweep2 11/24/2026 23:16:09

### ubatch @ ncmoe 1  (23:16:09)
`llama-bench -ngl 99 -fa on -ctk q8_0 -ctv q8_0 -ncmoe 1 -ub 512,1024,2048 -b 2048 -p 2048 -n 0 -d 0,8192`
| model                          |       size |     params | backend    | ngl |  n_cpu_moe | n_ubatch | type_k | type_v |  fa |            test |                  t/s |
| ------------------------------ | ---------: | ---------: | ---------- | --: | ---------: | -------: | -----: | -----: | --: | --------------: | -------------------: |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |      512 |   q8_0 |   q8_0 |   1 |          pp2048 |      1997.55 ┬▒ 17.15 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |      512 |   q8_0 |   q8_0 |   1 |  pp2048 @ d8192 |      1264.45 ┬▒ 10.25 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |     1024 |   q8_0 |   q8_0 |   1 |          pp2048 |      2346.06 ┬▒ 18.35 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |     1024 |   q8_0 |   q8_0 |   1 |  pp2048 @ d8192 |        354.37 ┬▒ 4.28 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |     2048 |   q8_0 |   q8_0 |   1 |          pp2048 |      2574.61 ┬▒ 21.78 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |     2048 |   q8_0 |   q8_0 |   1 |  pp2048 @ d8192 |       1517.12 ┬▒ 3.46 |

build: 82dd97047 (12686)

### threads @ ncmoe 2 (8 = P-cores only)  (23:17:18)
`llama-bench -ngl 99 -fa on -ctk q8_0 -ctv q8_0 -ncmoe 2 -t 6,8,12,16 -p 512 -n 128 -d 4096`
| model                          |       size |     params | backend    | ngl |  n_cpu_moe | threads | type_k | type_v |  fa |            test |                  t/s |
| ------------------------------ | ---------: | ---------: | ---------- | --: | ---------: | ------: | -----: | -----: | --: | --------------: | -------------------: |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          2 |       6 |   q8_0 |   q8_0 |   1 |   pp512 @ d4096 |      1391.17 ┬▒ 25.79 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          2 |       6 |   q8_0 |   q8_0 |   1 |   tg128 @ d4096 |         93.35 ┬▒ 1.06 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          2 |       8 |   q8_0 |   q8_0 |   1 |   pp512 @ d4096 |      1418.48 ┬▒ 18.79 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          2 |       8 |   q8_0 |   q8_0 |   1 |   tg128 @ d4096 |         94.89 ┬▒ 0.92 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          2 |      12 |   q8_0 |   q8_0 |   1 |   pp512 @ d4096 |      1402.73 ┬▒ 30.84 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          2 |      12 |   q8_0 |   q8_0 |   1 |   tg128 @ d4096 |         94.37 ┬▒ 0.89 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          2 |      16 |   q8_0 |   q8_0 |   1 |   pp512 @ d4096 |       1360.42 ┬▒ 5.85 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          2 |      16 |   q8_0 |   q8_0 |   1 |   tg128 @ d4096 |         91.84 ┬▒ 1.71 |

build: 82dd97047 (12686)

### deep context @ ncmoe 1  (23:18:07)
`llama-bench -ngl 99 -fa on -ctk q8_0 -ctv q8_0 -ncmoe 1 -ub 2048 -b 2048 -p 512 -n 128 -d 16384,28672`
| model                          |       size |     params | backend    | ngl |  n_cpu_moe | n_ubatch | type_k | type_v |  fa |            test |                  t/s |
| ------------------------------ | ---------: | ---------: | ---------- | --: | ---------: | -------: | -----: | -----: | --: | --------------: | -------------------: |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |     2048 |   q8_0 |   q8_0 |   1 |  pp512 @ d16384 |        272.88 ┬▒ 5.57 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |     2048 |   q8_0 |   q8_0 |   1 |  tg128 @ d16384 |         73.63 ┬▒ 2.18 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |     2048 |   q8_0 |   q8_0 |   1 |  pp512 @ d28672 |        235.39 ┬▒ 3.29 |
| qwen3moe 30B.A3B Q3_K - Medium |  12.88 GiB |    30.53 B | Vulkan     |  99 |          1 |     2048 |   q8_0 |   q8_0 |   1 |  tg128 @ d28672 |         11.43 ┬▒ 0.07 |

build: 82dd97047 (12686)

# done 23:22:08
