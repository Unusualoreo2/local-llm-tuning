# Local AI on this PC: setup, tuning log and decisions
Started 2026-11-24. Everything lives in `C:\Users\Owner\llm`. Raw benchmark output is in `bench\`.

## Hardware
| Part | Detail | Notes |
|---|---|---|
| CPU | Intel i7-12700KF: 8 P-cores + 4 E-cores, 20 threads | No integrated GPU, so the display also uses the RX 9060 XT's VRAM (~1-2 GiB) |
| RAM | 2 x 16 GB DDR4-3200, dual channel (~51 GB/s) | Running at rated speed |
| GPU | AMD Radeon RX 9060 XT 16 GB (RDNA4, gfx1200), ~320 GB/s | PCIe 5.0 x16 link, Resizable BAR on, driver 32.0.32029.2010 (18 Nov 2026) |
| Disk | C: ~120 GB free after setup | |
| OS | Windows 11 Home | Power plan changed Balanced -> **High performance** (revert: Control Panel > Power Options) |

## Use case
General problem solving, programming, CV writing, internship / career search: a private, local alternative to cloud AI assistants.

## Final setup
- **Engine:** llama.cpp `b12686`, Vulkan build (`llama-vulkan\`), in **router mode**: one server, several presets, one model in VRAM at a time, swapped automatically.
- **Presets** (`models.ini`):
  - `qwen3-30b-think`: Qwen3-30B-A3B-**Thinking**-2507, Unsloth UD-Q3_K_XL (12.88 GiB). Default; reasons before answering.
  - `qwen3-30b-think-fast`: same model with thinking capped at 1024 tokens.
  - `qwen3-30b-instruct`: Qwen3-30B-A3B-**Instruct**-2507 UD-Q3_K_XL (12.88 GiB). No thinking, instant answers.
  - *(planned)* `qwen3-30b-think-long`: larger context with more experts on the CPU (see "Pending").
- **Front end:** Open WebUI 0.13.4 (`openwebui\` venv, Python 3.12; data in `openwebui-data\`), web search via DuckDuckGo (no key), no login. Listens on 127.0.0.1 only.
- **Launch:** desktop shortcut **Local AI** (`Start-LocalAI.ps1`), which opens http://127.0.0.1:3000. **Stop Local AI** (`Stop-LocalAI.ps1`) frees the GPU.
- **API:** OpenAI-compatible at http://127.0.0.1:8080/v1, with the preset name as `model`.
- The router unloads the model after 30 min idle (`--sleep-idle-seconds 1800`).

### Key settings and why
| Setting | Value | Why (measured) |
|---|---|---|
| Backend | Vulkan | Beats ROCm on RDNA4 everywhere. Ollama: 63.5 vs 35.2 tok/s at 3.4k ctx; ROCm generation halves as context fills |
| Engine | llama.cpp b12686 over Ollama 0.40.17 | Same model: 126 vs ~91 tok/s (empty ctx), ~70 vs ~64 at 3.4k |
| Quant | UD-Q3_K_XL | The only 30B quant that fits in VRAM. Q4_K_M 36.5 / IQ4_XS 43 / Q3 63 tok/s (Ollama, Vulkan) |
| KV cache | q8_0 + flash attention | Half the VRAM of f16. 32k q8 beat 16k f16 at long context (66.6 vs 51.8 tok/s) |
| Context | 32768 | ~52 KB/token of KV at q8; 32k = 1.6 GiB, the most that fits next to 12.9 GiB of weights |
| n-cpu-moe | 1 | Experts of 1 layer in RAM avoids Windows (WDDM) paging VRAM to shared memory. All-on-GPU: 50 vs 70 tok/s |
| ubatch | 512 | In the server (full 32k KV reserved), 1024/2048 overflow VRAM: prefill 370-450 vs **1,710** tok/s |
| threads | 8 (P-cores) | 6/8/12/16 within noise; 8 marginally best (94.9 tok/s) |
| mmap | default | mmap on/off identical |
| reasoning-preserve | false | Qwen recommends dropping old thinking from history; saves context |
| cache-reuse | 256 | Follow-up turns only process new tokens (verified: 21 tokens on turn 2) |

### Verified end-to-end (router, 2026-11-24 23:48)
| Test | Prefill tok/s | Gen tok/s | Wall time |
|---|---|---|---|
| Think, CV + 40 ads (3.1k tok) | 1,750 | 70.6 | 7.5 s |
| Think, follow-up (cache reuse, 21 tok processed) | - | 71.2 | 5.7 s |
| Think, deep context (~19k tok) | 1,102 | **24.4** (slow, being fixed) | 25.9 s |
| Think-fast (budget 1024, ~805 thinking tok) | - | 98.1 | - |
| Instruct, warm | - | 104.5 | 3.9 s |
| Model swap | | | ~20 s |
Original starting point (qwen3:30b Q4_K_M, Ollama ROCm defaults): 16.4 tok/s gen, 538 prefill.

## Response-time fixes (2026-11-25)
- **Model swap on first message:** the router preloaded the thinking model, so the first instruct message waited ~10-20 s for a swap. Fix: `load-on-startup` moved to `qwen3-30b-instruct`, which is also now Open WebUI's default (`ui.default_models` in `webui.db`).
- **Thinking cap:** `qwen3-30b-think` now has `reasoning-budget = 4096`.
- **Prompt bloat:** in browser sessions, Open WebUI's "native" tool mode attached ~25 built-in tool definitions (calendar, automations, notes, memories, knowledge...) to every message: a ~8,000-token prompt for "tell me a joke". Fix: `models.default_params = {"function_calling": "legacy"}` in `webui.db`. Web search, uploads and knowledge still work.

| Joke via the browser path | Prompt tokens | First token | Total |
|---|---|---|---|
| Before | 8,024 | 2.74 s | 3.35 s |
| After | 46 | 0.10-0.15 s | 0.28-0.35 s |

- Gotcha: PowerShell 5 `Set-Content -Encoding utf8` writes a BOM, and llama-server then refuses `models.ini` ("failed to parse server config file"). Write it BOM-free.

## Overnight loop (2026-11-25, 01:30-07:00)
- **Newest llama.cpp:** b12686 is still the latest release (checked 01:35), so no engine swap.
- **64k long-document preset** (`qwen3-30b-instruct-64k`, `bench\session64k.md`). Gen tok/s at 3k / 22k / 50k tokens, recall 3/3 everywhere:

  | Experts in RAM | 3k | 22k | 50k | Shared GPU mem |
  |---|---|---|---|---|
  | 0 | 78.0 | 28.2 | 13.4 | 1.84 GiB (paging) |
  | 2 | 70.4 | 33.4 | 18.2 | 1.60 GiB (paging) |
  | **4 (chosen)** | **72.7** | **63.0** | **45.8** | 0.88 GiB (baseline) |
  | 6 | 69.6 | 54.4 | 42.9 | 0.88 GiB |
- **Coder preset** `qwen3-coder-30b` (Unsloth UD-Q3_K_XL, 12.86 GiB, SHA-256 verified). Sampling: temp 0.7, top_p 0.8, top_k 20, repeat-penalty 1.05. Registered in Open WebUI as "Qwen3 Coder 30B (files)" with `local_files` and the coder addendum.
  - Tested: a correct `read_file` tool call.
  - Speed: 111.5 tok/s short, 103.7 tok/s on a 4.2k-token file, prefill 1,772 tok/s.
  - Code check: a generated vectorised Jacobi stencil passed unit tests.
- **VRAM-overclock baseline** (llama-bench, final 32k settings, 5 reps): pp512 2,308 ± 5, tg128 126.7 ± 1.2, pp512 @ d8192 945 ± 14, tg128 @ d8192 104.2 ± 0.9.
  - User to do in AMD Adrenalin (not done unattended): Performance → Tuning → Custom → enable Memory Tuning, raise Max Frequency in small steps (e.g. +50 MHz), try Fast Timing, raise Power Limit to max, apply, then stress-test.
  - Re-run: `llama-bench -m models\Qwen3-30B-A3B-Instruct-2507-UD-Q3_K_XL.gguf -ngl 99 -fa on -ctk q4_0 -ctv q4_0 -ncmoe 0 -ub 512 -t 8 -p 512 -n 128 -d 0,8192 -r 5`. Expect tg to scale roughly with memory clock.
- **Round 3** (`Benchmark results\session3.md`, 01:47). Micro-batch at 32k with the q4_0 cache:

  | ubatch | Prefill 3k / 22k | Gen 3k / 22k | Shared GPU mem |
  |---|---|---|---|
  | 512 | 1,834 / 834 | 106.8 / 78.5 | 0.83 GiB |
  | **1024 (applied)** | **2,011 / 866** | 105.8 / 78.3 | 0.87 GiB |
  | 2048 | 348 / 270 | 97.4 / 69.8 | 1.42 GiB (paging) |

  64k with experts of 3 layers in RAM pages (1.60 GiB shared, 33 tok/s at 22k), confirming 4 layers. The 64k preset keeps ubatch 512.
- The overnight loop ended about 02:00, when the app session closed, and Local AI was left stopped. Restarted on 2026-11-26.
- **2026-11-26:** another project (`Documents\Computer Science\qwen-kernels`, a custom llama.cpp build) benchmarks on the same GPU. Never run Local AI and those benchmarks at the same time: each pushes the other's model into shared memory (measured 10 tok/s).
- Notes and results moved to `Documents\Computer Science\LLM Tuning Report` (this folder, now a git repo). The live setup still runs from `C:\Users\Owner\llm`; `Config\` here holds copies.

## File access and local self-knowledge (2026-11-25)
- **Tool:** `openwebui-tools\local_files.py`, registered in Open WebUI as `local_files`. Functions: `list_directory`, `read_file` (also extracts .pdf and .docx text), `search_files` (name wildcard plus optional content match, 20 s limit), and `write_file`, which pops up a **Confirm/Cancel dialog in the chat** before anything is saved.
  - Blocked: SSH keys, browser profiles, Windows credential stores and `webui.db` (see the tool's Valves).
  - No shell or delete access on purpose.
- **Model:** `local-assistant`, shown as "Local Assistant (files)": Instruct-2507, native function calling, `builtin_tools: false` (so only these ~4 tools, a ~1.2k-token prompt), `toolIds: ["local_files"]`. It is the server default (`ui.default_models`).
- **System prompt:** `openwebui-tools\system_prompt.md` tells the AI it runs locally (hardware, model, privacy, knowledge cutoff, 32k context, the user). It sits on workspace entries for all three base models, because Open WebUI only applies `params.system` to models that have a workspace entry; `default_params.system` alone did not reach them. Before the fix, instruct claimed to run on "a cloud server with NVIDIA A100 GPUs".
- **Verified in a browser chat:** it listed a folder and read `models.ini` correctly, and `write_file` showed the confirmation dialog and wrote the file only after Confirm. The bare `/api/chat/completions` path returns tool calls without running them; tools only run in real chats.

## Research: GitHub projects and findings (2026-11-25)
| Project | Relevance here | Verdict |
|---|---|---|
| llama.cpp discussion #21043 "RDNA4 Llama Experiments" | RDNA4 (R9700, Linux mostly) Vulkan tuning | Test `-b 16384` with ub 512 (+29% pp on MoE there), `GGML_VK_ALLOW_GRAPHICS_QUEUE=1` (~+1% on Windows), `GGML_VK_DISABLE_MMVQ=1` (+0.5-0.8%). Never disable fusion (-18.5%). Avoid large-tile flags on Windows (Windows reports 32 KiB LDS: pp512 719 -> 221) |
| llama.cpp issue #30001 | Mixed q8_0-K / q4_0-V FA falls back to f16 conversion (CUDA): decode -26% at 32k depth | Explains why KV type matters at depth; Vulkan coverage undocumented, so measure q8/q8, q4/q4, f16 at depth |
| lemonade-sdk/llamacpp-rocm | Prebuilt ROCm 7 llama.cpp for Windows gfx120X, runtime bundled (b1387, 662.5 MiB) | Fixes "ROCm build needs HIP SDK". Optional test; #21043 says Vulkan wins decode for MoE under ~20B active |
| ik_llama.cpp | Fused MoE ops, mainly CPU/hybrid/CUDA | Mainline is as fast or faster for fully GPU-offloaded Qwen3 MoE; skip |
| KTransformers | Hot/cold expert CPU-GPU split | NVIDIA/Intel focused; not for AMD Vulkan; skip |
| DefTruth/Awesome-LLM-Inference, sihyeong/Awesome-LLM-Inference-Engine | Curated papers and engines | Reading lists |

## Things tried and rejected
- **Speculative decoding, Qwen3-0.6B draft:** 77-82% acceptance but **10-13 tok/s**. For an MoE, verifying k drafted tokens touches up to k x 8 experts per layer, so a verify pass costs about as much as plain generation. Draft alone ran at 345 tok/s, so placement wasn't the problem.
- **N-gram speculation (ngram-mod):** neutral on long prompts, slower on short ones.
- **ROCm 10 llama.cpp build:** no device found; needs AMD's HIP SDK (rocBLAS/hipBLAS). Not worth it given the Vulkan results.
- **Closing Discord / iCUE / Phone Link:** freed 0.43 GiB VRAM but changed nothing measurable.
- **f16 KV at 16k:** slower than q8 at 32k.
- **LLAMA_ARG_FIT_TARGET=512 (Ollama):** +0.5 tok/s, negligible.

## Pending / ideas
- **RESOLVED (2026-11-25 00:50), clean session `bench\session.md`:** with Local AI stopped and a guard on, **q4_0 KV + all experts on GPU** gave gen 107 / 79 / 70 tok/s at 3k / 22k / 30k tokens of context, vs the old q8_0 + ncmoe 1 at 72 / 27 / 21. Recall of a mid-context fact was 3/3 everywhere. Applied to `models.ini` (cache-type q4_0, n-cpu-moe 0); verified with shared GPU memory at baseline 0.83 GiB. f16 KV (needs ncmoe 7) was worst (45 / 13 / 10). `-b 8192/16384`, `GGML_VK_ALLOW_GRAPHICS_QUEUE` and `GGML_VK_DISABLE_MMVQ` were all within noise, so not applied. Trade-off: prefill at 22k is slower with q4 (833 vs 1,181 tok/s), but a 22k prompt plus a 500-token answer is still faster overall (~33 s vs ~38 s).
- Old warning, kept for the record: `bench\deep.md` (23:51-00:04) is INVALID. The user started Local AI at 23:51, so the router's model shared the GPU with every deep-context run. The apparent "4-bit KV cache is 4-5x faster at depth" finding needs re-running with Local AI stopped. Rule: never benchmark while port 8080 is up.
- **Deep-context fix:** generation drops to ~24 tok/s past ~16k tokens (WDDM paging as the KV cache fills). `bench\deepbench.ps1` is testing n-cpu-moe 1-4 and q4 KV at ~19k depth, plus 64k/128k long presets at ~50k. Results go to `bench\deep.md`; then update `models.ini`.
- **VRAM overclock** in AMD Adrenalin (Performance > Tuning: VRAM clock, Fast Timings, power limit) should add ~5-8%, since generation is memory-bound. Must be done in the Adrenalin UI; benchmark before and after.
- Roofline check: ~1.5 GB read per token, so ~210 tok/s ceiling; 126 measured (~60%).

## Changes made to this PC (and how to undo)
- User env vars for Ollama: `OLLAMA_VULKAN=1`, `OLLAMA_LLM_LIBRARY=vulkan` (this session); `OLLAMA_FLASH_ATTENTION=1`, `OLLAMA_KV_CACHE_TYPE=q8_0` (another session); `OLLAMA_CONTEXT_LENGTH=32768` (pre-existing). Delete them in System > Environment Variables to revert.
- Power plan: High performance (was Balanced).
- Ollama models added: `qwen3-30b-max` (UD-Q3_K_XL, Vulkan, 32k), `hf.co/unsloth/...Thinking-2507-GGUF:UD-Q3_K_XL`. Added by other sessions: `qwen3-tuned`, `assistant`, `qwen-fast`, Qwen3.6-35B-A3B UD-IQ3_S, `gpt-oss:20b`. Deleted (on request): `qwen3:30b` Q4_K_M, `...:IQ4_XS`.
- Cleanup (2026-11-25, on the user's choice) deleted these Ollama models: assistant and hf.co Qwen3.6-35B-A3B UD-IQ3_S, gpt-oss:20b, qwen3-coder:30b, qwen2.5-coder:14b, qwen-fast, qwen3.5:4b and llama3.2:3b. C: free went 110.5 -> 167.6 GB (57.1 GB freed). Kept: the three Ollama names for the 30B Thinking file (same blob as the hard link), the Ollama app, and the test downloads (ROCm build, 0.6B draft model).
- `models\Qwen3-30B-A3B-Thinking-2507-UD-Q3_K_XL.gguf` is a **hard link** to Ollama's blob (no extra space). Deleting it in Ollama doesn't break this copy, and vice versa.
- Downloads (all SHA-256 verified): llama.cpp b12686 Vulkan (37.3 MiB) and ROCm (271.7 MiB; unusable, can be deleted: `llama-rocm\`, `dl-rocm\`), Qwen3-0.6B-Q8_0 (609.8 MiB; can be deleted), Instruct-2507 UD-Q3_K_XL (12.88 GiB), Open WebUI + dependencies (2.3 GB), all-MiniLM-L6-v2 embedding model (~90 MB, in the HF cache).
- Desktop shortcuts: "Local AI", "Stop Local AI".
