# Animaciones originales de skills (0.13)

1. `skillfx_extract.py`: por cada skill de `SkillData` sigue `SkillAnimationAsset` (GUID de Addressables) hasta su prefab `Assets/Animation/SkillAnimations/<Tipo>/<Skill>.prefab`, carga sus dependencias con UnityPy y recorre la jerarquía: por cada `ParticleSystem` activo guarda posición, duración, retardo, vida, velocidad, tamaño, rotación, color inicial, emisión (tasa y ráfagas), forma, color y tamaño a lo largo de la vida, hoja de animación (UV), fuerzas, modo de render y su material (textura, mezcla aditiva, tinte). Saca las texturas a tamaño completo.
2. `compilar_fx.py`: lo pasa a `data/skill_fx.json` para Godot. Comprime el tiempo a ~1,4 s (el survivor lanza muchas skills), ordena los emisores por importancia (máx. 10 por efecto, 28 partículas por emisor), centra las posiciones, crea el degradado de color (color inicial × tinte × color a lo largo de la vida), convierte texturas sin alfa a alfa por luminancia, reasigna el atlas HCFX a su rejilla 8×8 y elige un efecto de respaldo por tipo.
3. En juego, `scripts/fx/skill_fx.gd` arma cada efecto como `CPUParticles2D` (plantilla por efecto e instancias recicladas).

Limitaciones: las mallas 3D, rastros (`Trail`), efectos de VFX Graph y la animación de cámara de los `.playable` no se convierten; los emisores se aplanan a vista cenital.
