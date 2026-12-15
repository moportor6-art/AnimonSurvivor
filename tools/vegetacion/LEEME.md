# Vegetación, props y clima originales (0.14)

- `veg.py <prefab de zona> <mapa.json> <salida>`: recorre la zona original y saca
  - **hierba, flores y trigo** de los detalles de cada `Terrain` (prototipos con su textura, densidad y cobertura por parche de 50×50 muestras), dentro del recorte jugable;
  - **árboles** del componente `TreeVertexSpawner` (malla de árbol instanciada en los vértices de una malla guía, con su material);
  - mallas de hierba `BillboardGrass` y posiciones de objetos con nombre de fuente, cristal Anivis, etc.
- `compilar_veg.py`: pre-renderiza los árboles (pino, palmera) con `tools/fx/render3d` en vista lateral, tiñe la hierba gris con el color del suelo horneado (como el shader original) y escribe `assets/mapas/<zona>/vegetacion.json` + `veg/`.
- `props.py`: pre-renderiza las **Fontanelle di Recupero** (centro, norte, sur) y los props del Holoken (bomba frutal, ventilador de Aura) a `assets/props/`.
- `../hornear/rehornear.py`: vuelve a hornear solo el suelo de una zona (los shaders triplanares tiñen la hierba en gris con `_Grass_Color`, que antes salía blanca).
