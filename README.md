# Animon Survivor

Fangame **sin fines de lucro** de *LumenTale: Memories of Trey* (Beehive Studios / Team17) en formato *survivor* estilo Vampire Survivors, hecho en **Godot 4.3+** para **Android y Windows**.

Sin anuncios, sin donaciones, sin ventas. Todos los derechos de LumenTale, Trey, los Animon y su arte pertenecen a sus autores.

## Cómo se juega
- Mueve a **Trey** con WASD/flechas (PC) o con el joystick táctil (mitad izquierda de la pantalla).
- Tu equipo de Animon lo sigue y **ataca solo** con sus skills reales del juego (poder, tipo, área, coste).
- Las **debilidades de tipo** son las del juego original: los números naranjas son golpes eficaces y los grises, resistidos.
- Recoge **Lumen (EXP)** para subir de nivel y elegir mejoras o entrenar a un Animon.
- A veces un Animon derrotado suelta una **Bilia**: recógela para **capturarlo**. El equipo tiene un máximo de 6.
- Los Animon **evolucionan** al nivel original cuando su evolución tiene sprite.
- Desde el minuto 5 aparecen **élites** (aura dorada). Los jefes llegan en los minutos **10, 20 y 30**; si derrotas al último, ganas.

## Contenido (v0.3)
- 48 especies / 37 líneas evolutivas con sprites de overworld en 4 direcciones.
- 6 Animon iniciales: Cadedro, Tamboad, Smellwing, Crocobit, Sapsy y Rushog.
- Textos en español sacados de la localización oficial.

## Exportar
`export_presets.cfg` ya incluye el filtro `*.json, *.bin` y los presets de Android (arm64) y Windows.

## Estructura
- `data/animon.json`: stats, tipos, debilidades, skills, evoluciones y textos.
- `data/balance.json`: todos los parámetros de balance.
- `assets/animon/`: hojas de sprites normalizadas (filas: abajo, arriba, izquierda, derecha).
- `scripts/`: un sistema por carpeta (`core`, `player`, `animon`, `enemies`, `combat`, `progression`, `fx`, `ui`). Ver `CHANGELOG.md`.
- `ROADMAP.md`: plan de versiones.

## Actualizador
Desde la pausa o el menú: **Buscar actualización**. Baja solo un parche pequeño con lo que cambió.

Para publicar un parche (desde el repo):
```
GODOT=/ruta/a/godot python3 tools/hacer_parche.py <commit_base> 0.3.1 salida --notas "Qué cambió"
```
`<commit_base>` es el de la APK/EXE instalada (está en `actualizador/base.json` de la rama `builds`). Luego se suben `salida/parche-0.3.1.pck` y `salida/manifiesto.json` a la carpeta `actualizador/` de la rama `builds`. Si cambia el motor, `project.godot` o el actualizador, hay que hacer APK/EXE nueva.

## Builds de prueba
APK y Windows en la rama [`builds`](../../tree/builds).
