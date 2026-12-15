# Animaciones originales de skills (0.13)

1. `skillfx_extract.py`: por cada skill de `SkillData` sigue `SkillAnimationAsset` (GUID de Addressables) hasta su prefab `Assets/Animation/SkillAnimations/<Tipo>/<Skill>.prefab`, carga sus dependencias con UnityPy y recorre la jerarquía: por cada `ParticleSystem` activo guarda posición, duración, retardo, vida, velocidad, tamaño, rotación, color inicial, emisión (tasa y ráfagas), forma, color y tamaño a lo largo de la vida, hoja de animación (UV), fuerzas, modo de render y su material (textura, mezcla aditiva, tinte). Saca las texturas a tamaño completo.
2. `compilar_fx.py`: lo pasa a `data/skill_fx.json` para Godot. Comprime el tiempo a ~1,4 s (el survivor lanza muchas skills), ordena los emisores por importancia (máx. 10 por efecto, 28 partículas por emisor), centra las posiciones, crea el degradado de color (color inicial × tinte × color a lo largo de la vida), convierte texturas sin alfa a alfa por luminancia, reasigna el atlas HCFX a su rejilla 8×8 y elige un efecto de respaldo por tipo.
3. En juego, `scripts/fx/skill_fx.gd` arma cada efecto como `CPUParticles2D` (plantilla por efecto e instancias recicladas).

## 0.13.1
- La extracción lee la **línea de tiempo** (`PlayableDirector` → `TimelineAsset`): pistas de activación con sus objetos enlazados (cuándo se enciende cada parte), animaciones del objetivo (momentos de impacto), impulsos de cámara (`VFXImpactImpulseClip`), post-proceso (destellos) y cambios de FOV.
- Cada emisor va a la fase **lanzamiento** (antes del primer impacto) o **impacto**, con su tiempo real comprimido (0,7 s y 1,4 s).
- **Mallas 3D** (`ParticleSystemRenderer` en modo malla y `MeshRenderer`): se exportan a OBJ y `render3d/render.gd` las pinta en Godot con su textura (o la celda de su hoja) en vista 3/4 → sprite PNG.
- **Estelas** (`TrailModule`): partículas alargadas en su dirección con el ancho y color de la estela original.
- **VFX Graph**: se aproxima con sus texturas en una ráfaga.
- Las capas oscuras de contraste se suavizan para el fondo del survivor.
