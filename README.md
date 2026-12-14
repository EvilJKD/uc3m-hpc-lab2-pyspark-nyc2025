# Laboratorio 2 — PySpark HPC: NYC TLC Yellow Taxi (2025)

Pipeline de procesamiento masivo de datos con **Apache Spark (PySpark 4.2.1)** ejecutado en contenedor Docker sobre los **12 meses completos de 2025** del conjunto oficial *NYC Taxi & Limousine Commission (TLC) Yellow Taxi Trip Records* en formato Apache Parquet.

## Estructura del Proyecto

- `Laboratorio2_PySpark_NYC_TLC_2025.ipynb`: Notebook único entregable con comentarios didácticos, salidas ejecutadas, figuras embebidas, análisis de *speedup* e informe consolidado de rendimiento y espacio reservado al final (Sección 8) para las conclusiones del autor.
- `Dockerfile` y `compose.yaml`: entorno reproducible con OpenJDK 17, Python 3.10, PySpark, dependencias y Jupyter Lab.
- `download_data.sh`: Script idempotente para descargar los 12 ficheros Parquet de Yellow Taxi 2025 (`yellow_tripdata_2025-01.parquet` a `2025-12.parquet`) y `taxi_zone_lookup.csv` en `~/data_tlc`.
- `requirements.txt`: Dependencias Python (`pyspark>=4.1.0`, `pyarrow`, `pandas`, `numpy`, `matplotlib`, `seaborn`, `jupyter`, `ipykernel`, `nbconvert`, `nbformat`).

## Mapa de Paradigmas en el Notebook

- **SparkSQL — DataFrame API (`select`, `filter`, `groupBy`, `agg`, `join`, `F.when`)**:
  - Sección 2 (Ingesta, Parquet vs. CSV y Limpieza).
  - Sección 3 (Estudio 1 — **Viajes más comunes y distribución geográfica** con `F.broadcast()`).
  - Sección 4 (Estudio 2 — **Registros financieros**: métodos de pago, tarifas `RatecodeID`, propinas y `cbd_congestion_fee`).
  - Sección 5 (Estudio 3 — **Velocidad media por hora**, implementación Spark DataFrame).
  - Sección 6 (Análisis de *speedup* y escalabilidad fuerte — implementación Spark DataFrame).
- **Consulta SQL (`spark.sql(...)`)**:
  - Sección 5 (Estudio 3 — **Velocidad media por hora**, implementación Consulta SQL).
  - Sección 6 (Análisis de *speedup* y escalabilidad fuerte — implementación Consulta SQL).
- **RDD API (`.rdd`, `filter`, `map`, `reduceByKey`, `mapValues`, `sortByKey`)**:
  - Sección 5 (Estudio 3 — **Velocidad media por hora**, implementación RDD pura desde `df_raw.select(...).rdd`).
  - Sección 6 (Análisis de *speedup* y escalabilidad fuerte — implementación RDD, tomada como ***baseline* más lento**).

## Cómo reproducir con Docker

Instala [Docker Desktop](https://www.docker.com/products/docker-desktop/). Desde la raíz del repositorio:

```bash
docker compose build
docker compose run --rm pyspark-lab bash download_data.sh
docker compose up
```

Abre [http://localhost:8888](http://localhost:8888) y abre el notebook. El repositorio está montado en `/workspace` y los datos locales están disponibles en `/workspace/data_tlc` (o en `/home/spark/data_tlc` si se usa `${HOME}/data_tlc`). Para detener Jupyter, pulsa `Ctrl+C` y ejecuta `docker compose down`.

Para ejecutar el notebook completo sin abrir el navegador:

```bash
docker compose run --rm -e DATA_DIR=/workspace/data_tlc pyspark-lab jupyter nbconvert --to notebook --execute --inplace --ExecutePreprocessor.timeout=3600 Laboratorio2_PySpark_NYC_TLC_2025.ipynb
```

## Limpieza y Filtrado de Datos

Partiendo de **48,722,602 registros brutos** (los 12 ficheros Parquet de 2025), se aplicó un filtrado de calidad de datos que descartó **4,888,025 registros anómalos (10.03%)** y retuvo **43,834,577 viajes válidos (89.97%)**.

### Reglas aplicadas sobre el dataset base (`df_clean` y equivalente RDD)
1. **Ventana temporal y coherencia de fechas:**
   - `2025-01-01 00:00:00 <= tpep_pickup_datetime < 2026-01-01 00:00:00` (elimina fechas erróneas fuera de 2025).
   - `tpep_dropoff_datetime > tpep_pickup_datetime` (descarta viajes con llegada anterior o igual a la recogida).
2. **Duración válida:** `60 <= duration_sec <= 18,000` (entre **1 minuto** y **5 horas**, eliminando cancelaciones inmediatas y taxímetros olvidados encendidos).
3. **Distancia válida:** `0 < trip_distance < 200` millas (descarta distancias nulas/negativas y valores extremos atípicos).
4. **Importes válidos:** `0 < fare_amount < 1,000` USD y `total_amount > 0` USD (descarta reembolsos, ajustes negativos y errores de tarificación).
5. **Velocidad media realista:** `1.0 <= speed_kmh <= 130.0` km/h, calculada a partir de `trip_distance` y `duration_sec` (elimina velocidades imposibles derivadas de fallos de GPS o reloj).
6. **Zonas geográficas completas:** `PULocationID IS NOT NULL` y `DOLocationID IS NOT NULL` para garantizar el cruce con `taxi_zone_lookup.csv`.

### Filtros adicionales por estudio
- **Estudio 1 (Viajes más comunes):** para la matriz de flujos entre *boroughs* se excluyen registros con `Borough = 'Unknown'` o zona nula.
- **Estudio 2 (Registros financieros):** el análisis de porcentaje de propina por número de pasajeros se restringe a pagos con **tarjeta de crédito** (`payment_type = 1`) y `passenger_count` entre `1` y `6`, ya que las propinas en efectivo no quedan registradas en el taxímetro (`tip_amount = 0`). Para `cbd_congestion_fee`, los valores nulos se normalizan a `0.0`.

## Resumen de Resultados (Año Completo 2025)

- **Volumen bruto:** `48,722,602` viajes (`791.53 MB` en 12 ficheros Parquet ZSTD).
- **Volumen limpio analizado:** `43,834,577` viajes (`89.97%` retenido).
- **Estudio 1 — Viajes más comunes (`SparkSQL — DataFrame API`):** `29.617 s` (Top 1 ruta: *Upper East Side South → Upper East Side North*, `289,642` viajes; Top 1 recogida: *Upper East Side South*, `1,990,275` viajes; mayor facturación en Top 10: *JFK Airport*, `$152.13M`).
- **Estudio 2 — Registros financieros + tasa CBD 2025 (`SparkSQL — DataFrame API`):** `32.199 s` (`$1,262.52M` facturados, `$133.74M` en propinas, `$24.06M` en `cbd_congestion_fee`).
- **Estudio 3 — Velocidad media por hora en 3 implementaciones (16 hilos, `43,834,577` viajes verificados):**
  - **Spark DataFrame API:** `7.242 s` (**`22.61x`** vs. Baseline)
  - **Consulta SQL (`spark.sql`):** `8.096 s` (**`20.23x`** vs. Baseline)
  - **RDD API (Baseline — método más lento):** `163.740 s` (`1.00x`)
- **Sección 6 — Análisis de Speedup (Velocidad media por hora, `1 → 16` hilos):**

| Hilos ($p$) | $T_{\text{SQL}}$ [s] | $T_{\text{DataFrame}}$ [s] | $T_{\text{RDD}}$ [s] (Baseline) | Speedup SQL vs. Baseline($p$) | Speedup DF vs. Baseline($p$) | Speedup Global DF vs. $T_{\text{RDD}}(1)$ |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `1` | `30.206` | `13.429` | `440.441` | `14.58x` | `32.80x` | `32.80x` |
| `2` | `9.790` | `6.352` | `229.115` | `23.40x` | `36.07x` | `69.34x` |
| `4` | `10.280` | `6.746` | `170.857` | `16.62x` | `25.33x` | `65.29x` |
| `8` | `9.036` | `4.405` | `107.539` | `11.90x` | `24.41x` | `99.99x` |
| `16` | `8.436` | `4.475` | `118.300` | `14.02x` | `26.44x` | `98.43x` |

- **Escalabilidad fuerte (`1 → 16` hilos) — Speedup Teórico (Amdahl) vs. Práctico:**

| Implementación | $T(1)$ [s] | $T(16)$ [s] | Fracción secuencial $f$ | $S_{\max} = 1/f$ | Speedup Práctico ($p=16$) | Speedup Amdahl ($p=16$) | Eficiencia ($p=16$) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Consulta SQL** | `30.206` | `8.436` | `0.1365` | `7.33x` | `3.58x` | `5.25x` | `22.4%` |
| **Spark DataFrame** | `13.429` | `4.475` | `0.2471` | `4.05x` | `3.00x` | `3.40x` | `18.8%` |
| **RDD API (Baseline)** | `440.441` | `118.300` | `0.1673` | `5.98x` | `3.72x` | `4.56x` | `23.3%` |
