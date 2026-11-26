# Local LLM tuning notes (fork of "Optimise a local AI model", 2026-11-24)

## Hardware
- i7-12700KF (8P+4E, 20 threads), 32 GB DDR4-3200, AMD RX 9060 XT 16 GB (gfx1200), C: 162 GB free.
- Ollama 0.40.17 installed; uses ROCm (rocm_v7_1) by default; OLLAMA_VULKAN=true also available. User env OLLAMA_CONTEXT_LENGTH=32768.

## Measured (8k ctx, 400-token generation)
| model | gen tok/s | placement |
|---|---|---|
| qwen3.5:4b | 75.6 | 100% GPU |
| qwen2.5-coder:14b | 31.4 | 100% GPU |
| qwen3:30b | 29.3 (33.9 with num_thread 6) | 1%/99% CPU/GPU, 11 layers' experts in RAM |
| qwen3-coder:30b | 30.7 | 1%/99% CPU/GPU |

## Research
- Speed requires the model to fit fully in 16 GB. Candidates: gpt-oss:20b (14 GB, MXFP4), Qwen3.6-35B-A3B UD-IQ3_S from unsloth (13.7 GB). Official qwen3.6:35b-a3b is ~24 GB (offloads).
- Vulkan vs ROCm on RDNA4: Vulkan generally faster when the model fits fully on the GPU, ROCm faster for generation when offloading. Force Vulkan with OLLAMA_LLM_LIBRARY=vulkan (inferred) plus HIP_VISIBLE_DEVICES=-1.
- LLAMA_ARG_FIT_TARGET = free-VRAM margin in MiB (default 1024), plain integer.
- Front-end for web search + CV upload: Open WebUI via uv (`uvx --python 3.12 open-webui@latest serve`), DDGS search with no key, Function Calling = Native.

## Fully-in-VRAM candidates (downloaded 22:00)
| model | backend | gen tok/s | notes |
|---|---|---|---|
| hf.co/unsloth/Qwen3.6-35B-A3B-GGUF:UD-IQ3_S (14 GB) | ROCm, main server | 67.6 (first run), 57.4 (recheck, warm GPU) | 100% GPU at 16k ctx, 12.9 GB |
| gpt-oss:20b (13 GB) | ROCm | crashes | rocblaslt: cannot load TensileLibrary_lazy_gfx1200.dat (missing kernels for gfx1200 in Ollama's ROCm build) |
| gpt-oss:20b | Vulkan (:11436, FA + q8_0 KV) | ~5 (INVALID) | test was contaminated: main server restarted at 22:05 and loaded qwen-fast during the run; temp server killed |
- Vulkan vs ROCm was NOT cleanly measured. To force Vulkan: OLLAMA_LLM_LIBRARY=vulkan, HIP_VISIBLE_DEVICES=-1, ROCR_VISIBLE_DEVICES=-1 (log then shows library=Vulkan; confirmed working).

## Result: `assistant` model (built from Modelfile.assistant in the fork's working folder)
- Base Qwen3.6 IQ3, num_ctx 16384, num_batch 512, Qwen sampling (temp 0.6, top_p 0.95, top_k 20), explicit stops `<|im_start|>`/`<|im_end|>` (auto-detected stops wrongly included `<think>` and a template fragment).
- 47 tok/s gen at 16k, 100% GPU. Thinking on/off works; tool calling works (emits web_search calls).
- System prompt: user profile, UK CV rules (placeholders, no invented figures), always use a search tool for time-sensitive questions.
