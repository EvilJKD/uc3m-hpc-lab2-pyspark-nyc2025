FROM eclipse-temurin:17-jdk-jammy

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONUNBUFFERED=1 \
    PYSPARK_PYTHON=python3 \
    PYSPARK_DRIVER_PYTHON=python3 \
    PATH=/opt/venv/bin:$PATH \
    HOME=/home/spark

RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 python3-pip python3-venv curl ca-certificates \
    pandoc texlive-xetex texlive-fonts-recommended texlive-plain-generic && \
    rm -rf /var/lib/apt/lists/* && \
    useradd --create-home --shell /bin/bash spark

WORKDIR /workspace
COPY requirements.txt /tmp/requirements.txt
RUN python3 -m venv /opt/venv && \
    python -m pip install --no-cache-dir -r /tmp/requirements.txt && \
    mkdir -p /home/spark/data_tlc /home/spark/.local/share/jupyter && \
    chown -R spark:spark /home/spark

USER spark
EXPOSE 8888
CMD ["jupyter", "lab", "--ip=0.0.0.0", "--port=8888", "--no-browser", "--ServerApp.token=", "--ServerApp.password="]
