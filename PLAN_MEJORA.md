# Plan de mejora del trabajo

## Objetivo

Entregar un único notebook reproducible con Docker que cumpla el enunciado sin ampliar el proyecto más de lo necesario.

## Alcance

- Usar los 12 meses consecutivos de Yellow Taxi 2025 en Parquet. El CSV de enero de 2017 queda fuera del análisis principal porque no es del mismo periodo y no aporta una comparación controlada.
- Mantener solo tres estudios:
  1. Velocidad media por hora, implementada con Spark SQL, DataFrame y RDD.
  2. Rutas más frecuentes, con DataFrame API.
  3. Propinas por método de pago, con DataFrame API.
- Para cada estudio, informar tiempo de ejecución y número de viajes procesados.
- Añadir una comparación de aceleración en dos variantes de la consulta de rutas: join estándar y broadcast join. Mantener el mismo resultado y volumen en ambas.
- Ejecutar la preparación, descarga y notebook mediante Docker Compose.

## Fuera de alcance

- Comparar años distintos o mezclar el CSV de 2017 con los Parquet de 2025.
- Añadir más estudios, gráficos o benchmarks de escalabilidad que no sean necesarios para responder al enunciado.
- Mantener instrucciones de instalación local o específicas de un sistema operativo.

## Criterios de entrega

- El notebook corre de principio a fin con el flujo Docker documentado.
- Se identifican claramente las tres APIs y los tres estudios.
- Los tiempos, conteos y aceleración se calculan durante la ejecución; no se presentan resultados de ejemplo como mediciones actuales.
- El notebook explica brevemente la limpieza aplicada y registra cuántos viajes quedan tras ella.
