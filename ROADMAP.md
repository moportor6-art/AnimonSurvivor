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
| **0.9** | **Objetos activos, Holotabla y progresión del Holoken** (detalle abajo): **Holotabla** original (patinete que levita) como botón temporal de velocidad con sus animaciones `Holoboard*` en 8 direcciones; resto de objetos clave y de entrenamiento del original; **Holoken que se mejora con dinero del juego** (no empieza con todo su potencial); opción **auto-aprender skills** o elegir a mano con la Memopiedra | ⏳ siguiente |
| 0.10 | Enemigos: arquetipos (rápido, resistente, curandero, a distancia con sus skills, explosivo, invocador). **Comportamientos**: manadas, ladrones que roban gemas y huyen, los que huyen heridos, pasivos. Élites con habilidades, jefes con fases (`BossData`) y sus rasgos de jefe (Desenvaine, Cambio de fase, Encarnación, Espíritu flamígero, Legado, Mejora). **Animon evanescentes** y **Animon perdidos** (variante rara con su paleta `LostPalette` y la Bilia perdida). **Segador**: enemigo imparable si pasas del tiempo del mapa | |
| 0.11 | Mapas originales: horneado de zonas 3D a 2D con colisiones, 3 mapas con sus `SpawnMaps`. **Ciclo día/noche y clima** del original (afectan spawns y evoluciones `EvolveByNight/Day/Weather`). Minimapa con flecha guía al jefe. **Guardado** con varias ranuras, respaldo automático y exportar/importar. Desbloqueo de mapas por logros | |
| 0.12 | Motor de eventos: intérprete de los grafos originales (diálogos, mugshots, fundidos, movimientos, ramas, variables, quests). **Tutorial** con escenas originales. **Campamentos Lumen** con capitanes y vicecapitanes (`SquadronData`) como desafíos | |
| 1.0 | Capítulo 1 completo con historia y cinemáticas. Audio (música, gritos de Animon, sonidos de skills). Soporte de mando. HUD final. Versión estable | |
| 1.1 – 1.9 | Un capítulo por región: Magnolia, Borgo Iride, Costa Linda, Mirasilva, Arsilia, Altipetra, Memorenia, Paradine, Speranova, Volteria | |
| 2.0 | Historia completa, modo libre con todos los mapas, Animonpedia completa y todos los logros | |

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
- **Habilidades de Trey** (compradas): por ejemplo, elegir el poder activo a mano, doble lanzamiento o lanzar mientras va en la Holotabla.

### Skills
- Opción **auto-aprender skills** (Opciones › Juego): activada, los Animon aprenden y equipan solos sus mejores skills al subir de nivel (como ahora). Desactivada, al aprender una skill nueva aparece una ventana para elegir qué skill reemplazar (como la **Memopiedra** original), y se pueden recuperar skills olvidadas.

### Resto de objetos del original
- **Bilias especiales** (Bilia +, EX, veloz, de experiencia, de fabricación, perdida y las de atributo Felicis, Sereum, Horrens, Mestus y Furor): mejoran la captura según su texto.
- **Piritas** (una por tipo): mejoran las skills de ese tipo, como equipables o mejoras de partida.
- **Objetos de entrenamiento** (Pelaje grueso, Magiamuleto, Compi balancín): suben las estadísticas del Animon que los usa.
- **Gemas y materiales** (Anivita, Rubí, Esmeralda, Cuarzo, Metal…) e **ingredientes**: botín para vender por dinero, y base para la cocina y la fabricación de la 1.x.

## Pendiente del juego original (y dónde entra)
| Sistema original | Versión |
|---|---|
| Holotabla, objetos clave activos, Memopiedra, Bilias especiales, Piritas, objetos de entrenamiento | 0.9 |
| Atributos de Animon (Felicis, Sereum, Horrens, Mestus, Furor) y sus rasgos de atributo | 0.10 |
| Animon evanescentes y Animon perdidos (variantes raras) | 0.10 |
| Rasgos de jefe (Desenvaine, Cambio de fase, Encarnación, Espíritu flamígero, Legado, Mejora) | 0.10 |
| Ciclo día/noche, clima y evoluciones por hora y clima | 0.11 |
| Campamentos Lumen, capitanes y vicecapitanes | 0.12 |
| Sincronía (golpe especial Trey + Animon con el icono `Icona_Syncro`) | 1.0 |
| Cocina (ingredientes → recetas) y fabricación de objetos | 1.x |
| Cartas holográficas y sobres (colección con las cartas originales) | 1.x |
| Ritual con la Reliquia mística (fusión / revivir) | 1.x |
| Aniespacio (decorar con muebles originales) | 2.0 |
| Escáner (DGL) para ver datos del enemigo | 1.0 |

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
| Hora del día, clima y elemento por mapa | 0.11 |
| Minimapa y flecha guía | 0.11 |
| Guardado con ranuras, respaldo y exportar/importar | 0.11 |
| Guardar y salir a mitad de partida | 0.11 |
| Tutorial inicial | 0.12 |
| Simulador de balance con bot (`_test/bal.gd` → `tools/simular`) | ya existe; se formaliza en 0.4 |

Monturas: en LumenTale la "montura" es la **Holotabla** original, que entra en la 0.9 como botón temporal de velocidad.

No se toman: casino, temporadas ni modo clásico MMO, porque no encajan con LumenTale.

## Estructura de una partida (configurable)
- 0–5 min: supervivencia inicial.
- 5–10 min: más enemigos y aparición de élites.
- 10 min: primer jefe.
- 10–20 min: más densidad y segundo jefe en el minuto 20.
- 20–30 min: oleadas avanzadas y jefe final en el minuto 30.
