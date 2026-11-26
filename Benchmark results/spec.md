# spec test 11/24/2026 23:08:04

### baseline ncmoe1  (23:08:04)
`llama-server -ncmoe 1`
| prompt | rep | gen tok/s | prefill tok/s | tokens | draft accepted |
|---|---|---|---|---|---|
| code | 1 | 97.1 | 62 | 600 | - |
| code | 2 | 103.0 | 69 | 600 | - |
| cv | 1 | 102.7 | 155 | 600 | - |
| cv | 2 | 102.5 | 73 | 600 | - |
| reason | 1 | 102.7 | 622 | 600 | - |
| reason | 2 | 103.0 | 72 | 600 | - |


### baseline ncmoe2  (23:09:04)
`llama-server -ncmoe 2`
| prompt | rep | gen tok/s | prefill tok/s | tokens | draft accepted |
|---|---|---|---|---|---|
| code | 1 | 90.6 | 141 | 600 | - |
| code | 2 | 91.3 | 63 | 600 | - |
| cv | 1 | 90.3 | 240 | 540 | - |
| cv | 2 | 90.6 | 65 | 600 | - |
| reason | 1 | 91.0 | 206 | 600 | - |
| reason | 2 | 90.6 | 64 | 600 | - |


### ngram-mod ncmoe1  (23:10:05)
`llama-server -ncmoe 1 --spec-type ngram-mod`
| prompt | rep | gen tok/s | prefill tok/s | tokens | draft accepted |
|---|---|---|---|---|---|
| code | 1 | 95.6 | 349 | 600 | 56/82 (68%) |
| code | 2 | 108.0 | 70 | 600 | 78/192 (41%) |
| cv | 1 | 101.3 | 784 | 600 | - |
| cv | 2 | 101.5 | 70 | 600 | 14/64 (22%) |
| reason | 1 | 102.1 | 612 | 600 | - |
| reason | 2 | 100.1 | 66 | 600 | 1/64 (2%) |
    log: 0.24.052.897 I slot print_timing: id  0 | task 0 | draft acceptance = 0.68293 (   56 accepted /    82 generated), mean len = 29.00
    log: 0.29.637.441 I slot print_timing: id  0 | task 545 | draft acceptance = 0.40625 (   78 accepted /   192 generated), mean len = 27.00
    log: 0.41.647.107 I slot print_timing: id  0 | task 1669 | draft acceptance = 0.21875 (   14 accepted /    64 generated), mean len = 15.00
    log: 0.53.681.705 I slot print_timing: id  0 | task 2857 | draft acceptance = 0.01562 (    1 accepted /    64 generated), mean len =  2.00

### draft n8 ncmoe2  (23:11:02)
`llama-server -ncmoe 2 --spec-type draft-simple --spec-draft-n-max 8 -md C:\Users\Owner\llm\models\Qwen3-0.6B-Q8_0.gguf -ngld all -ctkd q8_0 -ctvd q8_0 --spec-draft-p-min 0.75`
| prompt | rep | gen tok/s | prefill tok/s | tokens | draft accepted |
|---|---|---|---|---|---|
| code | 1 | 9.8 | 95 | 600 | 232/295 (79%) |
| code | 2 | 12.2 | 57 | 600 | 277/358 (77%) |
# done (draft-model speculation abandoned: MoE batch-verify cost; see spec2.md)
