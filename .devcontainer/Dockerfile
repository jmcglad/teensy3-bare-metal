FROM mcr.microsoft.com/devcontainers/base:ubuntu24.04

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    gcc-arm-none-eabi \
    && rm -rf /var/lib/apt/lists/*
