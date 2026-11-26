# Qwen3-30B-A3B tuning on RX 9060 XT 16 GB (session "Optimise a local AI model", 2026-11-24)

Method: private `ollama serve` on 127.0.0.1:11435 (same models dir), one server per env config, 3.4k-token prompt, 400-token
generation, temperature 0, 2 runs averaged. Ollama 0.40.17. Raw logs: sweep30b.txt / sweepquants.txt in that session's scratchpad.

## Downloaded (official Unsloth HF repo, via `ollama pull`)
- hf.co/unsloth/Qwen3-30B-A3B-Thinking-2507-GGUF:UD-Q3_K_XL (12.88 GiB file)
- hf.co/unsloth/Qwen3-30B-A3B-Thinking-2507-GGUF:IQ4_XS (15.25 GiB file)
(Existing qwen3:30b = same Thinking-2507 model, Q4_K_M, 17.3 GiB.)

## Results (32k ctx unless noted)
| model | backend / KV | layers with experts in RAM | prefill tok/s | gen tok/s |
|---|---|---|---|---|
| Q4_K_M | ROCm, f16 KV (old default) | 18 | 538 | 16.4 |
| Q4_K_M | ROCm, FA + q8_0 KV | 14 | 760 | 26.7 |
| Q4_K_M | ROCm, FA + q8_0, LLAMA_ARG_FIT_TARGET=512 | 12 | 300 | 27.2 |
| Q4_K_M | Vulkan, FA + q8_0 | - | 670 | 36.5 |
| IQ4_XS | ROCm, FA + q8_0 | 9 | 1,205 | 28-30 |
| IQ4_XS | Vulkan, FA + q8_0 | 11 | 900 | 42-44 |
| UD-Q3_K_XL | ROCm, FA + q8_0 | 0 | 2,091 | 38.2 |
| **UD-Q3_K_XL** | **Vulkan, FA + q8_0** | ~0 | **1,731** | **62.9** |
| UD-Q3_K_XL | Vulkan, FA + q8_0, 64k ctx | ~0 | 1,061 | 49.4 |

Threads (Q4_K_M, ROCm): 8 = 24.1, 10 (default) = 26.7, 12 = 24.5, 16 = 24.8 tok/s. Noise only: bottleneck is DDR4 bandwidth, not CPU.

## Conclusions
- Winner: UD-Q3_K_XL on Vulkan, flash attention, q8_0 KV, 32k ctx: 3.8x gen and 3.2x prefill vs the original setup.
- Vulkan beats ROCm on this RDNA4 card in every case (also for qwen3.5:4b: 81 vs 74 tok/s).
- q8_0 KV matters a lot for this model (48 attention layers; 32k f16 KV = 3 GiB, pushes experts into RAM).
- Threads, fit margin: negligible. Leave defaults.

## To apply (NOT applied yet; awaiting user's choice of session)
User env: OLLAMA_VULKAN=1, HIP_VISIBLE_DEVICES=-1 (FA=1, KV q8_0, CONTEXT_LENGTH=32768 already set), restart Ollama app.
Modelfile: FROM the UD-Q3_K_XL tag, num_ctx 32768, temperature 0.6, top_p 0.95, top_k 20, min_p 0 (Qwen's Thinking-2507 settings).

## Applied by session local_1a655320 (22:4x) — final pick
- Created `qwen3-tuned` FROM hf.co/unsloth/Qwen3-30B-A3B-Thinking-2507-GGUF:UD-Q3_K_XL
  (num_ctx 32768, num_thread 8, num_batch 512, temp 0.6, top_p 0.95, top_k 20, min_p 0, repeat_penalty 1).
- On the main server (ROCm, user env FLASH_ATTENTION=1, KV_CACHE_TYPE=q8_0, set earlier by another session): 75.4 tok/s gen, 100% GPU, 15 GB.
- Vulkan, 3.4k-token prompt, 32k ctx: Q3_K_XL 64.4 gen / 1.8k prefill vs qwen3:30b Q4_K_M 36.0 / 650.
- NOT changed: OLLAMA_VULKAN / HIP_VISIBLE_DEVICES (the auto-mode classifier blocked the env change and the restart; not needed, since the model fits fully on ROCm).

## Applied by session "Optimise a local AI model" (22:4x-22:5x), on the user's choice ("Apply it here")
- User env ADDED: OLLAMA_VULKAN=1, OLLAMA_LLM_LIBRARY=vulkan. (OLLAMA_VULKAN alone still picks ROCm; LLM_LIBRARY=vulkan
  forces Vulkan without a global HIP_VISIBLE_DEVICES=-1, which would hide the GPU from other ROCm/HIP apps.)
- Ollama app restarted ~22:49 with those vars; server log shows library=Vulkan, FA=true, KV=q8_0, ctx 32768.
- Model `qwen3-30b-max` FROM the UD-Q3_K_XL tag (Modelfile.qwen3-30b-max in that session's folder): num_ctx 32768,
  num_batch 512, temp 0.6, top_p 0.95, top_k 20, min_p 0, presence_penalty 1, stops im_start/im_end.
- Same-server A/B, qwen3-30b-max, 32k ctx (gen tok/s):
  | backend | short prompt | 3.4k-token prompt (prefill / gen) |
  | ROCm   | 73.7 | 2,078 / 35.2 |
  | Vulkan | 90.9 | 1,858 / 63.5 |
  ROCm generation halves once context fills; Vulkan holds up. The 75 tok/s ROCm figure above was a short-prompt number.
- `qwen3-tuned` (other session) uses the same weights; it now also runs on Vulkan since the backend is server-wide.
- Still 1%/99% CPU/GPU at 32k; investigating (repeat runs + WDDM shared-memory logging).
- Context sweep, Vulkan, 3 interleaved reps, 3.4k-token prompt (gen tok/s mean): 32k = 64.1 (1%/99% CPU/GPU),
  24k = 45.3 (100% GPU), 16k = 41.4 (100% GPU). Prefill ~1.85k at 32k vs ~2.1k at 24k/16k.
  The "100% GPU" layouts are slower; WDDM counters show ~0.35 GiB more in shared memory then, i.e. the driver pages
  buffers to system RAM over PCIe when the fit leaves no margin. KEEP num_ctx 32768 (fit keeps a 1 GiB margin).
- num_batch at 32k: 256 = 1.4k prefill, 512 = 1.85k, 1024 = 0.37k (spills more). KEEP 512.
- Deleted on user's OK (23:0x): hf.co/...:IQ4_XS and qwen3:30b (Q4_K_M). C: free 105.1 -> 137.6 GB. (ollama show labels UD-Q3_K_XL as Q3_K_M; same file.)
