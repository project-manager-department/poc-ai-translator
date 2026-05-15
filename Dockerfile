# The Hy-MT1.5 1.25-bit GGUF uses a custom STQ_0 quantization (ggml type 42)
# from llama.cpp PR #22836, which is NOT in the stock :server image.
# Hence the runtime error: `invalid ggml type 42. should be in [0, 42)`.
# We build llama.cpp from that PR branch ourselves.
# https://github.com/ggml-org/llama.cpp/pull/22836

FROM ubuntu:24.04 AS builder

ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        git build-essential cmake curl ca-certificates pkg-config \
        libcurl4-openssl-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
RUN git init . \
    && git remote add origin https://github.com/ggml-org/llama.cpp.git \
    && git fetch --depth 1 origin pull/22836/head \
    && git checkout FETCH_HEAD

# CPU-only build (your host has no usable GPU per the previous logs).
# BUILD_SHARED_LIBS=OFF links everything (libllama, libggml-*, libllama-common)
# statically into llama-server, avoiding "libllama-common.so.0 not found" at runtime.
RUN cmake -B build \
        -DCMAKE_BUILD_TYPE=Release \
        -DLLAMA_CURL=ON \
        -DGGML_NATIVE=OFF \
        -DBUILD_SHARED_LIBS=OFF \
    && cmake --build build --config Release -j"$(nproc)" --target llama-server

# ---- Runtime stage ----
FROM ubuntu:24.04 AS runtime

ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        curl ca-certificates libgomp1 libcurl4 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Static build: only the single binary is needed.
COPY --from=builder /src/build/bin/llama-server /app/llama-server

# Download the 1.25-bit GGUF model.
RUN curl -L https://huggingface.co/AngelSlim/Hy-MT1.5-1.8B-1.25bit-GGUF/resolve/main/Hy-MT1.5-1.8B-1.25bit.gguf \
    -o /app/model.gguf

EXPOSE 8888

# CPU only: -ngl 0 (no GPU offload). Adjust --ctx-size as needed.
ENTRYPOINT ["/app/llama-server", "-m", "/app/model.gguf", \
    "--host", "0.0.0.0", "--port", "8888", \
    "--ctx-size", "2048", "-ngl", "0"]