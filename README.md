# Laboratorio 2 — PySpark HPC: NYC Yellow Taxi 2025

Pipeline compacto de procesamiento con PySpark sobre los 12 meses de 2025 publicados por NYC Taxi & Limousine Commission, en formato Parquet. El proyecto se ejecuta con Docker Compose.

## Alcance

- Tres estudios: velocidad media por hora, rutas más frecuentes y propinas por método de pago y pasajeros.
- Estudio temporal comparado con Spark SQL, DataFrame y RDD.
- Ejecución de los tres estudios con 1, 2, 4, 8 y 16 cores y cálculo de speedup y eficiencia.
- Conteos de viajes y tiempos medidos durante la ejecución.

El CSV de enero de 2017 no se mezcla con los datos de 2025: corresponde a otro periodo y no hace falta para el análisis acotado.

## Ejecución

Desde la raíz del proyecto:

```bash
docker compose build
docker compose run --rm pyspark-lab bash download_data.sh
docker compose up
```

Abre [http://localhost:8888](http://localhost:8888) y ejecuta `Laboratorio2_PySpark_NYC_TLC_2025.ipynb` de principio a fin. El notebook verifica que estén disponibles los 12 Parquet y el lookup de zonas antes de iniciar el análisis.

El driver de Spark usa 4 GiB de heap. Asigna a Docker al menos 6 GB de RAM y deja espacio de disco para los temporales de shuffle.

Para ejecutar el notebook sin abrir Jupyter Lab:

```bash
docker compose run --rm pyspark-lab jupyter nbconvert --to notebook --execute --inplace --ExecutePreprocessor.timeout=2400 Laboratorio2_PySpark_NYC_TLC_2025.ipynb
```

## Archivos

- `Laboratorio2_PySpark_NYC_TLC_2025.ipynb`: análisis y resultados calculados al ejecutar.
- `Dockerfile` y `compose.yaml`: entorno de Spark y Jupyter Lab.
- `download_data.sh`: descarga idempotente de los 12 Parquet y `taxi_zone_lookup.csv`.
- `requirements.txt`: dependencias de Python.
- `PLAN_MEJORA.md`: alcance y criterios de entrega.
