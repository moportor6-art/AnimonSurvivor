# Pruebas con bot

## `bot_economia.gd` (0.18.1)
Juega una partida sin pantalla: Trey se aleja de los enemigos y da vueltas, y el bot elige la primera opción de cada ventana (subida de nivel, cofres, capturas…). Mide el dinero ganado y cuánto dura cada jefe.

```
godot --headless --fixed-fps 30 --path . -s tools/pruebas/bot_economia.gd -- mapa=ruta1 seg=1800
```

Argumentos (todos opcionales):
- `mapa=ruta1`: zona (`data/mapas.json`).
- `estrellas=0`: dificultad del mapa.
- `seg=1800`: duración de la partida.
- `perfil=nuevo` borra `user://meta.json` antes de empezar; `perfil=seguir` lo conserva (varias partidas seguidas).
- `comprar=1`: antes de jugar compra en la tienda lo más barato hasta quedarse sin dinero.
- `dios=1` (por defecto): Trey no pierde vida, para medir partidas completas aunque el bot juegue peor que una persona. `dios=0` para jugar de verdad.

Imprime una línea por minuto y al final `[bot] RESUMEN {...}` (también en `user://bot_economia.json`):
- `dinero_ganado`: todo lo que entró en la partida (derrotados, tiempo, jefes, victoria, botín vendido, logros, misiones, Lumen rivales y campamentos).
- `tienda_total`: lo que cuesta comprar toda la tienda.
- `jefes[]`: `seg` desde que aparece hasta que cae y `combate` desde el primer golpe.

Objetivos de la 0.18.1: llenar la tienda debe llevar decenas de partidas; un jefe normal 20–40 s de combate y el final 45–90 s.

El bot es más flojo que una persona: a veces su equipo cae ante el primer jefe y la partida se estanca. Para medir la economía hace falta una partida en la que el equipo pase del primer jefe.

## `captura.gd` (0.18.2)
Captura de pantalla de una partida para comparar los mapas con `docs/referencias_3d/` (necesita pantalla; en un servidor, `xvfb-run`):

```
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tools/pruebas/captura.gd -- mapa=ruta1 seg=4 x=1300 y=1700 out=/tmp/c.png
```
`x`/`y`: dónde poner a Trey (píxeles del mapa; sin ellos, el inicio). Abre todos los sectores, Trey no recibe daño y se cierran las ventanas.

## `menu_prueba.gd` (1.0.1)
Menú de inicio, editor de menú y botones de desarrollador (necesita pantalla; en un servidor, `xvfb-run`):

```
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tools/pruebas/menu_prueba.gd
```
- Margen seguro (cálculo puro con una muesca de ejemplo).
- El menú en 1280×720, 2400×1080, 1600×1200, 1024×768 y 1920×800: todo dentro del margen, sin piezas solapadas, cartas de al menos 120 px y el botón «Editar menú» a la vista.
- Desarrollador: «Todo desbloqueado» (personajes e iniciales), «Borrar todo el avance» (no toca las opciones) y los 7 toques.
- Editor de menú: tamaño, opacidad, ocultar (cartas y Jugar no se pueden ocultar), mover, espejo, guardar/cargar diseño y restablecer.
Devuelve código 1 si algo falla.
