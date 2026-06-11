# ==============================================================================
# Base Stage: Using Fedora 44
# ==============================================================================
FROM registry.fedoraproject.org/fedora:44

LABEL maintainer="AI Developer" \
      description="Self-contained Fedora 44 vLLM CPU Server via Unified hf CLI" \
      version="2.2"

# Force environment configurations for CPU serving architecture
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    VLLM_TARGET_DEVICE=cpu \
    HF_HOME=/home/vllmuser/model_storage \
    HOME=/home/vllmuser \
    VIRTUAL_ENV=/home/vllmuser/app_env

# 1. Clean DNF installs: Pull core utilities
RUN dnf update -y && dnf install -y \
    python3 \
    python3-pip \
    git \
    shadow-utils \
    numactl \
    && dnf clean all

# 2. Install 'uv' globally 
RUN pip install --break-system-packages uv

# 3. Create a non-root system user and app/storage workspaces
RUN useradd -m -s /bin/bash vllmuser
WORKDIR /home/vllmuser
RUN mkdir -p /home/vllmuser/model_storage

# 4. Create an isolated virtual environment using Python 3.13
RUN uv venv /home/vllmuser/app_env --python 3.13

# Activate the virtual environment permanently
ENV PATH="/home/vllmuser/app_env/bin:${PATH}"

# 5. Install vLLM directly into our active environment layer
RUN uv pip install "vllm-cpu" \
    --extra-index-url https://download.pytorch.org/whl/cpu \
    --index-strategy unsafe-best-match

# 6. FIX: Use the modern 'hf' tool to pull down the weights.
# The flag to set a local path for the model files is '--cache-dir'.
RUN hf download ibm-granite/granite-4.0-micro \
    --cache-dir /home/vllmuser/model_storage

# 7. Re-assert absolute ownership to our non-root system user
RUN chown -R vllmuser:vllmuser /home/vllmuser

# Drop container privileges to user space
USER vllmuser

# Expose server port
EXPOSE 8000

# Start serving command parameters natively out of our virtual environment bin
ENTRYPOINT ["python3", "-m", "vllm.entrypoints.openai.api_server"]
CMD ["--model", "/home/vllmuser/model_storage", \
     "--port", "8000", \
     "--host", "0.0.0.0", \
     "--tool-call-parser", "granite4", \
     "--enable-auto-tool-choice", \
     "--kv-cache-dtype", "fp8"]
