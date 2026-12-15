# Audio original (0.12)

El audio de LumenTale está en bancos **Wwise** (`StreamingAssets/Audio/GeneratedSoundBanks/Windows/`): `BGM_SoundBank`, `SFX_SoundBank`, `ANIMON_CRY_SoundBank`, `ANIMON_MOVES_SoundBank`, `MASTER_SoundBank`, `Init` y 328 `.wem` en `Media/`.

1. **wwiser** (github.com/bnnm/wwiser) lee los bancos con sus nombres (`*.txt`, `SoundbanksInfo.xml`, `Wwise_IDs.h`) y genera un `.txtp` por evento y combinación de estados/interruptores (`Play_Music (BGM=In_Area_04) [AmbTimeOfDay=Night]`…), con las capas, aleatorios, volúmenes y bucles del proyecto Wwise:
   `python3 wwiser.py -d none -g -go txtp -gw Media/ Init.bnk BGM_SoundBank.bnk MASTER_SoundBank.bnk SFX_SoundBank.bnk ANIMON_CRY_SoundBank.bnk ANIMON_MOVES_SoundBank.bnk`
2. **vgmstream** (github.com/vgmstream/vgmstream, `vgmstream-cli`) reproduce cada `.txtp` (Vorbis de Wwise) a `.wav`, con el punto de bucle original.
3. `render_audio.py` elige los eventos que usa el juego, los pasa a `.ogg` (ffmpeg/libvorbis) y escribe `render.json`; de ahí sale `data/audio.json` (archivo, inicio del bucle, ganancia para igualar volúmenes sin saturar, y el mapeo: gritos por especie, sonido de cada skill por el guid de `SkillData`, eventos del juego → sonido).

Música por zona: el original mezcla capas por zona y por hora (`AmbTimeOfDay`): Zona 05 = `In_Area_04`, Zona 14 = `In_Area_14` (+ ambiente de costa `In_Area_13`), Zona 18 = `In_Area_18`, Campo = `In_Area_01`.
