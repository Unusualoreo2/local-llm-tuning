# spec test 2 (draft placement) 11/24/2026 23:13:52

### draft n8 ncmoe4  (23:13:52)
`llama-server -ncmoe 4 --spec-type draft-simple --spec-draft-n-max 8 -md C:\Users\Owner\llm\models\Qwen3-0.6B-Q8_0.gguf -ngld all -ctkd q8_0 -ctvd q8_0 --spec-draft-p-min 0.75`
| prompt | rep | gen tok/s | prefill tok/s | tokens | draft accepted |
|---|---|---|---|---|---|
| code | 1 | 12.8 | 81 | 600 | 336/408 (82%) |
