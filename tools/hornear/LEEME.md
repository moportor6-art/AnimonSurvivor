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

## Vista 3D (0.18)
`hornear3d.gd` hornea el suelo en proyección oblicua (cámara cenital + cizalla en el shader: z' = z − f(y)·cizalla,
con f comprimiendo lo que pasa de `corte`). Ejemplo para la Zona 01:
`xvfb-run -a godot --path proj --rendering-driver opengl3 -s hornear3d.gd -- --gltf p01/mapa_i.gltf --mats p01 --out z3d.png --x0 -150 --z0 -160 --x1 160 --z1 95 --ppu 24 --tile 1000 --cizalla 0.7 --lado 0.8 --corte 10 --pend 0.3`
Luego se corta en teselas `s3d_X_Y.jpg` de 2048 px y se exporta `alturas.png` (rejilla_h suavizada, 8 bits) y el bloque
`vista3d` de `mapa.json` (teselas, alturas, h_min, h_max, cizalla, corte, pendiente).

## Acabado de la vista 3D (0.18.2)
Sobre las teselas ya horneadas, sin volver a hornear:
- `agua_mascara.py <carpeta>`: `agua.png` (R agua, G agua difuminada para la espuma) a 1/4 del mapa; imprime la mediana de la hierba para ajustar `data/mapas.json > suelo > verde`.
- `oclusion.py <carpeta>`: `oclusion.png` (z del suelo que se ve en cada píxel de la vista oblicua, 16 bits en R+G) para la silueta de Trey.
- `rellenar.py <carpeta>`: rellena con hierba de la zona el suelo transitable que quedó en blanco o negro (teselas 3D, 2D y minimapa).
