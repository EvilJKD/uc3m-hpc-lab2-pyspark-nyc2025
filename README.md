# Laboratorio 2 — PySpark HPC: NYC TLC Yellow Taxi (2025)

Pipeline de procesamiento masivo de datos con **Apache Spark (PySpark 4.3.0)** ejecutado en **WSL2 (Ubuntu)** sobre los **12 meses completos de 2025** del conjunto oficial *NYC Taxi & Limousine Commission (TLC) Yellow Taxi Trip Records* en formato Apache Parquet.

## Estructura del Proyecto

- `Laboratorio2_PySpark_NYC_TLC_2025.ipynb`: Notebook único entregable con comentarios didácticos, salidas ejecutadas, 6 figuras embebidas, informe de rendimiento y espacio reservado al final (Sección 8) para las conclusiones del autor.
- `setup_wsl.sh`: Script idempotente para crear el entorno virtual `~/venvs/pyspark_lab2` en WSL, instalar las dependencias y registrar el kernel `pyspark-lab2`.
- `download_data.sh`: Script idempotente para descargar los 12 ficheros Parquet de Yellow Taxi 2025 (`yellow_tripdata_2025-01.parquet` a `2025-12.parquet`) y `taxi_zone_lookup.csv` en `~/data_tlc`.
- `requirements.txt`: Dependencias Python (`pyspark>=4.1.0` compatible con Python 3.14, `pyarrow`, `pandas`, `numpy`, `matplotlib`, `seaborn`, `jupyter`, `ipykernel`, `nbconvert`, `nbformat`).

## Mapa de Paradigmas en el Notebook

- **Spark SQL (`spark.sql(...)`)**: Sección 3 (Estudio 1 — Variante 1), Sección 5 (Estudio 3 — Pagos y Tarifas `RatecodeID`) y Sección 6.1 (Strong Scaling — Variante SQL).
- **DataFrame API (`select`, `filter`, `groupBy`, `agg`, `join`)**: Sección 2 (Ingesta, Parquet vs. CSV y Limpieza), Sección 3 (Estudio 1 — Variante 2 y Heatmap), Sección 4 (Estudio 2 — Rutas con `F.broadcast()`), Sección 5 (Estudio 3 — Propinas y `cbd_congestion_fee`) y Secciones 6.1–6.3 (Benchmarks HPC).
- **RDD API (`.rdd`, `filter`, `map`, `reduceByKey`, `mapValues`)**: Sección 3 (Estudio 1 — Variante 3) y Sección 6.1 (Strong Scaling — Variante RDD).

## Cómo Reproducir en WSL (Ubuntu)

1. Abrir una terminal en **WSL Ubuntu** y situarse en el directorio del proyecto:
   ```bash
   cd "/mnt/d/Estudios_Maestria/Master_Informatica/Computación de Altas Prestaciones/Practicas_Deberes/Laboratorio2_PySpark"
   ```
2. Configurar el entorno virtual y verificar/descargar los datos de 2025:
   ```bash
   bash setup_wsl.sh
   bash download_data.sh
   ```
3. Ejecutar o abrir el Notebook con el kernel `Python (PySpark Lab 2 - WSL)` (`pyspark-lab2`):
   ```bash
   ~/venvs/pyspark_lab2/bin/jupyter nbconvert --to notebook --execute --inplace --ExecutePreprocessor.timeout=2400 Laboratorio2_PySpark_NYC_TLC_2025.ipynb
   ```

## Resumen de Resultados (Año Completo 2025)

- **Volumen bruto:** `48,722,602` viajes (`791.53 MB` en 12 ficheros Parquet ZSTD).
- **Volumen limpio analizado:** `43,834,577` viajes (`89.97%` retenido).
- **Estudio 1 (Velocidad media por hora en 3 APIs a 16 hilos):**
  - DataFrame API: `2.984 s` (**10.44x** vs. RDD)
  - Spark SQL (`spark.sql`): `3.042 s` (**10.25x** vs. RDD)
  - RDD API: `31.164 s`
- **Estudio 2 (Rutas y geografía):** `13.785 s` (Top 1 ruta: *Upper East Side South → Upper East Side North*, 289,642 viajes).
- **Estudio 3 (Financiero + tasa CBD 2025):** `10.124 s` (`$1,262.52M` facturados, `$133.74M` en propinas, `$24.06M` en `cbd_congestion_fee`).
- **Sección 6.1 — Strong Scaling (`1 → 16` hilos): Speedup Teórico (Amdahl) vs. Práctico en las 3 Variantes:**

| Variante | $T(1)$ [s] | $T(16)$ [s] | Fracción secuencial $f$ | $S_{\max} = 1/f$ | Speedup Práctico ($p=16$) | Speedup Amdahl ($p=16$) | Eficiencia ($p=16$) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Spark SQL** | `11.075` | `6.132` | `0.5355` | `1.87x` | `1.81x` | `1.77x` | `11.3%` |
| **DataFrame API** | `7.990` | `3.155` | `0.3480` | `2.87x` | `2.53x` | `2.57x` | `15.8%` |
| **RDD API** | `157.074` | `33.972` | `0.1411` | `7.09x` | `4.62x` | `5.14x` | `28.9%` |

- **Sección 6.2 — Optimización física de consulta compleja en 2 variantes:**
  - Variante A (*SortMergeJoin*, AQE off, 200 particiones): `20.740 s`
  - Variante B1 (Optimizada en frío: *BroadcastHashJoin*, AQE on, 32 particiones): `4.573 s` (**4.54x**)
  - Variante B2 (Optimizada en caliente con caché `MEMORY_AND_DISK`): `2.509 s` (**8.27x**)
