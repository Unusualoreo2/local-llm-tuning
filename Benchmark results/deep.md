# deep context 11/24/2026 23:51:03

| config | prompt tok | prefill tok/s | gen tok/s @ depth | GPU ded/shared GiB after |
|---|---|---|---|---|
| 32k q8 ncmoe1 (current) | 21929 | 686 | 15.1 | 13.86/3.31 |
| 32k q8 ncmoe2 | 21929 | 847 | 19.5 | 15.35/1.43 |
| 32k q8 ncmoe3 | 21929 | 808 | 19.3 | 15.09/1.43 |
| 32k q8 ncmoe4 | 21929 | 921 | 19.9 | 14.81/1.43 |
| 32k q4 ncmoe1 | 21929 | 765 | 73.5 | 15.38/0.82 |
| 64k q8 ncmoe9 | 21929 | 709 | 20.9 | 14.83/1.86 |
| 64k q8 ncmoe9 | 36358 | 407 | 10.0 | 14.91/1.87 |
| 64k q4 ncmoe3 | 21929 | 565 | 33.5 | 15.06/1.57 |
| 64k q4 ncmoe3 | 36358 | 206 | 16.4 | 15.07/1.57 |
| 128k q4 ncmoe12 | 21929 | 480 | 40.3 | 15.12/0.93 |
| 128k q4 ncmoe12 | 740 ads | ERROR The underlying connection was closed: A connection that was expected to be kept alive was closed by the server. ||||

# done 00:09:17
