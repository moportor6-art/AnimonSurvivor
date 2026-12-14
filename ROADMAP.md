# Roadmap de Animon Survivor

Fangame sin fines de lucro de *LumenTale: Memories of Trey*. Es un survivor (Vampire Survivors + Brotato + Halls of Torment) con identidad propia: Trey es el Tamer y los Animon pelean solos.

## Reglas de desarrollo
- Inspeccionar antes de modificar, conservar lo que funciona y no reconstruir desde cero.
- Implementar una versión a la vez y probarla antes de seguir.
- Todos los parámetros van en `data/balance.json`; los datos van separados del código.
- Usar recursos originales de LumenTale; si falta una animación, usar una alternativa compatible y documentarla.
- La caída de un Animon nunca termina la partida. Solo hay derrota cuando muere Trey.
- Cada mapa dura 30 minutos (configurable) y se juega en una zona concreta del mapa original.

## Versiones

| Versión | Contenido | Estado |
|---|---|---|
| 0.1 | Prototipo jugable: Trey, seguimiento, enemigos, skills reales como armas, tipos, Bilias, evoluciones, mejoras, hordas y jefes | ✅ |
| 0.2 | Arquitectura modular, `balance.json`, pooling, grid espacial, élites, barra de jefe, partida de 30 min | ✅ |
| 0.3 | Vida individual de cada Animon, incapacitación y reanimación, roles (atacante, tanque, sanador, especialista), formación | ⏳ siguiente |
| 0.4 | Efectos de estado, críticos, skills de apoyo (poder 0), sinergias elementales | |
| 0.5 | Objetos y consumibles de LumenTale (auto-heal, Dispel, Repel, comida), cofres, HUD de objetos | |
| 0.6 | Progresión y builds: mejoras por categoría, quirks originales, evolución de skills por datos | |
| 0.7 | Arquetipos de enemigos (rápido, resistente, curandero, a distancia, explosivo, invocador), élites con habilidades, jefes con fases (`BossData`) | |
| 0.8 | Pipeline de mapas: hornear zonas 3D a 2D con colisiones, primeros 3 mapas con sus `SpawnMaps` originales, guardado | |
| 0.9 | Motor de eventos: intérprete de los grafos originales (diálogos, mugshots, fundidos, movimientos, ramas, variables, quests) | |
| 1.0 | Capítulo 1 completo con historia y cinemáticas, audio (música y gritos), HUD final, versión estable | |
| 1.1 – 1.9 | Un capítulo por región: Magnolia, Borgo Iride, Costa Linda, Mirasilva, Arsilia, Altipetra, Memorenia, Paradine, Speranova, Volteria | |
| 2.0 | Historia completa, modo libre con todos los mapas, Animonpedia y logros | |

## Estructura de una partida (configurable)
- 0–5 min: supervivencia inicial.
- 5–10 min: más enemigos y aparición de élites.
- 10 min: primer jefe.
- 10–20 min: más densidad y segundo jefe en el minuto 20.
- 20–30 min: oleadas avanzadas y jefe final en el minuto 30.
