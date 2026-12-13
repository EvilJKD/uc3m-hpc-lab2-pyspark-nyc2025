#!/usr/bin/env bash
set -euo pipefail

DATA_DIR="${HOME}/data_tlc"
BASE_URL="https://d37ci6vzurychx.cloudfront.net/trip-data"
LOOKUP_URL="https://d37ci6vzurychx.cloudfront.net/misc/taxi_zone_lookup.csv"

mkdir -p "${DATA_DIR}"

echo "=== Descargando datos NYC TLC Yellow Taxi 2025 en ${DATA_DIR} ==="

for month in 01 02 03 04 05 06 07 08 09 10 11 12; do
    file="yellow_tripdata_2025-${month}.parquet"
    dest="${DATA_DIR}/${file}"
    if [ -s "${dest}" ]; then
        echo "[OMITIDO] ${file} ya existe ($(du -h "${dest}" | cut -f1))."
    else
        echo "[DESCARGANDO] ${file}..."
        curl -fL --retry 3 --retry-delay 2 -o "${dest}" "${BASE_URL}/${file}"
    fi
done

lookup_dest="${DATA_DIR}/taxi_zone_lookup.csv"
if [ -s "${lookup_dest}" ]; then
    echo "[OMITIDO] taxi_zone_lookup.csv ya existe ($(du -h "${lookup_dest}" | cut -f1))."
else
    echo "[DESCARGANDO] taxi_zone_lookup.csv..."
    curl -fL --retry 3 --retry-delay 2 -o "${lookup_dest}" "${LOOKUP_URL}"
fi

echo "=== Resumen de archivos en ${DATA_DIR} ==="
ls -lh "${DATA_DIR}"
