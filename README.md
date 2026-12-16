# Animon Survivor

Fangame **sin fines de lucro** de *LumenTale: Memories of Trey* (Beehive Studios / Team17) en formato *survivor* estilo Vampire Survivors, hecho en **Godot 4.3** para **Android y Windows**. Usa los recursos originales del cliente (sprites, datos, textos, mapas, interfaz, **música, ambientes, gritos, sonidos y animaciones de skills**) con autorización del desarrollador y de Tiziano Bellu.

Sin anuncios, sin donaciones, sin ventas. Todo lo que se compra dentro del juego usa **dinero del juego**. Todos los derechos de LumenTale, Trey, los Animon y su arte pertenecen a sus autores.

**Versión actual: 1.2.1** · Plan completo en [`ROADMAP.md`](ROADMAP.md) · Cambios de cada versión en [`CHANGELOG.md`](CHANGELOG.md)

## Cómo se juega
- Mueve a **Trey** con WASD/flechas (PC), con el joystick táctil o con un **mando** (A acepta, B vuelve, Start pausa; A/X/Y habilidades, LB cura, RB revive). Elige la zona en el **mapa original de Talea**.
- Tu equipo de Animon (hasta 6) lo sigue y **ataca solo** con sus skills reales (poder, tipo, categoría, área, coste, efectos de estado), con IA por rol (atacante, tanque, sanador, especialista).
- Trey ataca con su **Holoken** (el "yo-yo" de los Lumen) y sus 13 poderes por tipo; tiene objetos activos: **Holotabla** (patinete holográfico de velocidad), Codificador de EXP, Reliquia mística, modo bilia.
- Recoge **Lumen (EXP)**, sube de nivel, elige mejoras. **Captura** Animon con Bilias (incluidos **perdidos** y formas alternativas). Con el equipo lleno, el **cambio inteligente** decide a quién reemplazar.
- Los Animon **evolucionan** con las condiciones originales (nivel, lluvia, región, capturas…), aprenden skills (auto o con Memopiedra), tienen rasgos y atributos originales.
- **Enemigos** con arquetipos y comportamientos, élites con habilidades, jefes originales con fases, evanescentes, perdidos y el **Segador** si te pasas de tiempo.
- **Clima y día/noche** originales con sus efectos; **fuentes** para descansar e interactuables que se activan con los poderes del Holoken.
- **Objetos** originales con la bolsa original y **uso inteligente** según la urgencia (o manual).
- **HUD como el original**: selector de equipo (Q/E, el Animon elegido imbuye el Holoken), rastreador de misiones y cartel de la zona. **Nada** jugable con su poder de manipular el Anivis. **Afecto** y **Sincronía**.
- Meta-progresión: **dinero**, **tienda** permanente, **logros** originales, **Animonpedia**, **Aniespacio** (reserva de Animon) y **guardado** con ranuras, respaldo, exportar/importar.

## Contenido
| | |
|---|---|
| Especies | 48 especies / 37 líneas, sprites de overworld en 4 direcciones, 30 variantes perdidas, 6 formas alternativas |
| Skills | Datos originales de `SkillData`, 351 skills de Memopiedra |
| Objetos | 231 objetos originales (consumibles, comida/recetas, equipables, piritas, entrenamiento, bilias, materiales, ingredientes, clave) |
| Mapas | Campo abierto + **Zona 01** (río, ★), **Zona 05** (Fortaleza Lumen, ★), **Zona 18** (praderas del norte, ★★), **Zona 14** (costa del sur, ★★★), horneadas del 3D original con colisiones, vegetación original (hierba, flores, árboles), fuentes y props originales; niveles ★→★★★★★ y sectores que se abren con el avance |
| Clima | 10 climas con iconos y efectos originales, ciclo de día y noche |
| Logros | 33 de los 104 originales |
| Interfaz | HUD original de LumenTale, **editor de HUD** (mover, escalar, girar, ocultar cada pieza, incluido el minimapa) con perfiles PC/móvil |
| Audio | 20 temas originales (título, zonas de día y noche, jefes, peligro, victoria y derrota), ambientes y clima, gritos de las 48 especies, sonido de 534 skills, Holoken e interfaz |
| Animaciones | 182 animaciones originales de skills (533/543 con la suya) con fase de lanzamiento e impacto, piezas 3D pre-renderizadas, estelas y sacudidas/destellos de cámara; también en las skills enemigas |
| Textos | Español de la localización oficial |

## Estructura
- `data/`: `animon.json`, `objetos.json`, `mapas.json`, `logros.json`, `quirks.json`, `meta.json` y **`balance.json`** (todo el balance es configurable ahí).
- `scripts/`: un sistema por carpeta (`core`, `player`, `animon`, `enemies`, `combat`, `progression`, `world`, `meta`, `fx`, `ui`).
- `assets/`: sprites, iconos, interfaz, mapas horneados (`assets/mapas/<zona>/`).
- `tools/`: `hacer_parche.py` (parches del actualizador), `hornear/` (zonas 3D a mapas 2D) `audio/` (bancos Wwise a ogg) y `fx/` (animaciones de skills) y `vegetacion/` (hierba, árboles y props originales). Cada una con su `LEEME.md`.
- `_test/`: pruebas automáticas (`smoke.gd`, `mapas.gd`) y scripts de capturas (solo en local).
- `tools/pruebas/`: bot de partida (`bot_economia.gd`), prueba de jefes y dinero (`jefes_economia_unidad.gd`) capturas de partida (`captura.gd`) y prueba de eventos del mapa (`eventos_mapa_prueba.gd`).

## Actualizador
Desde el menú o la pausa: **Buscar actualización**. Baja solo un parche `.pck` con lo que cambió desde la última APK/EXE completa; si cambia el motor avisa que hace falta la completa.

Para publicar un parche:
```
GODOT=/ruta/a/godot python3 tools/hacer_parche.py <commit_base> 0.14.1 salida --notas "Qué cambió"
```
`<commit_base>` está en `actualizador/base.json` de la rama `builds`. Se suben `parche-X.pck` y `manifiesto.json` a `actualizador/` de esa rama.

## Builds
APK (Android arm64) y Windows en la rama [`builds`](../../tree/builds), una carpeta por versión.

## Exportar
`export_presets.cfg` ya incluye el filtro `*.json, *.bin` y los presets de Android y Windows.
