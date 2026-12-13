#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VENV_DIR="${HOME}/venvs/pyspark_lab2"
REQ_FILE="${SCRIPT_DIR}/requirements.txt"

echo "=== [1/5] Verificando Java y Python en WSL ==="
java -version
python3 --version

echo "=== [2/5] Creando o reutilizando entorno virtual en ${VENV_DIR} ==="
if [ ! -d "${VENV_DIR}" ]; then
    mkdir -p "$(dirname "${VENV_DIR}")"
    python3 -m venv "${VENV_DIR}"
    echo "Entorno virtual creado."
else
    echo "Entorno virtual ya existente."
fi

# shellcheck disable=SC1091
source "${VENV_DIR}/bin/activate"

echo "=== [3/5] Actualizando pip e instalando dependencias ==="
python -m pip install --upgrade pip
python -m pip install -r "${REQ_FILE}"

echo "=== [4/5] Registrando kernel Jupyter 'pyspark-lab2' ==="
python -m ipykernel install --user --name pyspark-lab2 --display-name "Python (PySpark Lab 2 - WSL)"

echo "=== [5/5] Preparando /tmp/spark-tmp y verificando PySpark + PyArrow ==="
mkdir -p /tmp/spark-tmp
python -c "import pyspark, pyarrow, pandas, matplotlib, seaborn; print('PySpark:', pyspark.__version__, '| PyArrow:', pyarrow.__version__)"
echo "Setup de WSL completado correctamente."
