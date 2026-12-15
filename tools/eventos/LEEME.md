# Eventos (0.15 – 0.19)

- `compilar_eventos.py` / `compilar_lumen.py`: grafos de eventos, historia, Lumen rivales y campamentos (0.15–0.17).
- `compilar_mapa.py` (0.19): tiendas (`ShopAction` de cada región), beneficios de campamento (`CampData`), titulares y fotos de «La gaceta Lumen» y sprites del candado y el teletransporte → `data/eventos_mapa.json` y `assets/eventos/`.

Extracción del cliente (IL2CPP) con UnityPy y su generador de árboles de tipos (`pip install UnityPy TypeTreeGeneratorAPI`):
```python
from UnityPy.helpers.TypeTreeGenerator import TypeTreeGenerator
gen = TypeTreeGenerator("2022.3.62f2")
gen.load_il2cpp(open("GameAssembly.dll","rb").read(), open("..._Data/il2cpp_data/Metadata/global-metadata.dat","rb").read())
env = UnityPy.load(B + "Script_monoscripts.bundle", B + "databases_assets_all.bundle"); env.typetree_generator = gen
```
- Bases de datos (`ItemData`, `CampData`…): `databases_assets_all.bundle` → `extract/db/<Clase>.json`.
- Acciones de los grafos: `events_assets_*.bundle`, MonoBehaviour cuya clase es `ShopAction`, `DisplayNewspaperArticleAction`… → `extract/acciones.json`.
- Textos en español: `localization-assets-shared_assets_all.bundle` (claves) + `localization-string-tables-español…` → `extract/loc/es.json`.
- Modelos: malla y textura con UnityPy y render con `tools/fx/render3d/render.gd`.
