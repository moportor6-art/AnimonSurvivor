# Horneado de mapas 3D → 2D (0.11)

Herramientas usadas para pasar las zonas 3D del cliente de LumenTale a mapas 2D cenitales con colisiones.

1. `explore.py` — lee `catalog.json` (Addressables) y localiza el prefab de cada zona (`Percorso_XX`) y sus 2172 dependencias.
2. `exportar_mapa.py` — carga los bundles con UnityPy y exporta la zona a glTF (vértices en espacio de mundo, materiales con sus texturas/colores), `col_tris.npy` (triángulos de los colliders) y `datos.json` (envolventes por pieza).
3. `incrustar.py` — incrusta las PNG en el buffer del glTF (el `GLTFDocument` de Godot en ejecución no carga PNG externas).
4. `proj/hornear.gd` — Godot renderiza la zona en ortográfica desde arriba por teselas con los shaders originales reconstruidos (triplanar de acantilados, caminos, bordes alfa, básico).
5. `c/raster.c` (`gcc -O3 -o raster raster.c`) — rasteriza alturas y agua a rejilla cenital; `compilar.py` crea `rejilla_h/w.npy`.
6. `zona.py` — zona jugable: transitable = hay suelo, no agua, sin pendiente fuerte (`PEND`), sin muros de collider; recorta, exporta `suelo.jpg`, `colision.png` (celda 0,5 u) y `mapa.json`.

Las salidas van a `assets/mapas/<id>/` (suelo partido en teselas de 2048 px + `mini.jpg` para el minimapa).
Limitación conocida: la vegetación instanciada por GPU (hierba y árboles) no sale en el horneado; los árboles sí bloquean por sus colliders.
