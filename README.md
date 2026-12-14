# Builds de prueba de Animon Survivor

Cada carpeta corresponde a una versión:
- `AnimonSurvivor-X.apk`: Android (arm64)
- `AnimonSurvivor-X-windows.zip`: Windows 64 bits (descomprime y ejecuta el .exe)

El código fuente está en la rama `main`.

## Actualizador
`actualizador/manifiesto.json` es lo que consulta el juego. Los parches (`parche-X.pck`) van en la misma carpeta.
`actualizador/base.json` guarda el commit de la APK/EXE base: es la referencia para `tools/hacer_parche.py`.
