FROM nvidia/cuda:12.4.1-runtime-ubuntu22.04

WORKDIR /app

ENV DEBIAN_FRONTEND=noninteractive \
    TZ=America/Sao_Paulo \
    LC_ALL=C.UTF-8 \
    LANG=C.UTF-8 \
    PYTHONUNBUFFERED=1 \
    # Otimizacoes de memoria para GPU 8GB (RTX 4060 Ti)
    PYTORCH_CUDA_ALLOC_CONF=max_split_size_mb:512 \
    CUDA_MODULE_LOADING=LAZY \
    TF_FORCE_GPU_ALLOW_GROWTH=true

# Python + sistema + compiladores
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 \
    python3-pip \
    python3-venv \
    python3-dev \
    build-essential \
    g++ \
    git \
    git-lfs \
    ffmpeg \
    libsndfile1 \
    tzdata \
    unrar \
    curl \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Atalho "python"
RUN ln -s /usr/bin/python3 /usr/bin/python

RUN git lfs install

# Copia todo o projeto (já clonado do GitHub)
COPY . .

# Pip e setuptools nas mesmas versões do Colab
RUN curl -sS https://bootstrap.pypa.io/get-pip.py -o get-pip.py && \
    python get-pip.py pip==23.1.2 && \
    pip install --no-cache-dir "setuptools==80.6.0"

###############################
#  TORCH + WHISPERX CUDA 12.4 #
###############################

# Torch com CUDA 12.4 (mesmo do Colab)
RUN pip install --no-cache-dir \
    torch==2.5.1 \
    torchvision==0.20.1 \
    torchaudio==2.5.1 \
    --index-url https://download.pytorch.org/whl/cu124

# Ajusta o requirements_base pro branch cuda_12_x do WhisperX
RUN sed -i 's|git+https://github.com/R3gm/whisperX.git@cuda_11_8|git+https://github.com/R3gm/whisperX.git@cuda_12_x|' requirements_base.txt || true

# Requisitos oficiais do projeto
RUN pip install --no-cache-dir -r requirements_base.txt || true
RUN pip install --no-cache-dir -r requirements_extra.txt || true

# ONNX Runtime GPU (UVR / modelos ONNX)
RUN pip install --no-cache-dir onnxruntime-gpu==1.22.0

################################
#  EXTRAS USADOS PELO CÓDIGO  #
# (alguns não aparecem em reqs)
################################
RUN pip install --no-cache-dir \
    rarfile \
    srt \
    gTTS \
    ffmpeg-python \
    edge-tts \
    deep-translator \
    pydub \
    soxr \
    praat-parselmouth \
    pyworld \
    torchcrepe

# FAISS – versão CPU é suficiente pro RVC
RUN pip install --no-cache-dir faiss-cpu==1.7.2

###########################
#  PIPER + COQUI XTTS     #
###########################

# Piper TTS
RUN pip install --no-cache-dir piper-tts==1.2.0

# Coqui XTTS (igual Colab: requirements_xtts + TTS 0.21.1)
RUN pip install --no-cache-dir -r requirements_xtts.txt || true
RUN pip install --no-cache-dir TTS==0.21.1 --no-deps || true

###########################
#  CUDA / CUDNN           #
###########################

RUN apt-get update && apt-get install -y --no-install-recommends libcudnn8 && \
    rm -rf /var/lib/apt/lists/*

###########################
#  APP                    #
###########################

EXPOSE 7860

# A variável YOUR_HF_TOKEN vem de fora (docker run / compose)
# Theme/linguagem/verbosity você pode ajustar aqui se quiser.
CMD ["python", "app_rvc.py", \
     "--theme", "Taithrah/Minimal", \
     "--verbosity_level", "info", \
     "--language", "portuguese"]
