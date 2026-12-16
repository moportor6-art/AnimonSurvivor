# Roadmap de Animon Survivor

Fangame sin fines de lucro de *LumenTale: Memories of Trey*. Es un survivor (Vampire Survivors + Brotato + Halls of Torment) con identidad propia: Trey es el Tamer y los Animon pelean solos.

## Reglas de desarrollo
- Inspeccionar antes de modificar, conservar lo que funciona y no reconstruir desde cero.
- Implementar una versión a la vez y probarla antes de seguir (`_test/smoke.gd` + simulación con bot).
- Todos los parámetros van en `data/balance.json`; los datos van separados del código.
- Usar recursos originales de LumenTale; si falta una animación, usar una alternativa compatible y documentarla.
- La caída de un Animon nunca termina la partida. Solo hay derrota cuando muere Trey.
- Cada mapa dura 30 minutos (configurable) y se juega en una zona concreta del mapa original.
- Cada versión entrega: funcionalidades, archivos, sistemas reutilizados, problemas, pruebas, errores pendientes y compatibilidad (`CHANGELOG.md`).

## Versiones

| Versión | Contenido | Estado |
|---|---|---|
| 0.1 | Prototipo jugable: Trey, seguimiento, enemigos, skills reales como armas, tipos, Bilias, evoluciones, mejoras, hordas y jefes | ✅ |
| 0.2 | Arquitectura modular, `balance.json`, pooling, grid espacial, élites, barra de jefe, partida de 30 min | ✅ |
| **0.3** | **URGENTE · Actualizador por parches + Opciones + Editor de HUD** (detalle abajo) | ✅ |
| 0.4 | Supervivencia individual: vida/defensa de cada Animon, incapacitación, reanimación configurable, modo emergencia. Roles (atacante, tanque, sanador, especialista) y formación. Barras de vida por Animon | ✅ |
| **0.5** | **IA táctica por rol + combate avanzado**: los Animon se separan según su rol y salen a pelear, y junto a Trey solo se quedan los necesarios (detalle abajo). Efectos de estado originales (`ChangeStat`, `ApplyEoT`, `DispelEffect`, `DrainEffect`, `ChangeIncomingDamageEffect`), críticos, sinergias elementales. Skills de contacto (`IsContact`) cuerpo a cuerpo y el resto a distancia | ✅ |
| **0.6** | **HUD e interfaz originales de LumenTale** (detalle abajo): barras, marcos, iconos de tipo y categoría, avisos de skill, eficacia, StatUp/StatDown, barra de jefe y escena de evolución originales | ✅ |
| 0.7 | Objetos y consumibles de LumenTale (auto-heal, Dispel, Repel, comida/recetas), cofres, HUD de objetos con la bolsa original | ✅ |
| **0.8** | **Holoken de Trey (el "yo-yo" de los Lumen)**: Trey lanza el Holoken como ataque propio, más débil que los Animon (daño bajo, empuje, aturdir breve), con las animaciones originales `Trey_Holoken_Launch_*`; mejorable por niveles y con los 13 poderes Holoken por tipo (`*PowerPages`) como mejoras; configurable en `balance.json > holoken`. Progresión y meta-progresión: mejoras por categoría, quirks originales, evolución de skills por datos. **Tienda permanente** con la moneda de las partidas. **Logros y desbloqueos** (iniciales, mapas). **Animonpedia** con bonos por capturar y derrotar especies | ✅ |
| **0.9** | **Objetos activos, Holotabla y progresión del Holoken** (detalle abajo): **Holotabla** original (patinete que levita) como botón temporal de velocidad con sus animaciones `Holoboard*` en 8 direcciones; resto de objetos clave y de entrenamiento del original; **Holoken que se mejora con dinero del juego** (no empieza con todo su potencial); opción **auto-aprender skills** o elegir a mano con la Memopiedra | ✅ |
| 0.10 | Enemigos: arquetipos (rápido, resistente, curandero, a distancia con sus skills, explosivo, invocador). **Comportamientos**: manadas, ladrones que roban gemas y huyen, los que huyen heridos, pasivos. Élites con habilidades, jefes con fases (`BossData`) y sus rasgos de jefe (Desenvaine, Cambio de fase, Encarnación, Espíritu flamígero, Legado, Mejora). **Animon evanescentes** y **Animon perdidos** (variante rara con su paleta `LostPalette` y la Bilia perdida). **Segador**: enemigo imparable si pasas del tiempo del mapa | ✅ |
| 0.11 | Mapas originales: horneado de zonas 3D a 2D con colisiones, 3 mapas con sus `SpawnMaps`. **Ciclo día/noche y clima** del original (afectan spawns y evoluciones `EvolveByNight/Day/Weather`). Minimapa con flecha guía al jefe. **Guardado** con varias ranuras, respaldo automático y exportar/importar. Desbloqueo de mapas por logros. Fuentes, interactuables con poderes del Holoken, mapa de Talea y Aniespacio | ✅ |
| 0.11.1 | Arreglos: **Holotabla visible** (tabla holográfica bajo los pies, orientada a la marcha) y botones usables **mientras te mueves** (multitáctil). Enemigos y Animon **cruzan los bordes** de los mapas (pista de entrenador, escalones) para poder atacar; Trey sí choca. **Uso inteligente de objetos** por urgencia (Trey y Animon, emergencias). **Dificultad por mapa** (estrellas, nivel y vida de los enemigos) | ✅ |
| **0.12** | **Audio original "tal cual"** (detalle abajo): música de cada zona de día y de noche, temas de combate, de jefes y de eventos, pantalla de título, gritos de los Animon, sonidos de skills, del Holoken, de la interfaz y ambientes, sacados de los bancos Wwise del juego con sus nombres reales. Opciones de volumen por canal | ✅ |
| **0.13** | **Animaciones de skills originales** (detalle abajo): las animaciones `SkillAnimations/<Tipo>/<Skill>` del juego (sistemas de partículas, texturas, colores y tiempos) convertidas a efectos 2D: 169 efectos, 498 de 543 skills con la suya y el resto con una de su tipo | ✅ |
| **0.13.1** | **Animaciones de skills completas** (detalle abajo): piezas 3D pre-renderizadas a hojas de sprites, estelas, movimiento y tiempos de la línea de tiempo original (lanzamiento → viaje → impacto), efectos de VFX Graph rehechos, cámara adaptada (sacudida y destellos) y animaciones en las skills enemigas | ✅ |
| **0.14** | **Recursos de mapa y clima originales**: vegetación instanciada (hierba `BillboardGrass` y árboles) en el horneado, **fuentes con su modelo original** (`SM_Fontana`, `Fountains_1`) y obstáculos (cristales, bombas frutales, ventiladores) con sus modelos, partículas originales de lluvia/nieve/ceniza/arena/niebla, Zona 01 horneada. **Progresión dentro de cada mapa**: récord por mapa, dificultad que sube por niveles (★ → ★★★★★) al superarlo y sectores del mapa que se abren conforme avanzas | ✅ |
| 0.14.1 | Arreglos de mapa: **sin muros invisibles** (puentes, escaleras, plazas elevadas y orillas transitables; las colisiones se rehacen por continuidad de altura y se ignoran los colliders invisibles), **clima que dura un rato** (50–90 s) y vuelve a despejarse, niebla más tenue y opción de **intensidad del clima** | ✅ |
| **0.16** | **Mapas a fondo** (detalle abajo): **auditoría automática de colisiones** de todos los mapas horneados (todo lo transitable se alcanza a pie, sin barreras al final). **8 personajes jugables** con sus sprites y retratos originales (Trey, Ales, Max, Julia, Kapan, Niki, Bash, Blanco) y pasivas propias. **20 misiones por mapa** que dan dinero y **desbloquean personajes**. **Zona 01 ampliada ×4** (islas y puentes del norte). **6 desafíos** (Sin objetos, Monotipo, Contrarreloj, Horda infinita, Trey frágil, Sin Holoken) con multiplicador de dinero y premio la primera vez. **8 logros** nuevos | ✅ |
| **0.17** | **Historia y eventos originales** (era la 0.15; se publica como 0.17 porque el actualizador solo sube de versión; detalle abajo): **motor de eventos** que interpreta los grafos originales (diálogos con mugshots, fundidos, esperas, música y sonidos, sacudidas, ramas, variables, quests, tutoriales, flashbacks, combates). **Modo Historia: capítulo 1** con sus 32 escenas y 780 líneas. **Cinemáticas**: documental de la intro con sus paneles, flashbacks, arranque de Trey. **5 combates de historia**. **Tutoriales** originales. **Lumen rivales** con sus equipos y frases y **campamentos de escuadrón** con capitán. Música y sonidos de evento | ✅ |
| 0.17.1 | Arreglos: **todos los menús con scroll** y arrastre táctil, ventanas que no se salen de la pantalla, mapa de Talea completo, **sin temblor continuo** (sacudidas limitadas y regulables), **Moka de Ales** (habilidad original) y **skills enemigas** con sus formas originales (embestida, zona, dardos, orbes) | ✅ |
| **0.18** | **Mapas en 3D, primera parte**: las 4 zonas horneadas en **vista inclinada** desde su malla 3D original (acantilados, puentes, farolas, rocas y torres de lado), agua nueva, todo lo del mundo se eleva con el relieve (shader de altura), cámara que sube con Trey y opción Mapas en 3D / 2D | ✅ |
| **0.18.1** | **Rebalanceo de economía y jefes** (pedido; detalle abajo): el dinero está desproporcionado (con solo una partida completa de 30 min y otra de 10 min se llena toda la tienda) y los jefes duran 2–3 segundos. Dinero por partida, precios y escalado de la tienda, vida y defensa de los jefes por estrellas y nivel del equipo, fases que no se salten | ✅ |
| 0.18.2 | **Mapas en 3D, acabado** (con las capturas de `docs/referencias_3d/`): agua animada con espuma en las orillas, sombras suaves, Trey tapado por lo que tenga delante (árboles y acantilados), hierba original más densa, minimapa a juego, revisar zonas recortadas | ✅ |
| 0.19 | **Eventos en el mapa**: tiendas y clubs Lumen (`ProductDatabase`) dentro de las partidas, beneficios temporales de los campamentos, candados ancestrales y teletransportes, Flauta mística, periódico e imágenes de historia (`ShowPicture`) | ✅ |
| **0.20** | **Soporte de mando** (moverse, menús, pausa y habilidades con el mando, por código para que llegue por parche) e **Iotamor y Pymant** con sus sprites, tipos, características y skills originales | ✅ |
| **1.0** | **Capítulo 1 completo, HUD como el original y versión estable**: Cierra el capítulo 1 (Borgo Iride y Bosque Escarlata) y deja el juego estable con la interfaz del original. Incluye a Nada como personaje jugable con su poder de manipular el Anivis. | ✅ |
| **1.0.1** | **Menú de inicio rediseñado, editor de menú y botones de desarrollador** (pedido): margen seguro, logo en la esquina, cartas más grandes (distribución calculada), «Editar menú» (mover, tamaño, opacidad, ocultar, perfiles, preajustes y 3 diseños), «Todo desbloqueado» y «Borrar todo el avance» (doble confirmación) ocultos tras 7 toques en la versión. | ✅ |
| **1.1** ✅ | **Capítulo Magnolia (capital de Talea)**: 35 escenas (`MG_Main_*`), 21 combates (gruñidos, Eman, 9 Lumen de AARI, Kines, Blanco ×2, Eterjian, Majetsune), 29 Animon nuevos, Nada con Anivis automático y arreglos de Holoken y plantas. |  |
| **1.1.1** ✅ | **Plaza de Magnolia jugable** (2D horneada; los combates del capítulo 2 se juegan ahí). |  |
| **1.1.2** ✅ | **Barrio periférico de Magnolia** y Lumen/campamento de la región. |  |
| **1.1.3** ✅ | **Barrio rústico y distrito comercial de Magnolia** (4 mapas de Magnolia). |  |
| **1.1.4** ✅ | **Vista 3D de los 4 mapas de Magnolia.** |  |
| **1.1.5** ✅ | **Club Lumen, Estadio Lumen y Mazmorra AARI.** | |
| **1.1.6** ✅ | **Misiones y logro de Magnolia.** | |
| (1.1, nota) |  *(El menú rediseñado, el editor de menú y los botones de desarrollador ya salieron en la **1.0.1**.)* | |
| **1.2** ✅ | **Capítulo Costa Linda**: 21 escenas (`CL_Main_*`) y mapa Paseo marítimo. | |
| **1.2.1** ✅ | **Costa Linda ampliada**: vista 3D, barco de Blumester, club Lumen, Gruta Carmesí, misiones y logro. (Cuartel y mapa de Nipo descartados: sin geometría útil.) | |
| **1.3** ✅ | **Capítulo Mirasilva**: 14 escenas principales (`MS_Main_*`), 4 mapas, 14 Animon nuevos, misiones y logro. | |
| **1.14** ✅ | **Calidad de mapas de ciudad opcional** (Normal/Alta, 16 px/unidad). | |
| **1.13** ✅ | **Cinemáticas al entrar al nivel** con opción de saltarlas. | |
| **1.12** ✅ | **Historia integrada en el Survivor** (botón en el mapa de Talea, ★, desbloqueo por capítulo) + rocas 3D. | |
| **1.11** ✅ | **Capítulo 10: Memorenia**: 16 escenas, 5 combates, mapa exterior. Historia principal completa (10 capítulos). | |
| **1.10** ✅ | **Capítulo 9: Arsilia**: 37 escenas, 8 combates, mapa exterior. | |
| **1.9** ✅ | **Capítulo 8: Altipetra**: 16 escenas, 7 combates, 2 mapas. | |
| **1.8** ✅ | **Capítulo 7: Voltar**: 20 escenas, 6 combates, parque de atracciones. | |
| **1.7** ✅ | **Capítulo 6: Speranova**: 22 escenas, 9 combates, mapa exterior. | |
| **1.6.1** ✅ | **Paradine completo (exteriores)**: zonas agrícola, industrial y residencial. | |
| **1.6** ✅ | **Capítulo 5 Paradine** + mapa de Talea con un pin por lugar. | |
| **1.5** ✅ | **Cinemáticas en sus lugares**: fondos de escena tomados de los mapas reales. | |
| **1.4** ✅ | **Fidelidad de exteriores**: suelo original (Terrain) en Magnolia, Costa Linda y Mirasilva. | |
| **1.3.2** ✅ | **Afinado de mapas existentes**: 3D en todos los interiores, AARI por pisos y exterior. | |
| **1.3.1** ✅ | **Mirasilva ampliada**: vista 3D, pisos 1 y 2 del castillo de Baza y misiones. | |
| **1.4** | **Capítulo Arsilia**: 37 escenas (`AL_Main_*`). El juicio y combate de escuadrón. | |
| **1.5** | **Capítulo Altipetra**: 16 escenas (`AP_Main_*`). El rito, Morsiver y combate de escuadrón. | |
| **1.6** | **Capítulo Memorenia**: 16 escenas (`MR_Main_*`). El Animon gigante, la fuente de Anivis, Eman y combate de escuadrón. | |
| **1.7** | **Capítulo Paradine**: 17 escenas (`PD_Main_*`). El Corazón del Edén y dos combates de escuadrón. | |
| **1.8** | **Capítulo Speranova**: 23 escenas (`SP_Main_*`). Generadores, laboratorio secreto, Kines y combate de escuadrón. | |
| **1.9** | **Capítulo Volteria**: 23 escenas (`VL_Main_*`). La noria, Blumester y combate de escuadrón. | |
| **2.0** | **Final, postgame y juego completo**: El final de la historia y todo el contenido del original. | |

## Plan de las próximas versiones

También está en GitHub como hitos e issues: [Milestones](../../milestones) · [Issues](../../issues). Se publica con `python3 tools/roadmap/publicar.py` desde `tools/roadmap/plan.json`.

### 1.0 — Capítulo 1 completo, HUD como el original y versión estable (hecha)
Cierra el capítulo 1 (Borgo Iride y Bosque Escarlata) y deja el juego estable con la interfaz del original. Incluye a Nada como personaje jugable con su poder de manipular el Anivis.
- **HUD como el original**: Rastreador de misiones arriba a la izquierda: rombo naranja (principal) y escudo turquesa (secundaria), título y objetivo en cápsula oscura; Selector de equipo abajo a la derecha: círculo grande con el Animon activo y los dos laterales, letras Q/E/R o botones del mando; Botones de habilidades (Holotabla, Codificador…) con el estilo del original; Cartel con el nombre de la zona al entrar (abajo a la izquierda, con su línea); Iconos de botón según el dispositivo: táctil, teclado o mando; Editor de HUD y perfiles PC/móvil adaptados a las piezas nuevas.
- **Nada jugable**: Nada, la chica que acompaña a Trey, como personaje seleccionable con su sprite, retrato y mugshots originales; Su poder original: manipular el Anivis. En el survivor, una habilidad activa que da forma al Anivis con cualquier poder elemental (activa cristales, bombas, ventiladores, candados y teletransportes sin el poder del tipo) y una onda de Anivis que daña y empuja; Pasiva propia y misión de desbloqueo; Sus escenas de historia la usan como en el original.
- **Capítulo 1: lo que falta**: Imagen de historia (`ShowPictureAction`) y fundidos de imagen (`FadePictureAction`); Misiones secundarias del capítulo 1 (Borgo Iride y Bosque Escarlata); Revisar que las 32 escenas se pueden jugar de principio a fin.
- **Afecto y Sincronía**: Afecto del Animon (`BaseAffection`): sube al pelear juntos y da bonos; Sincronía: botón especial una vez por partida o por jefe, con el icono `Icona_Syncro` y su sonido.
- **Versión estable**: Todas las pruebas automáticas sin fallos; Bot en las 4 zonas con ★ a ★★★★★; FPS en móvil (Poco F9 Ultra) y opciones de calidad si hace falta; Guardado, carga, exportar/importar y actualizador.

### 1.1 — Capítulo Magnolia (capital de Talea)
40 escenas (`MG_Main_*`). Combates: gruñidos, Eman, Kines y Blanco (dos veces). Club Lumen y la tienda de la capital.
- Lo de cada capítulo: Escenas de historia de la región extraídas del cliente (grafos `MA_Main_*`) con diálogos en español, mugshots, música y sonidos; Combates y jefes de historia de la región con sus sprites y datos originales; Zonas (Áreas) de la región horneadas en 3D con el acabado de la 0.18.2 (colores, agua, hierba, oclusión) y sus colisiones; Animon nuevos de la región: sprites en 4 direcciones, datos (FormData), skills, gritos y evoluciones; Escuadrón, campamento, tienda y Lumen rivales de la región; Misiones secundarias de la región (de las 88 originales); Logros originales que se desbloquean con lo nuevo; Pruebas (bot + pruebas del capítulo) y parche del actualizador.
- **Extra**: DGL, escáner y emociones: menú con el estilo del DGL, escanear enemigos y emociones de los Animon que siguen a Trey (pasa de la 1.0).
- **Extra**: APK y EXE completas (nueva base del actualizador), cuando esté la clave de firma de la APK original.
- **Extra**: Cocina: ingredientes → 112 recetas originales en las fuentes.
- **Extra (pedido) — HECHO en la 1.0.1 (antes del capítulo)**: **menú de inicio rediseñado, editor de menú y botones de desarrollador**:
  - **Margen seguro** en los cuatro lados de todas las interfaces: hoy las orillas salen recortadas (la tarjeta de la izquierda y el panel derecho tocan el borde); respetar muesca y esquinas redondeadas (zona segura del sistema).
  - **Logo del juego en la esquina libre** (arriba a la izquierda, pequeño, junto al texto «Fangame… · v1.0 · Elige tu Animon inicial» en una línea) en lugar del centro de arriba. El espacio liberado pasa a la **rejilla de cartas** y al **panel derecho**.
  - **Cartas de los iniciales más grandes** en el móvil, con el nombre debajo. Tamaño **calculado según el espacio libre** (no fijo): si 3×2 no cabe, se reordena o se usa scroll.
  - **Panel derecho más alto**, con sus botones sin apretarse.
  - **Pruebas de pantalla**: menú en 1280×720 (PC), 2400×1080 (móvil 20:9) y 4:3, sin recortes ni solapes.
  - **Botones de desarrollador** en una sección «Desarrollador» dentro de Opciones (no sueltos en el menú):
    - **Desbloquear todos los personajes** (Trey, Ales, Nada, Julia, Max, Niki, Kapan, Blanco, Bash…) sin cumplir sus misiones.
    - **Borrar todo el avance** para empezar de 0: dinero, tienda, logros, personajes, misiones, desafíos, historia, afecto, Aniespacio y partidas guardadas (no las opciones). **Doble confirmación** y mantener pulsado o escribir una palabra, porque no se puede deshacer.
    - **Sección oculta**: se muestra al tocar la versión 7 veces (o visible mientras se prueba, a decidir con el usuario) para que los jugadores no borren su partida sin querer; en la versión final queda oculta.
    - Tests: desbloquear todo deja a todos seleccionables; borrar deja el guardado como una partida nueva y conserva las opciones.

### 1.2 — Capítulo Costa Linda
21 escenas (`CL_Main_*`). Cuatro combates, jefe y combate de escuadrón.
- Lo de cada capítulo: Escenas de historia de la región extraídas del cliente (grafos `CO_Main_*`) con diálogos en español, mugshots, música y sonidos; Combates y jefes de historia de la región con sus sprites y datos originales; Zonas (Áreas) de la región horneadas en 3D con el acabado de la 0.18.2 (colores, agua, hierba, oclusión) y sus colisiones; Animon nuevos de la región: sprites en 4 direcciones, datos (FormData), skills, gritos y evoluciones; Escuadrón, campamento, tienda y Lumen rivales de la región; Misiones secundarias de la región (de las 88 originales); Logros originales que se desbloquean con lo nuevo; Pruebas (bot + pruebas del capítulo) y parche del actualizador.
- **Extra**: Minijuego de Costa Linda.
- **Extra**: Fabricación: 164 proyectos originales con materiales.

### 1.3 — Capítulo Mirasilva
24 escenas (`MS_Main_*`). Combates contra Rezza, Mango y Baza, y combate de escuadrón.
- Lo de cada capítulo: Escenas de historia de la región extraídas del cliente (grafos `MI_Main_*`) con diálogos en español, mugshots, música y sonidos; Combates y jefes de historia de la región con sus sprites y datos originales; Zonas (Áreas) de la región horneadas en 3D con el acabado de la 0.18.2 (colores, agua, hierba, oclusión) y sus colisiones; Animon nuevos de la región: sprites en 4 direcciones, datos (FormData), skills, gritos y evoluciones; Escuadrón, campamento, tienda y Lumen rivales de la región; Misiones secundarias de la región (de las 88 originales); Logros originales que se desbloquean con lo nuevo; Pruebas (bot + pruebas del capítulo) y parche del actualizador.
- **Extra**: Cartas holográficas y sobres: 163 cartas y cartas de poder con bonos.

### 1.4 — Capítulo Arsilia
37 escenas (`AL_Main_*`). El juicio y combate de escuadrón.
- Lo de cada capítulo: Escenas de historia de la región extraídas del cliente (grafos `AR_Main_*`) con diálogos en español, mugshots, música y sonidos; Combates y jefes de historia de la región con sus sprites y datos originales; Zonas (Áreas) de la región horneadas en 3D con el acabado de la 0.18.2 (colores, agua, hierba, oclusión) y sus colisiones; Animon nuevos de la región: sprites en 4 direcciones, datos (FormData), skills, gritos y evoluciones; Escuadrón, campamento, tienda y Lumen rivales de la región; Misiones secundarias de la región (de las 88 originales); Logros originales que se desbloquean con lo nuevo; Pruebas (bot + pruebas del capítulo) y parche del actualizador.
- **Extra**: Reciclaje: sobras a recompensas.

### 1.5 — Capítulo Altipetra
16 escenas (`AP_Main_*`). El rito, Morsiver y combate de escuadrón.
- Lo de cada capítulo: Escenas de historia de la región extraídas del cliente (grafos `AL_Main_*`) con diálogos en español, mugshots, música y sonidos; Combates y jefes de historia de la región con sus sprites y datos originales; Zonas (Áreas) de la región horneadas en 3D con el acabado de la 0.18.2 (colores, agua, hierba, oclusión) y sus colisiones; Animon nuevos de la región: sprites en 4 direcciones, datos (FormData), skills, gritos y evoluciones; Escuadrón, campamento, tienda y Lumen rivales de la región; Misiones secundarias de la región (de las 88 originales); Logros originales que se desbloquean con lo nuevo; Pruebas (bot + pruebas del capítulo) y parche del actualizador.
- **Extra**: Gestionar características: subir las del Animon con materiales entre partidas.

### 1.6 — Capítulo Memorenia
16 escenas (`MR_Main_*`). El Animon gigante, la fuente de Anivis, Eman y combate de escuadrón.
- Lo de cada capítulo: Escenas de historia de la región extraídas del cliente (grafos `ME_Main_*`) con diálogos en español, mugshots, música y sonidos; Combates y jefes de historia de la región con sus sprites y datos originales; Zonas (Áreas) de la región horneadas en 3D con el acabado de la 0.18.2 (colores, agua, hierba, oclusión) y sus colisiones; Animon nuevos de la región: sprites en 4 direcciones, datos (FormData), skills, gritos y evoluciones; Escuadrón, campamento, tienda y Lumen rivales de la región; Misiones secundarias de la región (de las 88 originales); Logros originales que se desbloquean con lo nuevo; Pruebas (bot + pruebas del capítulo) y parche del actualizador.
- **Extra**: Ritual de fusión de la Reliquia mística (sacrificar hasta 3 Animon y heredar lo mejor).

### 1.7 — Capítulo Paradine
17 escenas (`PD_Main_*`). El Corazón del Edén y dos combates de escuadrón.
- Lo de cada capítulo: Escenas de historia de la región extraídas del cliente (grafos `PA_Main_*`) con diálogos en español, mugshots, música y sonidos; Combates y jefes de historia de la región con sus sprites y datos originales; Zonas (Áreas) de la región horneadas en 3D con el acabado de la 0.18.2 (colores, agua, hierba, oclusión) y sus colisiones; Animon nuevos de la región: sprites en 4 direcciones, datos (FormData), skills, gritos y evoluciones; Escuadrón, campamento, tienda y Lumen rivales de la región; Misiones secundarias de la región (de las 88 originales); Logros originales que se desbloquean con lo nuevo; Pruebas (bot + pruebas del capítulo) y parche del actualizador.
- **Extra**: Otros idiomas del cliente (inglés, italiano…).

### 1.8 — Capítulo Speranova
23 escenas (`SP_Main_*`). Generadores, laboratorio secreto, Kines y combate de escuadrón.
- Lo de cada capítulo: Escenas de historia de la región extraídas del cliente (grafos `SP_Main_*`) con diálogos en español, mugshots, música y sonidos; Combates y jefes de historia de la región con sus sprites y datos originales; Zonas (Áreas) de la región horneadas en 3D con el acabado de la 0.18.2 (colores, agua, hierba, oclusión) y sus colisiones; Animon nuevos de la región: sprites en 4 direcciones, datos (FormData), skills, gritos y evoluciones; Escuadrón, campamento, tienda y Lumen rivales de la región; Misiones secundarias de la región (de las 88 originales); Logros originales que se desbloquean con lo nuevo; Pruebas (bot + pruebas del capítulo) y parche del actualizador.

### 1.9 — Capítulo Volteria
23 escenas (`VL_Main_*`). La noria, Blumester y combate de escuadrón.
- Lo de cada capítulo: Escenas de historia de la región extraídas del cliente (grafos `VO_Main_*`) con diálogos en español, mugshots, música y sonidos; Combates y jefes de historia de la región con sus sprites y datos originales; Zonas (Áreas) de la región horneadas en 3D con el acabado de la 0.18.2 (colores, agua, hierba, oclusión) y sus colisiones; Animon nuevos de la región: sprites en 4 direcciones, datos (FormData), skills, gritos y evoluciones; Escuadrón, campamento, tienda y Lumen rivales de la región; Misiones secundarias de la región (de las 88 originales); Logros originales que se desbloquean con lo nuevo; Pruebas (bot + pruebas del capítulo) y parche del actualizador.
- **Extra**: Torneo de Ciudad Voltar: modo desafío por rondas.
- **Extra**: Minijuego del entrenamiento Lumen de Voltar.

### 2.0 — Final, postgame y juego completo
El final de la historia y todo el contenido del original.
- **Final de la historia**: Majetsune (forma controlada y forma verdadera); Eterjian, jefe final; Escenas finales e imagen final (`DisplayFinalePictureAction`).
- **Postgame**: Jefes postgame originales: Iotamor, Pymant, Morsiver, Knequital, Blumester Norte y Sur, Dualine, Nuclheart, Primalong, Kentaress, Wicedom y Kokepole; Jefe secreto Emdraquin; Jefes de Blanco (Ghorious, Garbasilisk, Babalure, Anizord, Impetoad, Chromaura).
- **Juego completo**: Modo libre con todos los mapas; Animonpedia completa; Los 104 logros originales; Aniespacio decorable con los 872 muebles.

## 0.18.1 en detalle: rebalanceo de economía y jefes (hecha)
- **Problema 1 — dinero:** con **una partida completa de 30 min y otra de 10 min** se gana tanto que se compra **toda la tienda permanente**. Hay que medir cuánto se gana de verdad por partida (derrotados, botín vendido, misiones, desafíos, multiplicadores de estrellas y de personaje) y repartirlo para que la tienda dure muchas partidas.
- Medidas: bajar el dinero base por derrotado y por minuto, poner un tope suave por partida, subir los precios con curva por nivel (cada nivel cuesta más que el anterior), revisar la venta del botín y los premios de misiones, desafíos, Lumen rivales y campamentos. Que el bot y una partida real muestren cuántas partidas hacen falta para llenar la tienda (objetivo: decenas, no una).
- **Problema 2 — jefes:** la vida de los jefes (y de los élites) dura **2–3 segundos** con un equipo normal. Hay que escalar su vida y defensa con el nivel medio del equipo, las estrellas del mapa y el minuto, poner un mínimo de duración por fase (no pasar de 3 barras a 0 en un instante) y que sus fases y ataques se lleguen a ver.
- Objetivo medible: un jefe normal dura 20–40 s y un jefe final 45–90 s con el equipo esperado para ese minuto. Prueba nueva que lo compruebe con el bot.
- Todo seguirá en `balance.json` (secciones de meta/tienda, dinero y jefes).
- **Hecho:** de 24.715 a unos 4.500 por partida de 30 min, tienda de 87.700 (20–30 partidas), jefes con vida según el equipo y las estrellas, defensa por estrellas, duración mínima por barra (20 s normal, 50 s final) y bot de pruebas `tools/pruebas/bot_economia.gd`. Detalle en el CHANGELOG.

## 0.17 en detalle: historia y eventos originales (hecha)
- **Extracción:** `tools/eventos/compilar_eventos.py` convierte los grafos `MAIN_0 … NEW_Main_24` (y el documental de la tele) a `data/eventos/*.json`, con el texto en español (por GUID de localización y, si falta, por la línea italiana), los mugshots, la música y los sonidos Wwise. `data/historia_datos.json` guarda el orden de escenas, las 6 misiones originales del capítulo, los tutoriales y los paneles de la intro.
- **Motor** (`scripts/historia/cinematica.gd`): diálogo con la caja original (placa de nombre y mugshot), máquina de escribir, opciones, fundidos, esperas, música, sonidos, sacudida, variables globales/locales, ramas, tutoriales con sus imágenes, flashbacks, arranque, misiones y combates. Botones **Auto** y **Saltar escena**.
- **Combates de historia:** salvajes y jefes del original sobre los mapas horneados; Iotamor y Pymant con sus sprites originales (0.20). Al ganar sigue la historia; al perder se puede reintentar.
- **Lumen** (`data/lumen.json`, `scripts/progression/lumen_encuentros.gd`): 66 rivales con sus sprites, equipos y frases, y 14 campamentos de escuadrón (`SquadronData`) con logo, capitán y miembros. Rivales a los 3, 7, 12, 18 y 24 min; un campamento por mapa marcado en el minimapa.
- **Pendiente:** tiendas en el mapa, periódico e imágenes sueltas (`ShowPicture`), tutoriales de combate por turnos (no aplican).

## 0.16 en detalle: mapas a fondo (hecha)
- **Auditoría de colisiones:** `_test/colisiones.gd` recorre todos los mapas con carpeta: superficie transitable mínima, todo lo transitable alcanzable a pie desde el inicio y ninguna barrera al abrir el último sector. Las rejillas se generan con `tools/hornear/colision2.py` (continuidad de altura, colliders invisibles ignorados).
- **Personajes** (`data/contratos.json > personajes`): sprites originales del overworld (`Assets/Sprites/Overworld/Character/*`, andar y reposo en 4 direcciones) y retratos de sus mugshots. Pasivas: velocidad, PV, radio de recogida, daño, daño del Holoken, experiencia, Bilias y dinero. Trey es el único con las animaciones originales de lanzamiento y Holotabla.
- **Misiones** (`misiones`): por mapa, se cumplen dentro de una partida (derrotar una especie, derrotados, capturas, sobrevivir con o sin nivel mínimo de ★, jefes, nivel de Lumen, evoluciones, ganar o superar un desafío). Dan dinero y algunas desbloquean personajes.
- **Desafíos** (`desafios`): se eligen en el mapa de Talea; multiplicador de dinero, premio la primera vez por zona, récord de minutos en la Horda.
- Pendiente de esta línea: recompensas de piezas del Holoken, objetos y aspectos; misiones en los mapas que se añadan.

## 0.12 en detalle: audio original (hecha)

Hay autorización del desarrollador y de Tiziano Bellu para usar todo el catálogo de recursos. Se usará **tal cual el original**, sin recomponer.

- **Origen:** `StreamingAssets/Audio/GeneratedSoundBanks/Windows/` (Wwise): `BGM_SoundBank`, `SFX_SoundBank`, `ANIMON_CRY_SoundBank`, `ANIMON_MOVES_SoundBank`, `MASTER_SoundBank` y 328 pistas `.wem` en streaming (550 MB). `SoundbanksInfo.xml` y los `.txt` dan el nombre real de cada pista y evento (`Play_Music`, `Play_TitleScreen`, estados `Custom_BGM`, `Battle_Type`, interruptores `AmbTimeOfDay`).
- **Conversión:** `.wem` (Vorbis de Wwise) → `.ogg` para Godot con un decodificador de Wwise, y con nombres legibles.
- **Música por zona:** la música de zona del original es **por capas** (piano, guitarra, banjo, flauta y percusión que suenan a la vez y cambian de día a noche). Se reproduce igual: capas en paralelo y sincronizadas, con el cambio de día y noche (`Morning`, `Midday`, `Evening`, `Night`). Zona 05 → `Area 04_05`, Zona 14 → `Area 13_14`, Zona 18 → `Area 18-21-22`.
- **Combate:** temas `BGM_BATTLE_*` en las oleadas fuertes, los encuentros de jefe (`BGM_EVENT_ENCOUNTER_Morsiver`…) y los combates especiales (`VS Capi Lumen`, `Tarots` por fases). Victoria y derrota con sus temas.
- **Efectos:** grito original de cada Animon al aparecer o capturarlo, sonidos de cada skill (`ANIMON_MOVES`), Holoken, Holotabla, objetos, cofres, subida de nivel, evolución (`In_EVENT_AnimonEvolution`) e interfaz.
- **Opciones:** volumen general, música, efectos, gritos y ambiente.

## 0.13 en detalle: animaciones de skills originales (hecha)

- **Origen:** 259 prefabs `Assets/Animation/SkillAnimations/<Tipo>/<Skill>.prefab` (y sus `.playable`), enlazados desde cada skill (`SkillData.SkillAnimationAsset`). Usan sistemas de partículas de Unity (86 en una sola skill, con hojas de animación de 16×16 fotogramas), materiales y texturas propias.
- **Conversión:** herramienta que lee cada `ParticleSystem` (vida, velocidad, tamaño y color en el tiempo, forma de emisión, hoja de animación, ráfagas, retardo) y lo pasa a partículas 2D de Godot con sus texturas originales. Se proyecta en vista cenital.
- **En juego:** cada skill lanza su animación original al usarla y en el impacto; skills de área con su forma, estados (quemadura, veneno…) con sus efectos. Calidad configurable para móviles.

## 0.13.1 en detalle: animaciones de skills completas (hecha)

Lo que la 0.13 no pudo convertir directamente, adaptado a Godot:

- **Piezas 3D (mallas):** espadas, cristales, rocas, rayos con forma, escudos, ondas con volumen… Se **pre-renderizan** con el mismo horneador de mapas (Godot 3D sin pantalla, con sus materiales y texturas originales) desde la vista del juego a **hojas de sprites animadas** (giro, escala y desvanecido a lo largo de su vida). En juego son sprites ligeros, sin coste 3D en el móvil.
- **Estelas (`TrailModule`, `TrailRenderer`):** se rehacen con `Line2D` que siguen a cada partícula o proyectil, con su ancho, degradado de color y textura originales.
- **Línea de tiempo (`.playable` / `PlayableDirector`):** se leen sus pistas de activación y de animación para saber qué parte del efecto va en el **lanzamiento** (sobre el Animon), cuál **viaja** hacia el enemigo y cuál va en el **impacto**, con sus tiempos reales. Así cada skill tiene inicio, recorrido y golpe como en el original.
- **VFX Graph (`VisualEffectAsset`):** su formato compilado no se puede traducir automáticamente; se aproximan con sus texturas originales en una ráfaga.
- **Cámara del combate:** las sacudidas, zooms y destellos de pantalla de las animaciones se adaptan a sacudida suave y destello en el survivor (configurable o desactivable).
- **Shaders especiales** (distorsión, disolución, atlas HCFX con recortes por malla): se recrean como shaders de Godot o se pre-renderizan junto con las mallas.
- **Skills enemigas:** los enemigos a distancia, élites y jefes usan las mismas animaciones originales.
- Calidad configurable para móviles, como en la 0.13.

## 0.3 en detalle (hecha)

### Actualizador por parches (estilo Ragnarok Survivor, adaptado a Godot)
- Botón **«Buscar actualización»** en el menú de pausa y en Opciones › Actualizador. Muestra versión instalada, versión disponible, tamaño y progreso.
- Descarga **solo lo que cambió**. Por cada versión se publica un **parche `.pck`** acumulado desde la última APK, con únicamente los scripts, datos y recursos modificados. Al arrancar, el juego lo carga encima del contenido de la APK (`ProjectSettings.load_resource_pack`).
- **Manifiesto** `actualizador/manifiesto.json` en la rama `builds` (raw de GitHub, sin necesidad de Releases): versión, tamaño, SHA-256 y versión mínima de APK.
- **Huella nativa:** si la versión nueva necesita otro motor o permisos (cambio de Godot o de plantilla), avisa que hace falta la APK completa y abre su descarga.
- **Vuelta atrás automática:** si el parche nuevo no arranca, el siguiente inicio vuelve al anterior. Botón **«Volver al contenido de la APK»**.
- Verificación SHA-256 y descarga a un archivo temporal: un parche a medias nunca se activa.
- Herramienta `tools/hacer_parche.py`: compara con la versión de la APK, exporta el `.pck` con solo los archivos cambiados y actualiza el manifiesto.

### Opciones (pantalla nueva, desde el menú principal y la pausa)
- Pestañas: Gráficos (FPS, sombras, textos de daño), Sonido (preparado para la 1.0), Controles (tamaño y modo del joystick), Guardado y Actualizador.
- Se guardan en `user://opciones.json`.

### Editor de HUD completo (como el de Ragnarok Survivor)
- Modo edición desde Opciones o la pausa: cada pieza (XP, PV, tiempo, derrotados, pausa, equipo, barra de jefe, avisos, joystick) se puede **mover, escalar, rotar, cambiar de opacidad y ocultar**.
- Un perfil por dispositivo (táctil / PC), preajustes (**Zurdo, Compacto, Grande, Transparente**) y **3 diseños propios**.
- Deshacer, restablecer y vista previa en vivo sobre una partida congelada.

## 0.9 en detalle: objetos activos, Holotabla y progresión del Holoken
Todo lo que se compra se paga con el **dinero del juego** (el que se gana en las partidas). No hay compras con dinero real: el fangame no tiene fines de lucro.

### Holotabla y objetos activos (botón temporal)
- **Holotabla** (objeto clave original: "una tabla supertecnológica capaz de aprovechar el poder del Anivis para levitar y moverse a gran velocidad"). Botón en el HUD: Trey sube a la tabla unos segundos, corre mucho más rápido y después tiene recarga. Animaciones originales `HoloboardDown/Up/Left/Right` y diagonales.
- Se compra en la tienda y se mejora: duración, velocidad, recarga y extras (por ejemplo, empujar a los enemigos que atropella o dejar estela del poder actual del Holoken).
- Pieza nueva del HUD (editable) para los botones activos, con icono, recarga y cargas.
- **Más objetos activos del original** como botones temporales: Codificador de EXP (más experiencia un rato), Flauta mística (efecto especial a definir con su texto), Reliquia mística (revivir a todo el equipo con un ritual) y Bilias especiales.

### Holoken que se gana poco a poco (tienda con dinero del juego)
- El Holoken **ya no empieza con todo su potencial**: al principio solo lanza y aturde.
- Cada **poder del Holoken** (Fuego, Hielo, Chispa…) se desbloquea en la tienda. Sin comprarlo, ese tipo no imbuye el Holoken aunque esté en el equipo.
- Mejoras permanentes del Holoken: daño, alcance, recarga, golpes por lanzamiento y aturdimiento.
- **Habilidades de Trey** (compradas): por ejemplo, elegir el poder activo a mano, doble lanzamiento y modo bilia. Lanzar desde la Holotabla sería una mejora extra marcada como adaptación, porque en el original no se puede.

### Skills
- Opción **auto-aprender skills** (Opciones › Juego): activada, los Animon aprenden y equipan solos sus mejores skills al subir de nivel (como ahora). Desactivada, al aprender una skill nueva aparece una ventana para elegir qué skill reemplazar (como la **Memopiedra** original), y se pueden recuperar skills olvidadas.

### Resto de objetos del original
- **Bilias especiales** (Bilia +, EX, veloz, de experiencia, de fabricación, perdida y las de atributo Felicis, Sereum, Horrens, Mestus y Furor): mejoran la captura según su texto.
- **Piritas** (una por tipo): mejoran las skills de ese tipo, como equipables o mejoras de partida.
- **Objetos de entrenamiento** (Pelaje grueso, Magiamuleto, Compi balancín): suben las estadísticas del Animon que los usa.
- **Gemas y materiales** (Anivita, Rubí, Esmeralda, Cuarzo, Metal…) e **ingredientes**: botín para vender por dinero, y base para la cocina y la fabricación de la 1.x.

## Pendiente del juego original (y dónde entra)
Inventario de lo que trae el cliente de LumenTale y todavía no está en el survivor. Datos revisados: `ItemData`, `FormData`, `LumenData` (298 Lumen), `SquadronData`, `CampData` (8 campamentos), `GameCardData` (163 cartas), `CraftingProjectData` (164 proyectos), `FurnitureData` (872 muebles), `AchievementData`, `BossData`, tutoriales y pantallas de carga.

### Objetos y Trey
| Sistema original | Cómo entra en el survivor | Versión |
|---|---|---|
| **Holotabla** | Botón temporal de velocidad. Como en el original, mientras Trey va en la tabla no puede lanzar el Holoken (una mejora comprada podrá cambiarlo, marcada como adaptación) | 0.9 |
| **Modos del Holoken** (modo bilia / modo Animon) | Modo Animon = aturdir (ya está); modo bilia = lanzar una Bilia a un enemigo aturdido para intentar capturarlo a mano | 0.9 |
| Memopiedras (y memopiedras vacías) | Enseñar skills que no se aprenden por nivel y recuperar olvidadas; con la opción auto-aprender | 0.9 |
| Codificador de EXP | Botón temporal: más experiencia (hecho en 0.9); repartir EXP a los Animon de reserva llega con las cajas del Aniespacio | 0.9 / 0.11 |
| Reliquia mística (ritual) | Revivir a todo el equipo en partida (hecho en 0.9); ritual de fusión (sacrificar hasta 3 Animon y heredar lo mejor) en el menú | 0.9 / 1.x |
| Flauta mística | Su uso original es de historia; entra con los eventos | 0.19 |
| Bilias especiales | +, EX, veloz y de experiencia en el modo bilia (hecho en 0.9); perdida y de atributo con los Animon perdidos y los atributos; escaneo con el escáner; fabricación con la fabricación | 0.9 → 1.x |
| Piritas (una por tipo) | Potencian las skills de su tipo | 0.9 |
| Objetos de entrenamiento (Pelaje grueso, Magiamuleto, Compi balancín) | Suben características del Animon | 0.9 |
| Gemas, materiales e ingredientes | Botín vendible y materia prima de cocina y fabricación | 0.9 |
| Gestionar características (entrenamiento de stats) | Pantalla de equipo entre partidas para subir características con materiales | 1.x |
| Afecto del Animon (`BaseAffection`) | Sube al pelear juntos; da bonos y desbloquea la Sincronía | 1.0 |
| **Sincronía** (una vez por combate, potencia características y rasgo) | Botón especial una vez por partida o por jefe, con el icono `Icona_Syncro` | 1.0 |
| DGL (Dispositivo de Gestión Lumen) y escáner | Menú del juego con el estilo del DGL; escanear enemigos para ver sus datos | 1.0 |

### Animon
| Sistema original | Cómo entra en el survivor | Versión |
|---|---|---|
| **Atributos** (Felicis, Mestus, Furor, Horrens, Sereum) | Cada Animon tiene su atributo; bonos por equipo equilibrado | 0.10 |
| Rasgos de atributo (Furor, Horrens, Sereum, Felicis, Mestus) | Rasgo activable con su logro original ("Usa el rasgo X 20 veces") | 0.10 |
| **Formas alternativas** (`FormData`: formas Furor/Horrens/Mestus/Sereum/Felicis, Nebulosas azul/violeta/verde, Patrulla, Burn Out, Forma controlada, Esencia variable, fases de jefe) | Variantes y cambios de forma en combate | 0.10 |
| Tipos ocultos (`PossibleHiddenTypes`) | Segundo tipo oculto raro al capturar | 0.10 |
| **Animon evanescentes** | Enemigos especiales que aparecen y desaparecen; logros "Primer encuentro" y "El Lumen definitivo" | 0.10 |
| **Animon perdidos** (`LostPalette`, `LostMenuArtReference`) | Variante rara con su paleta y arte original; Bilia perdida | 0.10 |
| Animon especiales (Anizord, Gongbog, Chromaura, Natmiss) | Apariciones raras con su logro original | 0.10 |
| Rasgos de jefe (Desenvaine, Cambio de fase, Encarnación, Espíritu flamígero, Legado, Mejora) | Jefes con fases | 0.10 |
| Botín de cada Animon (`ItemDropInfos`) | Cada especie suelta sus materiales originales | 0.10 |
| Aniespacio (cajas) | Reserva de Animon entre partidas: elegir equipo inicial y guardar capturas | 0.11 ✅ |
| Animon que siguen a Trey (`CanFollow`) y emociones | Ya siguen; se añaden los emotes originales | 1.0 |
| Gritos (`Cry`) | Audio de cada Animon | 0.12 ✅ |

### Mundo y combate
| Sistema original | Cómo entra en el survivor | Versión |
|---|---|---|
| Ciclo día/noche y Animon que solo salen a ciertas horas | Cambia los spawns de cada mapa | 0.11 ✅ |
| **Clima original**: lluvia (Agua más fuerte, skills baratas cuestan más), ceniza (Fuego explota), niebla (menos precisión; Hielo, Digital y Virus más fuertes, Aura más débil), tormenta de arena (Aura daña a todos, Roca más fuerte) | Climas por mapa con esos mismos efectos | 0.11 ✅ |
| Manipular Anivis y obstáculos del mapa (bombas frutales, ventiladores de aura, candados ancestrales, plataformas de teletransporte, cristales de anivita) | Interactuables en los mapas que se activan con los poderes del Holoken (cristales, bombas y ventiladores hechos; candados y teletransportes con los eventos) | 0.11 ✅ / 0.14 (modelos originales) / 0.19 (candados y teletransportes con los eventos) |
| Fuentes (descanso y creación) | Punto de descanso en el mapa: curar (hecho); cocinar llega con la Cocina | 0.11 ✅ / 1.x |
| Mapa de Talea (`UIMap`, puntos de interés) | Selección de mapa con el mapa original | 0.11 ✅ |
| **Lumen rivales** (`LumenData`, 298 Lumen con sus equipos) | Lumen enemigos que aparecen con sus Animon | 0.17 ✅ |
| **Campamentos Lumen**, escuadrones, capitanes y vicecapitanes | Desafíos de conquista con beneficios temporales y tiendas | 0.17 ✅ (beneficios temporales y tiendas: 0.19) |
| Misiones y tareas (88 misiones originales) | Objetivos opcionales en las partidas y en el modo historia | 0.17 ✅ (6 del capítulo 1; resto con cada capítulo) |
| Clubs Lumen y tiendas (`ProductDatabase`), casa hortera | Tienda dentro del mapa y tienda especial | 0.19 |
| Torneo (Ciudad Voltar) | Modo desafío por rondas | 1.x |
| Minijuegos (entrenamiento Lumen de Voltar, minijuego de Costa Linda) | Minijuegos opcionales con recompensas | 1.x |

### Colección y otros
| Sistema original | Cómo entra en el survivor | Versión |
|---|---|---|
| Cocina (ingredientes → 112 recetas originales) y Experimentar | Crear recetas con los ingredientes del botín | 1.x |
| Fabricación (164 proyectos originales) | Crear objetos con materiales | 1.x |
| Reciclaje | Convertir sobras en recompensas | 1.x |
| Cartas holográficas y sobres (163 cartas, cartas de poder) | Colección con bonos | 1.x |
| Aniespacio (decoración con 872 muebles) | Base decorable | 2.0 |
| **Animaciones de skills** (`SkillAnimations`, prefabs de partículas) | Cada skill con su animación original al impactar (169 efectos, 498/543 skills) | 0.13 ✅ |
| Sonidos de skills, Holoken, interfaz y ambientes (bancos Wwise `SFX`, `ANIMON_MOVES`) | Tal cual el original | 0.12 ✅ |
| Vegetación del mapa (detalles del `Terrain`, `TreeVertexSpawner`) | Hierba, flores, trigo y árboles originales en su sitio | 0.14 ✅ |
| Fuentes con su modelo original (`Fontanelle di Recupero` centro/norte/sur) | Sustituyen al icono actual | 0.14 ✅ |
| Partículas originales del clima (lluvia, nieve, ceniza, arena, granizo, niebla) | Sustituyen a las partículas actuales | 0.14 ✅ |
| **Dificultad de cada mapa y progresión dentro del mapa** | Estrellas por mapa (0.11.1); niveles ★→★★★★★ que se desbloquean al ganar y 3 sectores que se abren con el tiempo (0.14) | 0.11.1 ✅ / 0.14 ✅ |
| Recuerdos de Trey (flashbacks) | Modo historia | 1.0 – 1.9 |
| Música original | Banda sonora del cliente, tal cual (capas de zona día/noche, combate, jefes, eventos, título) | 0.12 ✅ |
| Otros idiomas del cliente | Textos originales en más idiomas | 1.x |
| Los 104 logros originales | Se van sumando según entra cada sistema | 0.9 → 2.0 |

## 0.5 en detalle: IA táctica por rol
Los Animon dejan de ir todos pegados a Trey. Cada rol tiene su comportamiento, y todas las distancias se configuran en `balance.json`:
- **Atacantes:** salen a cazar al enemigo más cercano dentro de un radio de caza alrededor de Trey. Las skills de contacto (`IsContact` original) se usan cuerpo a cuerpo y las demás a distancia, cada una a su alcance ideal.
- **Especialistas:** buscan grupos y élites para aplicarles sus debilitamientos originales, y luego se reposicionan.
- **Tanques:** uno se queda como escolta de Trey, interponiéndose entre él y la horda más cercana. Los demás van a por élites y jefes para atraerlos con Atracción.
- **Sanadores:** se quedan cerca de Trey y van hacia el aliado herido para curarlo.
- **Correa:** nadie se aleja de Trey más de lo configurado. Si Trey se aleja, si tienen poca vida o si no hay enemigos, vuelven a la formación.
- **Junto a Trey solo los necesarios:** el escolta y los sanadores. El resto pelea en su zona.
- Separación entre Animon para que no se encimen.

## 0.6 en detalle: interfaz original
Recursos encontrados en el cliente: `team17_battle_scene_textures`, `game_ui_assets/prefabs` (23 ventanas) y los iconos de `game_ui_assets`.
- **Iconos de tipo** (Fuego, Planta, Agua, Hielo, Chispa, Aura, Chakra, Roca, Virus, Digital, Demonio, Ancestral, Anómalo), **esencias** (`EmoTypes`) y **categoría** (Físico / Especial / Estado) en el HUD, la pausa, la captura y la Animonpedia.
- **Barras originales:** `HPBar_Color`, `SmallHealthbar`, `LargeHealthbar`, `DataBox_Hp`, `HUD_Standard_Bar` y `BossBar_Gradient`.
- **Avisos originales:** `SkillNotification` (skill usada), `EffectivenessRing` (eficaz o resistido), `StatUp` / `StatDown` y `StatusOverlay`.
- **Marcos y ventanas:** `DataBox`, `InspectWindow`, `SkillInfo` y las páginas de Animon, bolsa, sistema y mapa.
- **Escena de evolución original** (`evolutionscene`) y animación de captura con Holoken (`Holoken_*`, `holokenpoweranimation`).
- **Fuentes del juego:** SairaCondensed y LumenTypesAlpha (glifos de tipos).
- El editor de HUD sigue funcionando con las piezas nuevas.

## Tomado de Ragnarok Survivor (y dónde entra)
| Función de RO Survivor | Versión |
|---|---|
| Actualizador con parches, huella nativa y vuelta atrás | 0.3 |
| Opciones con pestañas y editor de HUD con perfiles y preajustes | 0.3 |
| Logros, desbloqueos en cadena y bestiario con bonos (→ Animonpedia) | 0.8 |
| Mejoras permanentes con moneda (Kafra → tienda de Lumen) | 0.8 |
| Comportamientos de monstruos (manadas, ladrones, los que huyen, invocadores) | 0.10 |
| Segador (enemigo imparable al pasarse del tiempo) | 0.10 |
| Hora del día, clima y elemento por mapa | 0.11 ✅ |
| Minimapa y flecha guía | 0.11 ✅ |
| Guardado con ranuras, respaldo y exportar/importar | 0.11 ✅ |
| Guardar y salir a mitad de partida | 0.11 ✅ |
| Tutorial inicial | 0.17 ✅ |
| Simulador de balance con bot (`_test/bal.gd` → `tools/simular`) | ya existe; se formaliza en 0.4 |

Monturas: en LumenTale la "montura" es la **Holotabla** original, que entra en la 0.9 como botón temporal de velocidad.

No se toman: casino, temporadas ni modo clásico MMO, porque no encajan con LumenTale.

## Estructura de una partida (configurable)
- 0–5 min: supervivencia inicial.
- 5–10 min: más enemigos y aparición de élites.
- 10 min: primer jefe.
- 10–20 min: más densidad y segundo jefe en el minuto 20.
- 20–30 min: oleadas avanzadas y jefe final en el minuto 30.

## Meta final: historia original jugable dentro del Survivor
Al terminar todos los capítulos y mapas, integrar el **modo historia completo** en el propio juego:
- Los mapas se juegan **en el orden obligatorio de la historia original**, capítulo por capítulo, sin saltos.
- Cada mapa trae sus **cinemáticas y diálogos originales** en el punto exacto de la historia (antes, durante y después de cada combate o jefe).
- La partida survivor es el combate de cada nodo; el avance, las escenas y los desbloqueos siguen la historia.
- El modo libre sigue aparte, sin cinemáticas, para jugar cualquier mapa suelto.
- Requisitos: capítulos 5 en adelante (Paradine, Speranova, Voltar, Altipetra), todos sus mapas y Animon, y revisión de la secuencia contra el juego original.
