# Tuning a 30B Mixture-of-Experts LLM on a Consumer AMD GPU

A private, offline AI assistant on a mid-range Windows desktop. Roofline-guided tuning took **Qwen3-30B-A3B** from **16.4 to 107 tokens/s** (6.5×) on a 16 GB **Radeon RX 9060 XT**. It holds 70 tokens/s with 30k tokens of context, and the chat UI starts answering in about 0.1 s.

The full write-up is in [`Tuning a 30B MoE LLM on a Consumer AMD GPU.pdf`](Tuning%20a%2030B%20MoE%20LLM%20on%20a%20Consumer%20AMD%20GPU.pdf). The running log of every decision is in [`TUNING-NOTES.md`](TUNING-NOTES.md).

## Hardware

| Part | Spec |
|---|---|
| GPU | AMD Radeon RX 9060 XT, 16 GB GDDR6, 128-bit, 322 GB/s, RDNA4 (gfx1200) |
| CPU | Intel Core i7-12700KF, 8P + 4E cores, no iGPU |
| RAM | 2 × 16 GB DDR4-3200 (51 GB/s) |
| OS | Windows 11 Home |

## Results

| Step | Generation (tok/s, ~3.5k-token prompt) |
|---|---|
| Ollama default: Q4_K_M, ROCm, 16-bit KV cache | 16.4 |
| + 8-bit KV cache and flash attention | 26.7 |
| + Vulkan backend instead of ROCm | 36.5 |
| + 3.6-bit Unsloth UD-Q3_K_XL quant that fits in VRAM | 62.9 |
| + llama.cpp b12686 instead of Ollama | 66.6 |
| + micro-batch 512 (no Windows VRAM paging) | 69.8 |
| **+ 4-bit KV cache, every expert on the GPU** | **107.0** |

Long context (final settings, recall of a fact buried mid-context 3/3 at every depth):

| Context in use | 8-bit KV, 1 layer's experts in RAM | **4-bit KV, all on GPU** |
|---|---|---|
| 3k tokens | 71.5 | **107.0** |
| 22k tokens | 26.5 | **78.9** |
| 30k tokens | 20.9 | **69.9** |

### Key findings

1. **VRAM capacity, not compute, is the binding constraint.** Generation is memory-bandwidth-bound (roofline ceiling ≈ 210 tok/s; 126 measured, ~60%). But every large gain came from fitting the working set into ~14 GB of usable VRAM.
2. **Windows silently pages VRAM.** Overcommitting by a few hundred MB moves allocations to shared system memory over PCIe and halves speed, with no error. Only the GPU memory performance counters reveal it.
3. **Vulkan beats ROCm on RDNA4**, especially at long context: 63.5 vs 35.2 tok/s.
4. **Speculative decoding is a loss for MoE models.** 77–82% of draft tokens were accepted, yet it ran 6–10× slower, because batched verification touches most of the experts.
5. **The front end matters.** Open WebUI's native tool mode attached about 8,000 tokens of tool definitions to every message. Switching to legacy mode cut a short reply from 3.35 s to 0.3 s.

## Final system

```
Open WebUI (127.0.0.1:3000, DuckDuckGo web search, local file tool)
      │  OpenAI-compatible API
llama-server router (llama.cpp b12686, Vulkan, 127.0.0.1:8080), one model in VRAM at a time
      ├─ qwen3-30b-instruct        default, preloaded; 32k context
      ├─ qwen3-30b-think           reasoning, capped at 4,096 thinking tokens
      ├─ qwen3-30b-think-fast      reasoning, capped at 1,024 tokens
      ├─ qwen3-30b-instruct-64k    long documents (experts of 4 layers in RAM)
      └─ qwen3-coder-30b           programming
```

Shared settings: 4-bit (`q4_0`) KV cache, flash attention, all experts on the GPU, micro-batch 1024, 8 threads. See [`Config/models.ini`](Config/models.ini).

## Repository layout

| Folder | Contents |
|---|---|
| `Config/` | `models.ini` (router presets), start/stop launchers, an Ollama Modelfile |
| `Open WebUI/` | `local_files.py` file tool (list/read/search; writes need confirmation), system prompts, `setup/` scripts |
| `Benchmark scripts/` | Every benchmark harness (PowerShell + Python); `ollama-phase/` for the early Ollama tests |
| `Benchmark results/` | Raw results as Markdown tables, one file per run |

## Reproducing

1. Download llama.cpp's Windows Vulkan build ([releases](https://github.com/ggml-org/llama.cpp/releases)) and the GGUF models from [unsloth](https://huggingface.co/unsloth) on Hugging Face: `Qwen3-30B-A3B-Instruct-2507`, `Qwen3-30B-A3B-Thinking-2507` and `Qwen3-Coder-30B-A3B-Instruct`, each `UD-Q3_K_XL`.
2. Adjust the model paths in `Config/models.ini`, then run:
   ```powershell
   llama-server --models-preset models.ini --models-max 1 --host 127.0.0.1 --port 8080 --sleep-idle-seconds 1800
   ```
3. Optional: install [Open WebUI](https://github.com/open-webui/open-webui) (Python 3.12) and point it at `http://127.0.0.1:8080/v1`. Set `function_calling` to `legacy` for plain chats, and add `Open WebUI/local_files.py` as a tool.

Benchmarks must run with nothing else on the GPU. Scripts that call Open WebUI's API read a session token from a local `owui_token.txt`, which is git-ignored.
