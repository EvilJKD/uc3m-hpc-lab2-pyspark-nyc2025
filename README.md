# Laboratorio 2 — PySpark HPC: NYC TLC Yellow Taxi (2025)

Pipeline de procesamiento masivo de datos con **Apache Spark (PySpark 4.3.0)** ejecutado en contenedor Docker (compatible con macOS y Linux) sobre los **12 meses completos de 2025** del conjunto oficial *NYC Taxi & Limousine Commission (TLC) Yellow Taxi Trip Records* en formato Apache Parquet.

## Estructura del Proyecto

- `Laboratorio2_PySpark_NYC_TLC_2025.ipynb`: Notebook único entregable con comentarios didácticos, salidas ejecutadas, 6 figuras embebidas, informe de rendimiento y espacio reservado al final (Sección 8) para las conclusiones del autor.
- `Dockerfile` y `compose.yaml`: entorno reproducible con Java, PySpark, dependencias y Jupyter Lab.
- `download_data.sh`: Script idempotente para descargar los 12 ficheros Parquet de Yellow Taxi 2025 (`yellow_tripdata_2025-01.parquet` a `2025-12.parquet`) y `taxi_zone_lookup.csv` en `~/data_tlc`.
- `requirements.txt`: Dependencias Python (`pyspark>=4.1.0` compatible con Python 3.14, `pyarrow`, `pandas`, `numpy`, `matplotlib`, `seaborn`, `jupyter`, `ipykernel`, `nbconvert`, `nbformat`).

## Mapa de Paradigmas en el Notebook

- **Spark SQL (`spark.sql(...)`)**: Sección 3 (Estudio 1 — Variante 1), Sección 5 (Estudio 3 — Pagos y Tarifas `RatecodeID`) y Sección 6.1 (Strong Scaling — Variante SQL).
- **DataFrame API (`select`, `filter`, `groupBy`, `agg`, `join`)**: Sección 2 (Ingesta, Parquet vs. CSV y Limpieza), Sección 3 (Estudio 1 — Variante 2 y Heatmap), Sección 4 (Estudio 2 — Rutas con `F.broadcast()`), Sección 5 (Estudio 3 — Propinas y `cbd_congestion_fee`) y Secciones 6.1–6.3 (Benchmarks HPC).
- **RDD API (`.rdd`, `filter`, `map`, `reduceByKey`, `mapValues`)**: Sección 3 (Estudio 1 — Variante 3) y Sección 6.1 (Strong Scaling — Variante RDD).

## Cómo reproducir con Docker (macOS y Linux)

Instala [Docker Desktop](https://www.docker.com/products/docker-desktop/) en macOS o Docker Engine con el complemento Compose en Linux. Desde la raíz del repositorio:

```bash
docker compose build
docker compose run --rm pyspark-lab bash download_data.sh
docker compose up
```

Abre [http://localhost:8888](http://localhost:8888) y abre el notebook. El repositorio está montado en `/workspace` y los datos del host en `/home/spark/data_tlc`. Para detener Jupyter, pulsa `Ctrl+C` y ejecuta `docker compose down` en otra terminal si el contenedor sigue activo.

Para ejecutar el notebook completo sin abrir el navegador:

```bash
docker compose run --rm pyspark-lab jupyter nbconvert --to notebook --execute --inplace --ExecutePreprocessor.timeout=2400 Laboratorio2_PySpark_NYC_TLC_2025.ipynb
```

## Limpieza y Filtrado de Datos

Partiendo de **48,722,602 registros brutos** (los 12 ficheros Parquet de 2025), se aplicó un filtrado de calidad de datos que descartó **4,888,025 registros anómalos (10.03%)** y retuvo **43,834,577 viajes válidos (89.97%)**.

### Reglas aplicadas sobre el dataset base (`df_clean`)
1. **Ventana temporal y coherencia de fechas:**
   - `2025-01-01 00:00:00 <= tpep_pickup_datetime < 2026-01-01 00:00:00` (elimina fechas erróneas fuera de 2025).
   - `tpep_dropoff_datetime > tpep_pickup_datetime` (descarta viajes con llegada anterior o igual a la recogida).
2. **Duración válida:** `60 <= duration_sec <= 18,000` (entre **1 minuto** y **5 horas**, eliminando cancelaciones inmediatas y taxímetros olvidados encendidos).
3. **Distancia válida:** `0 < trip_distance < 200` millas (descarta distancias nulas/negativas y valores extremos atípicos).
4. **Importes válidos:** `0 < fare_amount < 1,000` USD y `total_amount > 0` USD (descarta reembolsos, ajustes negativos y errores de tarificación).
5. **Velocidad media realista:** `1.0 <= speed_kmh <= 130.0` km/h, calculada a partir de `trip_distance` y `duration_sec` (elimina velocidades imposibles derivadas de fallos de GPS o reloj).
6. **Zonas geográficas completas:** `PULocationID IS NOT NULL` y `DOLocationID IS NOT NULL` para garantizar el cruce con `taxi_zone_lookup.csv`.

### Filtros adicionales por estudio
- **Estudio 2 (Geografía):** para la matriz de flujos entre *boroughs* se excluyen registros con `Borough = 'Unknown'` o zona nula.
- **Estudio 3 (Finanzas):** el análisis de porcentaje de propina por número de pasajeros se restringe a pagos con **tarjeta de crédito** (`payment_type = 1`) y `passenger_count` entre `1` y `6`, ya que las propinas en efectivo no quedan registradas en el taxímetro (`tip_amount = 0`). Para `cbd_congestion_fee`, los valores nulos se normalizan a `0.0`.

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
