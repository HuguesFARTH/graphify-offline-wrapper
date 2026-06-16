# graphify analysis-only image. Ollama runs in a separate service (see docker-compose.yml).
FROM python:3.12-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    gcc \
    git \
    curl \
    zstd \
    python3-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build

RUN git clone --depth 1 --branch v8 https://github.com/safishamsi/graphify.git .
RUN pip install --no-cache-dir ".[ollama,openai]"

WORKDIR /workspace

ENTRYPOINT ["graphify"]
CMD ["--help"]
