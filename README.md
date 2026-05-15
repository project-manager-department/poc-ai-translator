# Hy-MT1.5 Docker PoC

This folder contains a small proof-of-concept for building and running the Hy-MT1.5 1.25-bit GGUF model with a custom `llama.cpp` runtime.

## Overview

- The Docker build compiles `llama.cpp` from a specific pull request branch that adds support for the custom GGUF quantization type `STQ_0` (`ggml type 42`).
- The runtime image includes only the built `llama-server` binary and downloads the `Hy-MT1.5-1.8B-1.25bit.gguf` model from Hugging Face.
- The container exposes the server on port `8888`.

## Files

- `Dockerfile` - multi-stage Dockerfile that builds `llama.cpp` from PR `#22836` and packages a minimal runtime image.
- `test.sh` - convenience script to build the Docker image and run it locally on port `8888`.

## Build and Run

From this folder, run:

```bash
./test.sh
```

This will:

1. build the Docker image as `test:1`
2. run the container with port `8888` published to the host

## Manual Docker commands

If you want to run the steps manually:

```bash
docker build -t hy-mt1.5:latest .
docker run --rm -p 8888:8888 hy-mt1.5:latest
```

## Notes

- The build uses Ubuntu 24.04 and installs a minimal toolchain for compiling `llama.cpp`.
- The runtime image downloads the GGUF model during image build, so connectivity to Hugging Face is required.
- The server runs in CPU-only mode with `-ngl 0` and a context size of `2048`.

## Ports

- `8888` - `llama-server` HTTP API endpoint

## Custom behavior

The image is intentionally built from the upstream `llama.cpp` repository at PR `22836` because the stock `llama.cpp` release does not support the required GGUF quantization type.

## Troubleshooting

- If the Docker build fails with `invalid ggml type 42`, the source branch was not checked out correctly or the binary is incompatible with the model.
- If the container fails to start, verify that port `8888` is available and that the model download succeeded.
