# qwen3.5:4b tuning (final), 2026-11-24
- Model `qwen-fast` = qwen3.5:4b Q4_K_M + num_ctx 65536, num_batch 1024 (Modelfile.qwen-fast).
- User env set: OLLAMA_FLASH_ATTENTION=1, OLLAMA_KV_CACHE_TYPE=q8_0 (OLLAMA_CONTEXT_LENGTH=32768 was already set). Ollama restarted.
- Result: 100% GPU, 4.3 GiB VRAM at 64k ctx; gen 68-74 tok/s, prefill ~3.2k tok/s on a 3.5k-token prompt.
- Baseline before (f16 KV, 32k ctx): 74-76 tok/s gen, 3.2k prefill, 3.9 GiB.
- Gotcha: restarting "ollama app.exe" from a shell inherits that shell's env, so set the vars in-process too.
- Vulkan vs ROCm not tested. GPU lock released.
