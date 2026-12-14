# Changelog de Animon Survivor

## 0.2 — Arquitectura y fundación técnica

### Funcionalidades
- El juego se dividió en sistemas independientes conectados por señales; el gameplay de la 0.1 se conserva.
- Todos los parámetros (vida, daño, tiempos, probabilidades, XP, spawn, mejoras) están en `data/balance.json`.
- Pooling de enemigos, proyectiles, gemas/objetos y efectos.
- Grid espacial compartido para targeting, colisiones y separación de enemigos.
- **Enemigos élite** desde el minuto 5: aura dorada, barra propia, más PV y daño, y mejor botín (gemas, cura y probabilidad alta de Bilia).
- **Barra de jefe** en el HUD con nombre y nivel.
- Partida de **30 minutos** con jefes en los minutos 10, 20 y 30; el del minuto 30 es el jefe final.
- Las ventanas (nivel, captura, pausa y fin) van en cola: ya no se pisan si ocurren a la vez.

### Archivos
| Sistema | Archivo |
|---|---|
| GameManager (raíz de composición) | `scripts/game.gd` |
| Config (autoload) | `scripts/core/config.gd` + `data/balance.json` |
| Datos de Animon (autoload) | `scripts/core/data.gd` |
| RunManager | `scripts/core/run_manager.gd` |
| Pool / Grid espacial | `scripts/core/pool.gd`, `scripts/core/spatial_grid.gd` |
| TamerController | `scripts/player/tamer.gd`, `scripts/player/joystick.gd` |
| AnimonBase / CompanionManager | `scripts/animon/companion.gd`, `scripts/animon/companion_manager.gd` |
| EnemyBase / EnemySpawner / WaveDirector | `scripts/enemies/enemy.gd`, `enemy_spawner.gd`, `wave_director.gd` |
| CombatManager (daño) / ProjectileSystem | `scripts/combat/combat_manager.gd`, `projectile_system.gd`, `projectile.gd` |
| ExperienceSystem / UpgradeSystem | `scripts/progression/experience_system.gd`, `upgrade_system.gd` |
| LootSystem / CaptureSystem | `scripts/progression/loot_system.gd`, `pickup.gd`, `capture_system.gd` |
| FxSystem | `scripts/fx/fx_system.gd`, `scripts/fx/efecto.gd` |
| HUD / UIManager | `scripts/ui/hud.gd`, `ui_manager.gd`, `ui_kit.gd`, `menu.gd` |

### Sistemas reutilizados de la 0.1
Movimiento de Trey, seguimiento, skills como armas, tipos y debilidades, captura con compasión, evoluciones con herencia de skills, mejoras, hordas, menú y HUD.

### Pruebas realizadas
- Prueba integral automática (`_test/smoke.gd`, 15 comprobaciones): aparición, muertes, XP, pool de proyectiles, equipo lleno y reemplazo, élite, reutilización del pool de enemigos, los 3 jefes, barra de jefe, victoria, reintento y derrota. **15/15 correctas.**
- Prueba de estrés con 500 enemigos y 6 Animon con Ráfaga x3: unos 2 ms de lógica por frame en el servidor de pruebas.
- Simulación de partida con bot (sin invulnerabilidad, mejoras al azar): primero el juego era demasiado fácil (equipo nivel 59 contra enemigos nivel 13). Con el balance final hay presión real: el bot llegó a nivel 19 con 2557 derrotados y cayó en el minuto 11:32, tras el primer jefe.
- Cambios de balance por la simulación: nivel máximo de los Animon según el tiempo de partida (más bonus por entrenar), aparición limitada por segundo, más vida de los enemigos por nivel y curva de XP más dura.

### Limitaciones conocidas
- La mayoría de los Animon no tiene idle de frente en sus hojas de overworld; se usa el primer frame de caminata.
- Los Animon todavía no tienen vida propia (llega en la 0.3).
- No hay audio (pendiente de convertir Wwise).

## 0.1 — Prototipo jugable
- Trey, 48 especies / 37 líneas con sprites de overworld, skills reales, tipos, Bilias, evoluciones, mejoras, hordas y 3 jefes.
