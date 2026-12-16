# Changelog de Animon Survivor

## 1.14
- Opción nueva en Opciones > Gráficos: **Calidad de los mapas de ciudad** (Normal / Alta). Alta usa un horneado a 16 px/unidad de Speranova, Voltar, Arsilia y Memorenia (Normal: 12). El mapa queda 1,33x más grande y más nítido; se aplica al empezar partida.
- Versiones HD en `assets/mapas_hd/<id>/` (suelo 3D, colisión, vegetación, inicio recalculados). Mapas sin versión HD no cambian.
- Herramienta `tools/hornear/rebake_res.sh <id> <ppu>`.
- Prueba `tools/pruebas/calidad_mapas_prueba.gd` (18 comprobaciones).

## 1.13 — Cinemáticas al entrar a cada nivel (llega como parche)
- **La historia se reproduce al entrar a su nivel**: si eliges en el mapa de Talea un mapa cuya escena de la historia está pendiente, se ofrece «Ver la historia de este nivel», «Saltar a la partida» (juego libre sin tocar la historia) o «Cancelar». Las escenas se reproducen en el orden original; dentro de ellas sigue «Saltar escena», y los combates se juegan como partida survivor en el mapa.
- Cada escena pertenece a un mapa (el de su fondo; las de interiores van al mapa principal de la ciudad). Al acabar las escenas de ese mapa la historia avisa en qué mapa continúa («La historia continúa en …») y vuelve al mapa de Talea.
- El botón «Historia» del menú y del mapa de Talea sigue la historia seguida de siempre.
- Prueba nueva `nivel_historia_prueba.gd` (9 comprobaciones).
- Prueba nueva `historia_completa_prueba.gd`: recorre los 10 capítulos (230 escenas) por el flujo real, con 81 combates jugados como partida cada uno en el mapa de su ciudad (≈10 min con las escenas saltadas).

## 1.12 — Historia integrada en el Survivor + rocas del 3D (llega como parche)
- **Historia dentro del Survivor**: el mapa de Talea trae el botón «Historia: Cap. N Ciudad (progreso)», marca con ★ la ciudad del capítulo actual y cada ficha de mapa dice a qué capítulo pertenece. La historia abre los mapas de cada ciudad al llegar a su capítulo (en orden: Pueblo Iris → Magnolia → … → Memorenia); el requisito de desbloqueo también acepta la vía clásica de sobrevivir minutos. Los combates ya se jugaban como partidas survivor en el mapa de su ciudad y las cinemáticas usan ese mapa como fondo.
- **Rocas y montañas del 3D**: el shader original SG_EnviTriplanar (montañas de Memorenia, rocas de Altipetra) salía blanco; ahora se reconstruye con sus texturas y colores. Mapas re-horneados en 3D: Memorenia, Altipetra exterior e interior.
- Prueba nueva `historia_mapas_prueba.gd` (11 comprobaciones).

## 1.11 — Capítulo 10: Memorenia (llega como parche)
- **Capítulo 10 (Memorenia)**: 16 escenas originales en orden (templo, teatro, puerto, isla, Katamos, fuente de Anivis, Eman, partido Lumen, Mars), con 5 combates como partidas survivor (Katamos y Primalong como jefes, sustituto Majetsune).
- **Mapa nuevo: Memorenia · Exterior** (isla con la ciudad, trigales, jardines y el templo; 3D y vegetación originales) con 4 misiones. El mar se bloquea.
- Con este capítulo ya están las 10 ciudades de la historia principal en modo historia.

## 1.10 — Capítulo 9: Arsilia (llega como parche)
- **Capítulo 9 (Arsilia)**: 37 escenas originales en orden (persecución de Ban, museo, Perpetuum, archivo, prisión, tribunal, partido Lumen), con 8 combates como partidas survivor (Knequital como jefe).
- **Mapa nuevo: Arsilia · Exterior** (ciudad a ambos lados del río con su puente, 3D y vegetación originales) con 4 misiones. El río es agua con shader y se bloquea.
- **Corrección**: en 1.9 el mar de Altipetra se marcó caminable por error (invertí el valor de `colision.png`); ahora se bloquea. Puntos de inicio de Speranova, Voltar, Altipetra y Arsilia recalculados sobre la zona caminable principal.

## 1.9 — Capítulo 8: Altipetra (llega como parche)
- **Capítulo 8 (Altipetra)**: 16 escenas originales en orden (Lacuna, ciudad interior, rito, Morsiver, partido Lumen, final), con 7 combates como partidas survivor (Morsiver como jefe).
- **2 mapas nuevos**: Altipetra · Ciudad exterior (montaña con nieve, 3D y vegetación) y Altipetra · Ciudad interior (pasarelas de la cueva). 8 misiones. El mar se bloquea (no se camina sobre agua).
- Las escenas usan la captura del mapa correspondiente como fondo. Puntos de inicio de Speranova y Altipetra ajustados a zona caminable.

## 1.8 — Capítulo 7: Voltar (llega como parche)
- **Capítulo 7 (Voltar)**: 20 escenas originales en orden (noria, concurso de popularidad, sistema de seguridad, Blumester, generador, partido Lumen, final), con 6 combates como partidas survivor.
- **Mapa nuevo: Voltar · Parque de atracciones** (plaza de la estrella, atracciones, 3D y vegetación originales) con 4 misiones. Sus escenas usan su captura como fondo.
- Los interiores (generador, sistema de seguridad) se saltan con la cinemática.

## 1.7 — Capítulo 6: Speranova (llega como parche)
- **Capítulo 6 (Speranova)**: 22 escenas originales en orden (llegada, Pepper, laboratorio secreto, sala de servidores, catedral, Kines, partido Lumen, Zero), con 9 combates como partidas survivor (incl. Arct-Rex, Kines y Kentaress como jefes, sustitutos por especie).
- **Mapa nuevo: Speranova · Exterior** (ciudad blanca semicircular con sus hipervías, 3D y vegetación holográfica originales) con 4 misiones. Sus escenas usan su captura como fondo.
- Hornero: los materiales de grafo sin textura (hipervías, degradados) salen con su color en vez de blanco.
- Los interiores de Speranova (catedral, laboratorio, salas) se saltan con la cinemática.

## 1.6.1 — Zonas exteriores de Paradine (llega como parche)
- **3 mapas nuevos**: Zona agrícola, Zona industrial y Zona residencial de Paradine (plataformas flotantes con 3D y vegetación original), en cadena tras la Zona central. 12 misiones nuevas.
- Las escenas de rescate del capítulo 5 usan el fondo de su zona.
- Se deja fuera la Zona comercial (es un interior).

## 1.6 — Capítulo 5: Paradine y mapa de Talea ordenado (llega como parche)
- **Capítulo 5 (Paradine)**: 17 escenas originales en orden (llegada, recorridos, club, partido 1, cuartel, rescates, Corazón del Edén, partido 2), con sus 7 combates como partidas survivor. Sin Animon nuevos que crear.
- **Mapa nuevo: Paradine · Zona central** (ciudad circular subterránea, 3D, vegetación y suelo original) con 4 misiones. El mundo se juega en él y sus escenas usan su captura como fondo.
- **Mapa de Talea ordenado**: un solo pin por lugar y en su sitio real del mapa (Magnolia, Costa Linda, Mirasilva, Paradine). Al elegir un lugar salen botones con sus mapas. Se acabaron los pines y etiquetas amontonados.
- Exportador: ignora los rayos de luz (`GodRays`), que salían como rombos blancos.
- Sigue pendiente: otras zonas de Paradine (agrícola, residencial, industrial, comercial), capítulos 6 en adelante, interiores (solo con cinemática).

## 1.5 — Cinemáticas en sus lugares reales (llega como parche)
- Los fondos de las escenas de historia ya no son imágenes genéricas: son **capturas de los mapas horneados** del lugar donde ocurre cada escena (ciudad de Magnolia, Club, Estadio, AARI, Paseo marítimo y barco de Costa Linda, Club, Gruta Carmesí, Jardín del árbol, Castillo de Baza, Club de Mirasilva).
- Herramienta nueva `tools/historia/fondo_mapa.gd` para regenerarlas (sin HUD, sin jugador ni enemigos).
- Exportador: sustituye el cubo integrado de Unity que faltaba en los archivos; lista los materiales omitidos.
- Cuartel de Magnolia: investigado, sigue sin hornear (franjas de suelo sin identificar).
- Siguen con fondo genérico: casas, laboratorio, grutas de Mirasilva y cuarteles.

## 1.4.1 — Agua original de Mirasilva (llega como parche)
- Agua animada (ondas, destellos, espuma) en los **canales y cascadas del Jardín del árbol**, marcada con la geometría de agua original y no por color.
- Herramienta nueva `tools/hornear/agua_original.py`. Magnolia y Costa Linda no la usan: sus fuentes ya son objetos animados y el mar queda fuera del mapa.

## 1.4 — Fidelidad de los exteriores (llega como parche)
- **Suelo original en las ciudades**: las zonas que salían blancas eran el `Terrain` original, que el exportador omitía. Ahora se hornea con su pasto verde y su roca. Re-horneados: Magnolia (4 mapas), Costa Linda Paseo marítimo y Jardín del árbol de Mirasilva.
- Zona transitable recalculada desde el punto de inicio (antes podía elegir un parque suelto): calles y plazas conectadas.
- Vista 3D, oclusión y vegetación (hierba, flores, árboles) regeneradas sobre el suelo nuevo; el pasto se tiñe del color real.
- Punto de inicio de cada mapa conservado.
- Sigue pendiente: agua animada, cuartel de Magnolia y Costa Linda, casas por dentro, grutas de Mirasilva como combate propio.

## 1.3.2 — Afinado de los mapas existentes (llega como parche)
- **Vista 3D en todos los interiores** de Magnolia (club, estadio, AARI), Costa Linda (barco, club, Gruta Carmesí) y Mirasilva (gruta, castillo, club, pisos 1 y 2): muebles, columnas y barandillas con relieve. Ya no queda ningún mapa sin 3D.
- **5 mapas nuevos de Magnolia**: AARI Piso 1, Piso 3, Piso 4 y Piso 5, y el **Exterior del AARI** (plaza con jardines). El AARI se recorre por pisos, en cadena. La planta baja pasa a llamarse «AARI · Planta baja».
- 20 misiones nuevas (4 por mapa nuevo).
- Probado y descartado: el relleno automático de las zonas blancas de Magnolia (deja manchas verde oscuro que no pegan); se dejan como estaban.
- Sigue pendiente: vegetación y agua animadas en las ciudades, cuartel de Magnolia y de Costa Linda, casas por dentro y las grutas de Mirasilva como combate propio.

## 1.3.1 — Mirasilva ampliada (llega como parche)
- **Vista 3D** del Jardín del árbol (la ciudad de Mirasilva): cubierta de madera, tejados y árboles de lado.
- **2 mapas nuevos**: Castillo de Baza · Piso 1 y Piso 2 (rotondas del castillo), en cadena tras la planta baja.
- 8 misiones nuevas (4 por mapa).
- Las misiones propias de cada mapa de Mirasilva (6 mapas, 24 misiones) sustituyen a las secundarias originales, que dependen de hablar con personajes.
- Limitaciones: sin vista 3D en los interiores; los pisos del castillo son muy parecidos a la planta baja.

## 1.3 — Capítulo 4: Mirasilva (llega como parche)
- **Capítulo 4 completo**: 14 escenas originales (`MS_Main_*`): llegada a la ciudad del árbol, Baza, las dos grutas, Mango, Arbor, rescate de Nada, combates contra Rezza, Mango y Baza (Dualine), el partido y el después.
- Al terminar Costa Linda, el juego ofrece seguir con el capítulo 4.
- **4 mapas nuevos** de Mirasilva, horneados de los originales: **Jardín del árbol** (la ciudad construida en un árbol gigante: cubierta, jardín y terrenos al pie), **Gruta del Milagro**, **Castillo de Baza** (rotonda; ahí se juega el combate de Baza) y **Club Lumen**. Se desbloquean en cadena tras el Paseo marítimo de Costa Linda.
- 14 **Animon nuevos** para los combates de Costa Linda y Mirasilva (Boobat, Ogiemask, Mollupom, Flowende, Mushwick, Yakora, Melotica, Firtrich, Pinouflage, Brickle, Veveso, Trinkoral, Encantyss…). Deniuli no se pudo generar (sin hoja de sprites).
- 16 misiones nuevas (4 por mapa), tienda y rivales Lumen de Mirasilva, logro «Bajo la copa de Mirasilva».
- Prueba nueva: `tools/pruebas/mirasilva_prueba.gd`.
- Limitaciones: sin vista 3D en Mirasilva; el árbol tiene muchos niveles y solo se juega el piso principal; las grutas se recorren solo en la historia (sin combate propio).

## 1.2.1 — Costa Linda ampliada (llega como parche)
- **Vista 3D** del Paseo marítimo (fachadas, tejados y palmeras de lado).
- **3 mapas nuevos**, horneados de los originales: **Barco de Blumester** (cubierta del barco; ahí se juega el combate del jefe en la escena 6b), **Club Lumen de Costa Linda** y **Gruta Carmesí** (cueva con lago central y anillo de roca). Se desbloquean en cadena tras el Paseo marítimo.
- **13 misiones nuevas** de Costa Linda (capturas, derrotados, nivel, jefe o supervivencia según el mapa) y logro «Campeón de la costa» (25 Lumen rivales).
- Los interiores no tienen clima ni día/noche.
- Limitaciones: el cuartel Lumen no se pudo hornear (la malla original es solo un tejado) y el mapa del combate de Nipo es un acantilado sin interés, así que ese combate se juega en el Paseo marítimo; sin vista 3D en los tres mapas nuevos.

## 1.2 — Capítulo 3: Costa Linda (llega como parche)
- **Capítulo 3 completo**: 21 escenas originales (`CL_Main_*`) con diálogos, cinemáticas, música y retratos: llegada a la ciudad, Nipo, el atardecer, el caos en la ciudad, el barco, el jefe Blumester, la mañana, el partido y el después.
- Al terminar Magnolia, el juego ofrece seguir con el capítulo 3 (antes decía «continuará»). El menú muestra «Cap. 3 Costa Linda».
- **Mapa nuevo «Costa Linda · Paseo marítimo»**, horneado del original: plazas, paseos y casas del casco urbano. Se desbloquea tras el distrito comercial de Magnolia. Tienda, campamento y rivales Lumen de Costa Linda (Iena).
- Los combates del capítulo (4 salvajes, Blumester, rivales del torneo y Nipo) se juegan como partidas survivor en ese mapa.
- Logro «Brisa de Costa Linda» (completar el capítulo 3).
- Prueba nueva: `tools/pruebas/costalinda_prueba.gd`.
- Limitaciones: el minijuego del escondite y el combate de Lumen de la escena 3.3 se saltan en el recorrido automático; interiores y puerto sin mapa propio (usan el fondo genérico); sin vista 3D en Costa Linda.

## 1.1.6 — Misiones y logro de Magnolia (llega como parche)
- **28 misiones nuevas**: 4 por cada uno de los 7 mapas de Magnolia (capturas, derrotados, nivel de Lumen y jefes), con recompensa creciente.
- **Logro «Bienvenido a Magnolia»**: completa el capítulo 2 de la historia.
- Las misiones secundarias originales (basadas en hablar con NPC) no se portan tal cual: se sustituyen por misiones de partida al estilo survivor.
- Con esto se cierra la región de Magnolia.

## 1.1.5 — Club Lumen, Estadio Lumen y Mazmorra AARI (llega como parche)
- **3 mapas nuevos de Magnolia**, horneados de los originales: **Club Lumen** (sala con alfombra central), **Estadio Lumen** (plataforma de arena con puentes en cruz sobre el vacío) y **Mazmorra AARI** (pasillos de laboratorio). Se desbloquean en cadena tras el distrito comercial (5 min en cada uno).
- Todos con tienda y campamento de Magnolia, rivales Lumen de la región y dificultad creciente.
- Interiores: sin clima ni ciclo día/noche, sin vegetación.
- Nueva herramienta `tools/hornear/empaquetar.py` (salida de `zona.py` → teselas, minimapa y JSON).
- Limitaciones: sin vista 3D en estos tres; en el estadio solo es transitable la plataforma central y los puentes; de la mazmorra solo el piso planta baja.
### Pendiente de Magnolia
- Misiones secundarias y logros (las originales dependen de hablar con personajes; hay que adaptarlas al estilo survivor).

## 1.1.4 — Vista 3D de los 4 mapas de Magnolia (llega como parche)
- **Vista 3D inclinada** en la plaza, la periferia, el barrio rústico y el distrito comercial, como en el resto de mapas: se ven las fachadas de los edificios, tejados, farolas y los bordes del lago de lado. Se activa con la opción «Mapas en 3D» (por defecto sí); en 2D siguen igual.
- Cada mapa lleva su malla de alturas y su mapa de oclusión (lo que está delante tapa a Trey).
- Nueva herramienta `tools/hornear/ensamblar_3d.py` (teselas 3D + alturas + bloque `vista3d`).
- Limitaciones: sin agua animada ni vegetación instanciada; en las zonas sin suelo se ve el fondo blanco del horneado.
### Pendiente de Magnolia
- Zona AARI y estadio (interiores y pisos), Club Lumen, misiones secundarias y logros de la región (las originales dependen de hablar con personajes y de objetos; hay que adaptarlas al estilo survivor).

## 1.1.3 — Barrio rústico y distrito comercial de Magnolia (llega como parche)
- **Dos mapas más de Magnolia**: **barrio rústico** (calles de ladrillo y patios) y **distrito comercial** (calle pentagonal alrededor del lago, con puentes y la plaza central). Se desbloquean en cadena: periferia → rústico → comercial (5 min en cada uno). Nivel de enemigos +5. Con ellos Magnolia tiene **4 mapas jugables**.
- Arreglo del horneado: `zona.py` acepta `ALTO_MIN` para ignorar muros que quedan bajo el suelo (cuencas del lago y cimientos). Antes bloqueaban casi todo el distrito comercial (1 % transitable); ahora es el 28 %.
- Limitaciones: igual que los demás mapas de Magnolia (2D, sin vegetación instanciada ni agua; parterres blancos). El distrito comercial es sobre todo calle y puentes (el lago no se pisa); en el rústico los interiores de los edificios grandes quedan cerrados.
### Pendiente de Magnolia
- Vista 3D, zona AARI y estadio (interiores y pisos), Club Lumen, misiones secundarias y logros de la región.

## 1.1.2 — Barrio periférico de Magnolia y Lumen de la región (llega como parche)
- **Segundo mapa de Magnolia: barrio periférico** (`Magnolia_Periferia_Map`): calles, plaza de la fuente, pista de arena, casas y estanques, horneado del cliente con sus colisiones. Se desbloquea tras 5 minutos en la plaza de Magnolia. Nivel de enemigos +4.
- **Lumen de la región**: en los mapas de Magnolia aparecen los **Lumen rivales de Magnolia** (equipos originales, ahora con más Animon propios: 155 puestos cubiertos, antes 121) y el **campamento del escuadrón Magnolia**. La tienda de la capital y el beneficio del campamento ya funcionaban en estos mapas.
- Los mapas pueden declarar `lumen_region` y `lumen_camp` en `data/mapas.json`.
- Limitaciones: igual que la plaza (2D, sin vegetación instanciada ni agua; parterres blancos).
### Pendiente de Magnolia
- Zona comercial (lago) y barrio rústico: se horneó el suelo pero el cálculo de zonas transitables sale casi todo bloqueado (1 % y 21 %); hay que ajustar las colisiones. Vista 3D, zona AARI y estadio, Club Lumen, misiones secundarias y logros.

## 1.1.1 — Plaza de Magnolia jugable (llega como parche)
- **Primer mapa de Magnolia**: la plaza central (`Magnolia_Piazza_Map`) horneada del cliente original (fuente, jardín circular, calles, edificios y puentes, con sus colisiones). Mide 256×256 unidades; el suelo se ve completo y se puede jugar. **Los 19 combates del capítulo 2 se juegan aquí** (antes usaban la plaza de Pueblo Iris).
- Mapa nuevo en la selección de zonas: **Magnolia** (se desbloquea tras 5 minutos en la Zona 05). Sus enemigos son los Animon de Magnolia (Venomera, Konbian, Inkrow, Luxecko, Nefandle, Anizord…). Nivel de enemigos +3.
- Limitaciones de este mapa: sin vista 3D inclinada (se ve en 2D), sin vegetación instanciada ni agua; los parterres de flores salen blancos.
- Tutorial AARI: el original no tiene texto en español, así que no se muestra. No hay más tutoriales pendientes en el capítulo 2.
### Pendiente de Magnolia (1.1.2)
- Vista 3D de la plaza y más zonas (comercial, periferia, rústico, AARI), Lumen regionales y campamentos, Club Lumen y tienda de la capital, misiones secundarias y logros.

## 1.1 — Capítulo 2: Magnolia (llega como parche)

### Historia
- **Capítulo 2 (Magnolia)** tras el capítulo 1: **35 escenas** originales (`MG_Main_*`: llegada a la ciudad, Ander, Club Lumen, estadio, AARI, recuerdos de Trey, Ales, Eman, los 9 Lumen de AARI, Blanco, Kines, Marco…) con diálogos en español, retratos, música y sonidos del original.
- Al acabar el capítulo 1 el juego pasa solo al 2 (también si ya lo habías terminado en la 1.0). El botón del menú muestra «Historia: Capítulo N, nombre». «Desde el inicio» reinicia solo el capítulo actual.
- **21 combates**, jugados como partidas survivor: gruñidos del estadio y de AARI, Ander, Eman, los 9 Lumen de AARI (Rezza, Berta, Iena, Liza, Vela, Cinque, Timo, Pepper, Noemi), Kines, Blanco (dos veces) y los jefes **Eterjian** y **Majetsune**. Cada Lumen rival sale como jefe con su equipo original de escolta.
### Animon de Magnolia
- **29 especies nuevas** (Venomera, Volcabeko, Armansient, Konbian, Dracumar, Skeletape, Babalure, Inkrow, Natmiss, Nanafin, Zenicore, Luxecko, Nefandle, Silverus, Phumowl, Rainagon, Owaxle, Foiequack, Klawller, Therapix, Anizord, Papaco, Birchette, Scaraburst, Chromaura, Twinkler, Pinchop, Eterjian, Majetsune) con sprites, tipos, estadísticas y skills originales (las que ya existen en el juego). Las que no traen hoja de caminar se ensamblan con las piezas originales de su rig 2D (`tools/personajes/rig2d.py`), sin inventar animaciones.
- Solo aparecen en la historia (`solo_historia`).
### Nada
- **Manipular Anivis se lanza solo** cuando está listo y hay 3 o más enemigos cerca o un objeto del mapa que lo necesite. Se puede apagar en Opciones. El botón manual sigue.
### Arreglos
- **Holoken**: el hilo era casi invisible sobre el césped. Ahora tiene contorno oscuro, estela del color del poder, brillo e imágenes residuales del giro (más lento).
- **Plantas y flores alargadas**: la hierba y las flores se estrechaban (0,6 del ancho). Recuperan su proporción original (`balance.json > vegetacion > hierba_ancho`).
### Pruebas
- `tools/pruebas/magnolia_prueba.gd` (capítulo 2 completo con todos sus combates), `holoken_prueba.gd` y `anivis_auto_prueba.gd`.
### Pendiente de Magnolia (1.1.1)
- Zonas 3D de Magnolia (los combates usan la plaza de Pueblo Iris), Lumen regionales y campamentos, tienda de la capital, misiones secundarias y logros de la región; tutoriales AARI y de batalla.

## 1.0.1 — Menú de inicio rediseñado, editor de menú y botones de desarrollador (llega como parche)

### Menú de inicio rediseñado
- **Margen seguro** en los cuatro lados: nada toca ya el borde de la pantalla. Se respeta la zona segura del sistema (muesca, esquinas redondeadas, barras) y hay un margen mínimo de 22 px.
- **Logo en la esquina** (arriba a la izquierda) con el texto de versión al lado. En pantallas muy anchas (móviles 20:9) el menú se reparte solo en una **columna a la izquierda** (logo, texto y «Editar menú») para que las cartas ocupen todo el alto.
- **Cartas de los iniciales mucho más grandes**: el menú calcula en 2, 3 o 6 columnas la distribución que las deja más grandes y las centra. En 1280×720 pasan de ~160 a ~195 px de ancho de imagen y en móvil (2400×1080) a ~300 px.
- **Ficha del Animon, ¡A JUGAR!, Historia, Partidas guardadas, Tienda, Logros, Animonpedia, Opciones, Actualizar y Salir** a la derecha, más altos y sin apretarse.
- Si cambia el tamaño de la ventana o se gira el móvil, todo se recoloca.

### Editor de menú («Editar menú», arriba a la derecha)
- Cada pieza del menú (logo, texto, cartas, ficha, Jugar e Historia, Tienda y Opciones) se puede **mover arrastrando, cambiar de tamaño, atenuar y ocultar**. Cartas, Jugar y los botones de Tienda/Opciones nunca se ocultan, para poder jugar siempre.
- Perfil táctil y perfil PC, **preajustes** (Espejo, Compacto, Transparente), **3 diseños propios** (guardar/cargar), deshacer y restablecer pieza o todo. Mismo estilo que el editor de HUD.
- El diseño se guarda en las opciones (`menu`, `disenos_menu`).

### Botones de desarrollador
- **Se activan tocando 7 veces el texto de versión** del menú (otras 7 lo ocultan). Aparece el botón **DEV** arriba a la derecha y la pestaña «Desarrollador» en Opciones.
- **Todo desbloqueado**: interruptor que desbloquea todos los personajes (Trey, Ales, Nada, Julia, Max, Niki, Kapan, Blanco, Bash) y los 6 Animon iniciales sin misiones ni logros. Se puede quitar.
- **Borrar todo el avance** para empezar de 0: dinero, tienda, logros, personajes, misiones, desafíos, historia, afecto, Aniespacio y partidas guardadas. **No toca las opciones** (gráficos, sonido, controles, HUD y menú). Doble confirmación: aviso y luego **mantener pulsado 2,5 s** el botón rojo.

### Pruebas
- `tools/pruebas/menu_prueba.gd`: margen seguro (cálculo), menú en 5 tamaños de pantalla (todo dentro del margen, sin solapes, cartas ≥ 120 px), botones de desarrollador, 7 toques y editor de menú. 51 comprobaciones.

## 1.0 — Capítulo 1, HUD como el original, Nada, Afecto y Sincronía (llega como parche)

### HUD como el original
- **Selector de equipo** abajo a la derecha, como en LumenTale: el Animon elegido en el círculo grande, sus vecinos a los lados y el icono de su tipo debajo.
  - Igual que en el original, el **Animon elegido imbuye el Holoken con su tipo**.
  - **Q/E** cambian de Animon y **R** vuelve a alternar los poderes.
  - Con mando: **LB/RB** (con los botones L/R originales) y **R3**.
  - En táctil: tocar un lateral cambia de Animon y el centro alterna.
- **Rastreador de misiones** arriba a la izquierda, con los iconos originales: rombo naranja de la misión principal (combates de historia) y escudo turquesa de las secundarias (misiones del mapa), con su progreso en cápsula oscura.
- **Cartel con el nombre de la zona** al entrar («Z O N A  0 1» con su línea, abajo a la izquierda).
- Se ajustaron las posiciones de la bolsa y de las habilidades para dejar sitio al selector.
- Todo se puede mover, escalar u ocultar en el **editor de HUD**.
- Iconos originales sacados del cliente: `assets/ui/original/`.

### Nada, jugable
- **Nada**, la chica que acompaña a Trey, ya se puede elegir. Tiene sus **sprites originales** (andar, reposo y la **animación de su poder** en 4 direcciones), retrato y ficha.
  - Pasiva: +10 % de daño del equipo y +10 % de EXP.
  - Se desbloquea con 12 misiones.
- **Manipular Anivis**, su poder original: da forma al Anivis con cualquier poder elemental.
  - Activa los objetos del mapa de alrededor (cristales, bombas, ventiladores, candados ancestrales y teletransportes) sin necesitar el poder de su tipo.
  - Lanza una onda de Anivis que daña, empuja y aturde.
  - Recarga en 14 s. Configurable en `balance.json > activos > anivis`.
- Arreglo: en el original **Ales es un chico**. Su título pasa a «Explorador de Borgo Iride».

### Afecto y Sincronía
- **Afecto** (`BaseAffection` del original): cada especie gana afecto al pelear en tu equipo (por minuto jugado y por victoria) y sube de nivel, del 0 al 5. Cada nivel da +3 % de daño a ese Animon. Al terminar la partida se avisa de quién subió.
- **Sincronía**, con su icono y sonido originales:
  - Es un botón de habilidad que todos tienen. Se usa una vez por partida y se recarga con cada jefe derrotado.
  - Todo el equipo gana potencia ×1,3 (más según su afecto) durante 12 s y recupera un 25 % de vida.
- Configurable en `balance.json > afecto` y `> activos > sincronia`.

### Capítulo 1
- **La imagen de la historia** (`ShowPictureAction` de `MAIN_22`: el paisaje de Talea cuando Trey parte) ya se ve, con su fundido.
- **Misiones secundarias del capítulo** en la Zona 01, con los nombres y textos originales:
  - «Bribones de la basura»: los Smellwing que roban la basura de Pueblo Iris.
  - «Animon perdido»: nueva, se cumple derrotando o capturando un Animon perdido.

### Mando (cambios)
- LB/RB pasan al selector, como Q/E. **LT cura** y **RT revive**.

### Estabilidad
- Pruebas sin fallos:
  - `mando_prueba.gd`;
  - `jefes_economia_unidad.gd` (8/8);
  - `eventos_mapa_prueba.gd`;
  - Nada (habilidad y objetos);
  - Sincronía, recarga por jefe, selector y afecto.
- Bot en las 4 zonas sin errores de script.

### Pendiente (pasa a la 1.1)
- DGL, escáner y emociones de los Animon.
- APK y EXE completas: para que la APK nueva se instale encima de la actual hace falta la misma clave de firma. Mientras tanto, todo llega por parche.

## 0.20 — Soporte de mando, Iotamor y Pymant (llega como parche)

### Mando
- El **stick izquierdo** y la **cruceta** mueven a Trey y recorren los menús.
- **A** acepta, **B** vuelve, **Start** abre la pausa.
- En partida:
  - **A, X e Y**: las habilidades de Trey (Holotabla, Codificador de EXP, Moka de Ales…), en el orden del HUD.
  - **LB**: curar con la bolsa.
  - **RB**: revivir.
  - **Select**: uso automático de objetos.
- **Todos los menús** se manejan con el mando sin cambiar cada pantalla: al tocar el mando se enfoca el primer botón de la ventana abierta más reciente.
- Todo va por código (`scripts/core/mando.gd`, cargado desde Opciones) para que llegue por parche sin tocar `project.godot`. El táctil y el teclado siguen igual.

### Iotamor y Pymant con sus sprites originales
- Los dos jefes del capítulo 1 ya no los representa otro Animon. Tienen sus **sprites originales** (andar en 4 direcciones, 6 fotogramas) y su icono.
- También sus **tipos, características, índice de captura, debilidades y skills originales** (`FormData`):
  - Iotamor: Roca/Demonio.
  - Pymant: Anómalo/Chakra.
- Sus combates de historia (`MAIN_15_BR_IotamorBossBattle`, `MAIN_17_BID_BossPymant`) los usan con su música de jefe.
- No salen en las hordas normales (`solo_historia`), pero sí en la Animonpedia.
- Herramienta: `tools/personajes/jefes_historia.py`.

### Pruebas
- Nueva `tools/pruebas/mando_prueba.gd`, sin fallos. Comprueba que A y Start están en el mapa de entrada, el foco en el menú principal y en la pausa, el stick para mover a Trey y que Start abre la pausa.
- Iotamor y Pymant aparecen como jefes con su vida y sus skills, sin errores.
- `eventos_mapa_prueba.gd` en la Zona 18 sin fallos.

## 0.19 — Eventos en el mapa (llega como parche)

Datos sacados del cliente original: acciones `ShopAction` de los grafos de eventos, `CampData`, los modelos `SM_Potere_Holoken_Antico_Pedana` y `SM_Potere_Holoken_Anomalo_Teleport`, y los textos en español de la localización oficial. Herramienta: `tools/eventos/compilar_mapa.py`.

### Tienda Lumen
- En los minutos **3, 11, 19 y 26** aparece un **Lumen vendedor** cerca de Trey durante 2 minutos, con el letrero «Tienda». Al acercarte se abre la tienda.
- Vende **6 productos de la tienda original de la región de la zona**, a su **precio original** y pagando con el **dinero del juego**. La lista incluye consumibles, Bilias, comida, objetos de entrenamiento, equipables y piritas (los ingredientes y materiales no, porque en el survivor solo se venden).
  - Zona 01: Borgo Iride.
  - Zona 05: Magnolia.
  - Zona 18: Voltar.
  - Zona 14: Memorenia.
- A veces la casa invita: «Aquí tienes un regalito. ¡Invita la casa!».
- Textos y sonido de compra originales.

### Beneficio temporal del campamento
- Al conquistar el campamento de escuadrón llega su **beneficio original** (`CampData`), con su texto. Además aparece una tienda junto al campamento con regalo de la casa.
  - Zona 01: +10 % de EXP durante 30 min.
  - Zona 05: +20 % de Animon perdidos durante 30 min.
  - Zona 18: +15 % de EXP durante 30 min.
  - Zona 14: +20 % de daño durante 5 min.
- El resto de efectos originales también funcionan: captura, botín y dinero.

### Candados ancestrales y teletransportes
- **2 candados ancestrales** por mapa (pedestal original con sus 4 números). Cada golpe del Holoken con el **poder Ancestral** enciende un número, con los sonidos originales de acierto y fallo. Al cuarto se abre y deja un **cofre de élite**. Con otro poder, avisa de qué poder necesita.
- **Una pareja de teletransportes anómalos** lejos uno del otro. El **poder Anómalo** los enciende y, al pisar uno, Trey aparece en el otro.
- **Flauta mística:** al abrir un candado, a veces suena su melodía y duerme 6 s a los Animon de alrededor (los jefes no). En el original es un objeto de la historia: esto es una adaptación.

### «La gaceta Lumen»
- En el minuto 6 aparece el **periódico** en el suelo. Al recogerlo se lee un **titular original** (37) con una **foto original** de los periódicos del juego (53), y da algo de EXP.

### Minimapa
- Marcas de la tienda, los candados, los teletransportes (encendidos o no) y el periódico.

### Configuración
- Todo en `balance.json > eventos_mapa`: minutos de la tienda, objetos, precios, regalo, candados, golpes, Flauta, teletransportes, periódico.
- En `data/mapas.json`, cada zona dice qué tienda (`tienda`) y qué campamento (`campamento`) usa.

### Pruebas
- Nueva `tools/pruebas/eventos_mapa_prueba.gd`: partida real en las zonas 01, 05 y 14 sin fallos. Comprueba que la tienda se abre, que comprar cobra, que el beneficio se aplica y se retira, el candado (solo con el poder Ancestral) y su cofre, el teletransporte de ida, el periódico y las marcas.
- `jefes_economia_unidad.gd` 8/8 y bot de 7 min sin errores.

### Pendiente
- Las posiciones de candados y teletransportes son aleatorias, porque las de las zonas originales no se han extraído.
- La Flauta es una adaptación.
- Los candados y teletransportes necesitan los poderes Ancestral y Anómalo del Holoken (se compran en la tienda permanente), como en el original.

## 0.18.2 — Mapas en 3D, acabado (llega como parche)

Hecho comparando con 51 capturas del juego original (`docs/referencias_3d/`) y el cliente de LumenTale.

### Colores del original
- El suelo horneado salía **verde lima** y muy claro: ahora la hierba toma el **verde de cada zona** del original, con manchas suaves de luz y sombra, y el resto del suelo se oscurece un poco.
  - Zona 01, 05 y 18: verde de bosque.
  - Zona 14: verde ocre.
- Los colores de cada zona están en `data/mapas.json > suelo > verde`, y los comunes en `balance.json > suelo`.
- El turquesa de la Fortaleza Lumen no cambia.

### Agua animada
- Azul oscuro con **ondas que se mueven**, **cáusticas**, **destellos que parpadean** y **espuma blanca en la orilla** (una línea en el borde y otra que va y viene).
- Dónde hay agua lo dice `assets/mapas/<zona>/agua.png`, que sale del propio horneado con `tools/hornear/agua_mascara.py`. Los puentes y barandillas azules no cuentan como agua.

### Hierba y árboles
- **Arreglo:** la hierba, las flores y el trigo de cada zona (más de 30.000 matas en la Zona 01) **no se veían**: quedaban debajo de las teselas del suelo desde la 0.18. Ahora se ven.
- Las matas toman el verde de la zona, son más grandes y más densas, y se oscurecen hacia la base, como en el original.
- **Sombras suaves de los árboles** en el suelo, hacia arriba a la izquierda como en las capturas.
- Ajustes en `balance.json > vegetacion`: `densidad`, `escala_hierba`, `hierba_base`, `hierba_brillo` y `sombra_alfa`.

### Trey detrás de acantilados y mesetas
- Cuando un acantilado, una meseta o un muro que está **delante** lo tapa, Trey se ve en **silueta azul**. Los árboles ya se volvían transparentes.
- Sale de `oclusion.png`, calculado con las alturas de la zona (`tools/hornear/oclusion.py`). Le pasa a un 1 % del área de la Zona 01, a un 16 % de la Fortaleza (por sus muros) y a casi nada de las otras dos.

### Zonas recortadas
- La **Zona 18** tenía un 8 % de suelo transitable **en blanco** (bordes izquierdo y superior, fuera de la malla original) y un 1 % en negro. La Zona 14 también tenía un trozo pequeño.
- Ahora ese suelo tiene hierba de la propia zona, fundida con el borde, en las teselas 3D, en las 2D y en el minimapa (`tools/hornear/rellenar.py`).

### Minimapa
- Usa el mismo verde y el agua azul oscura que el mapa. Los iconos y las marcas no cambian.
- La etiqueta va en una **cápsula oscura** con el nombre de la zona, como en el original: «Zona 01 • Despejado · Día».

### Pruebas
- Nuevo `tools/pruebas/captura.gd`: captura de una partida en cualquier punto del mapa para comparar con las referencias (instrucciones en `tools/pruebas/LEEME.md`).
- Bot de partida en la Zona 18 sin errores.
- `jefes_economia_unidad.gd` 8/8.
- Capturas de las 4 zonas revisadas a mano.

### Compatibilidad y pendiente
- Todo esto solo se activa con **Gráficos › Mapas en 3D**. En 2D solo cambia que ahora se ve la hierba y las sombras de los árboles.
- Son tres texturas pequeñas por zona y shaders sencillos (GL Compatibility), sin pasadas a pantalla completa. Falta medir los FPS en un móvil real.
- No hecho:
  - el desenfoque de fondo de las capturas (la vista de maqueta), porque cuesta mucho en móvil;
  - los acantilados no tapan a los Animon ni a los enemigos, solo a Trey.

## 0.18.1 — Rebalanceo de economía y jefes (llega como parche)

### Medido antes del cambio (bot, partida de 30 min, perfil nuevo)
- Se ganaban **24.715** de dinero en una partida, y la tienda completa costaba **47.747**: con una partida de 30 min y otra de 10 se compraba todo.
- Casi la mitad salía de los **34.000 derrotados** (0,35 cada uno); el resto, de los logros, las misiones y el botín vendido.
- Jefes: el segundo caía en **10 s** y el final en **5,6 s**.

### Dinero
- **Por partida:** 0,03 por derrotado (antes 0,35), 3 por élite (10), 80 por jefe (60), 3 por captura (6), 10 por minuto (8) y 250 por victoria (150). El tiempo y los jefes pesan más que farmear.
- **Tope suave por partida:** a partir de 1.500, solo cuenta el 25 % de lo que pase (`meta.json > dinero > tope_suave / tope_exceso`).
- **Botín vendido:** factor 0,008 (antes 0,03).
- **Premios únicos más bajos:** logros 20/60/150/400 según rareza (antes 50/150/400/1000), misiones y premios de desafíos al 40 %, Lumen rivales al 15 % de su premio original (antes 50 %) y campamentos 120 (antes 350).
- **Multiplicadores:** Ahorro da +6 % por nivel (antes +10 %) y cada estrella extra del mapa +15 % (antes +25 %). Julia sigue con +25 %.
- **Tienda:** precios ×1,4 y cada nivel sube un 10 % más que antes respecto al anterior. Toda la tienda cuesta ahora **87.700**.
- **Resultado (bot):** la primera partida de 30 min da unos **4.500** (con los logros nuevos de esa partida) y una de 10 min unos **1.300**. Llenar la tienda lleva unas **20–30 partidas** de 30 min.

### Jefes y élites
- **Aguantan según tu equipo:** +4,5 % de vida del jefe por cada nivel medio del equipo por encima de 20 (élites +3 %). Un equipo flojo no lo nota.
- **Estrellas:** +20 % de vida del jefe por cada estrella extra (élites +15 %) y **defensa** de 5 % por estrella (élites 4 %), con un máximo de 50 % (élites 40 %).
- **Cada barra dura un mínimo:** un jefe normal dura al menos **20 s** repartidos entre sus fases y el final al menos **50 s**. El daño de más se pierde y **ninguna barra se salta de un golpe**, así que se ven todas las fases y sus ataques.
- **Jefe final:** ×1,5 de vida.
- **Resultado (bot con buen equipo):** segundo jefe unos 31 s (antes 10 s) y jefe final al menos 50 s (antes 5,6 s).
- Todo en `balance.json > jefe` y `> elite`: `pv_por_nivel_equipo`, `nivel_equipo_libre`, `pv_por_estrella`, `defensa`, `defensa_por_estrella`, `defensa_max`, `fase_min_seg`, `fase_min_seg_final` y `final_pv_mult`.

### Pruebas
- Nuevo **bot de partida** `tools/pruebas/bot_economia.gd`: juega solo, mide el dinero y cuánto dura cada jefe, y deja un resumen en JSON. Instrucciones en `tools/pruebas/LEEME.md`.
- Nueva prueba `tools/pruebas/jefes_economia_unidad.gd`: 8/8 (barras con duración mínima, sin saltar fases, defensa y tope de dinero).
- Ninguna de las dos va en `_test/` (que no se sube a GitHub), para que estén siempre en el repo.

### Pendiente
- El bot juega peor que una persona: si su equipo es flojo (nivel medio < 20 en el minuto 10), el primer jefe puede tardar varios minutos. Esto pasaba igual antes del cambio, porque a un equipo flojo no se le sube la vida del jefe.
- Falta probar a mano en el móvil cómo se sienten los jefes con un equipo real.

## 0.18 — Mapas en 3D, primera parte (llega como parche)

### Vista 3D (vista inclinada como LumenTale)
- Las **4 zonas** (01, 05, 14 y 18) se ven ahora **inclinadas, con relieve**: los **acantilados y sus paredes**, puentes con barandillas, escaleras, farolas, rocas, muros y torres de la Fortaleza se ven **de lado**, como en el original, en lugar de desde arriba.
- Se hornean desde la **malla 3D original** de cada zona con sus materiales (acantilados toon, caminos, bordes de hierba) y una **cámara cenital con cizalla**, así que el mapa encaja exactamente con las colisiones de siempre: no cambia por dónde se puede andar.
- **Agua nueva** azul con reflejos suaves (antes casi blanca).
- **Trey, el equipo, los enemigos, los árboles, la hierba, los objetos y los proyectiles suben y bajan con el terreno**: al cruzar un puente o subir a una meseta se dibujan a la altura del suelo (shader de altura con `alturas.png` de cada zona). La cámara también sube con Trey.
- Lo muy alto (la torre de la Fortaleza) se comprime para que no tape media pantalla.
- Opción **Gráficos › Mapas en 3D** (activada por defecto). Apagada, vuelven los mapas cenitales de antes.
- Herramienta `tools/hornear/hornear3d.gd` documentada en `tools/hornear/LEEME.md`.

### Ajuste
- Skills enemigas algo más suaves (menos abanicos de 5 balas y menos daño de las zonas): la 0.17.1 se pasaba de difícil a partir del minuto 4.

### Pruebas
- Nueva `_test/vista3d.gd` 13/13 (teselas y alturas de las 4 zonas, relieve, opción 2D, shader en el mundo, suelo fijo, balas por vértice). El resto sin fallos.

## 0.17.1 — Menús con scroll, sin temblor, Moka de Ales y skills enemigas (llega como parche)

### Menús
- **Todas las ventanas** (pausa, subir de nivel, capturas, skills, fin de partida…) ahora tienen el cuerpo **desplazable** y **nunca se salen de la pantalla**; los botones de abajo (Continuar, Opciones, Reintentar…) quedan **fijos y siempre visibles**.
- **Arrastre con el dedo en todos los menús**, también empezando encima de un botón, con inercia suave. Si arrastras, el botón no se pulsa. Los deslizadores siguen funcionando como antes.
- **Mapa de Talea (menú para empezar partida)**: la columna derecha ya no se corta; se desplaza y **¡A JUGAR!** / **Volver** quedan siempre abajo. Estrellas, botones y Aniespacio se reparten en varias filas si no caben.
- Barras de scroll visibles con el estilo de la interfaz.
- Nueva prueba `_test/menus.gd`: abre cada menú en 3 tamaños de pantalla (1280×720, móvil 2400×1080 y tableta 4:3) y comprueba que nada queda fuera; además prueba el arrastre.

### Temblor de pantalla
- Las sacudidas de las skills ya no se encadenan: **una como máximo cada 2,5 s**, más cortas y suaves (se apagan en vez de saltar en cada fotograma). Los destellos, uno cada 1,5 s.
- Nueva opción **Gráficos › Intensidad de las sacudidas de pantalla** (0 = ninguna).

### Ales y Moka
- **Ales tiene su habilidad original** (tutorial `ALES_TUTORIAL_2`): botón **Moka** en el HUD. Lanza a su robotito al grupo de Animon más denso; al aterrizar se enciende, **distrae a los Animon de alrededor** (van a por él y no tocan a Ales) durante 7 s, y Ales **pasa desapercibido** 1,5 s. Sprites originales de Moka (flotando y apagándose). Enfriamiento de 16 s. Todo en `balance.json > activos > moka`.

### Skills de los enemigos
- Cada Animon salvaje usa **hasta 3 de sus skills originales** a su nivel y las va **turnando** (antes solo una).
- La forma del ataque sale de la skill original: **contacto → embestida** con su animación al golpear; **área → zona marcada en el suelo** que estalla tras avisar; **físico → dardos**; **especial → orbes** en ráfaga o abanico según su poder; **especial con efecto → orbe que persigue**. Cada proyectil con su color de tipo y estela.
- Los Animon normales también lanzan alguna skill de vez en cuando (no solo los de a distancia), los élites usan su repertorio y los jefes alternan sus skills con los anillos.
- Configurable en `balance.json > skills_enemigas`.

### Pruebas
- Nuevas `menus.gd` 60/60, `moka.gd` 8/8 y `skills_enemigas.gd` 5/5. Smoke 118/118, mapas 57/57, colisiones 17/17, contratos 19/19, historia 9/9, Lumen 10/10, audio 11/11, animaciones 12/12.

## 0.17 — Historia y eventos originales (llega como parche)
Es la antigua 0.15: se publica como 0.17 porque el actualizador solo instala versiones mayores que la 0.16. Los mapas en 3D pasan a la 0.18.

### Modo Historia: capítulo 1
- Menú › **Historia: Capítulo 1** (con progreso) y **Desde el inicio**. Se guarda por dónde vas.
- **32 escenas originales** (`MAIN_0` … `NEW_Main_24`, con las ramas de la 12.5) y **780 líneas** de diálogo en español con **119 mugshots** originales.
- **Motor de eventos** que lee los grafos del juego: diálogos y opciones, fundidos, esperas, música, sonidos, sacudidas, variables, ramas, misiones, tutoriales, flashbacks y combates.
- **Cinemáticas**: el **documental de la intro** con sus paneles, **flashbacks**, el arranque de Trey y los fondos de Borgo Iride (normal y destruido), el bosque y el laboratorio.
- **5 combates de historia**: tutorial contra Lampecko, Smellwing de los barriles, Toxigall, **Iotamor** y **Pymant** (los dos últimos sin sprite 2D: los representa un Animon del mismo tipo y se avisa). Al ganar sigue la historia; al perder, reintentar o volver.
- **Tutoriales originales** (10) con sus imágenes y **misiones originales** del capítulo (6) con su recompensa.
- Caja de diálogo original con placa de nombre, texto claro con contorno, botones **Auto** y **Saltar escena**.

### Lumen
- **Lumen rivales** en las partidas normales (min 3, 7, 12, 18 y 24): aparecen con su sprite, te saludan con sus frases originales y sacan su **equipo** como élites. Al vencerlos dan dinero; si no, se retiran a los 90 s.
- **Campamentos de escuadrón** (`SquadronData`): uno por mapa, con logo, capitán y miembros, marcado con un **rombo naranja** en el minimapa. Al entrar, el capitán y su escuadrón te desafían con su as como jefe; premio de 350.
- Todo configurable en `balance.json > lumen`.

### Audio
- 31 temas de evento y batalla (Borgo Iride, Borgo Iride destruido, laboratorio de Kapan, batallas de tutorial, Iotamor, Pymant, Lumen, Niki…) y 28 sonidos de evento (explosión, puertas, glitch, Moka triste…).

### Logros nuevos
- Primer Lumen vencido, 10 Lumen, primer campamento, 5 campamentos y capítulo 1 completado.

### Arreglos
- Prueba de la niebla determinista (fallaba a veces por azar).

### Pruebas
- Nuevas `_test/historia.gd` 9/9 (32 escenas, tipos de nodo, recursos, documental, tutoriales, los 5 combates jugados, capítulo hasta el final, misiones) y `_test/lumen.gd` 10/10. Smoke 118/118, mapas 57/57, colisiones 17/17, contratos 19/19, audio 11/11, animaciones 12/12. Bot 7 min estable (~1,3 ms).

## 0.16 — Mapas a fondo: personajes, misiones y desafíos (llega como parche)

### Personajes jugables
- **8 personajes** con sus **sprites originales** del overworld (andar y reposo en 4 direcciones) y **retrato** sacado de su mugshot, que también sale en el HUD: Trey, **Ales, Max, Julia, Kapan, Niki, Bash y Blanco**.
- Cada uno tiene su **pasiva**: Ales +12 % velocidad y +30 % radio de recogida; Max +35 % PV y +25 % daño del Holoken (−8 % velocidad); Julia +25 % dinero y +10 % experiencia; Kapan +25 % experiencia y +15 % Bilias; Niki +15 % daño del equipo (−15 % PV); Bash +5 % velocidad y +50 % radio; Blanco +20 % daño y +10 % PV.
- Trey sigue siendo el único con las animaciones originales de lanzamiento del Holoken y de la Holotabla; los demás usan su andar/reposo (en la Holotabla flotan sobre la tabla).
- Se eligen en el mapa de Talea › **Personaje**. Se guarda la elección y va en la partida guardada.

### Misiones por mapa
- **20 misiones** (3–5 por zona) que se cumplen **dentro de una partida**: derrotar 40 Smellwing en la Zona 01, capturar 6 Animon en la 05, ganar en la 18, sobrevivir 10 min en la 14 con ★★★★, jefes, nivel de Lumen, evoluciones, superar un desafío…
- Pagan **dinero** y varias **desbloquean personajes** (Ales, Max, Julia, Niki, Bash; Kapan con 8 misiones y Blanco con 3 desafíos).
- Aviso en pantalla al cumplirlas, progreso en la **pausa** y resumen en la pantalla final. Mapa de Talea › **Misiones** muestra la lista de cada zona.

### Desafíos
- **Sin objetos**, **Monotipo** (solo capturas del tipo elemental del inicial y sin Aniespacio), **Contrarreloj** (500 derrotados en 8 min), **Horda infinita** (sin jefe final ni Segador; se supera aguantando 12 min y guarda récord), **Trey frágil** (40 % de vida) y **Sin Holoken**.
- Multiplicador de dinero (×1,2 a ×1,8) y **premio la primera vez** en cada zona. Se elige en Talea › **Desafío**.

### Logros nuevos
- Primer contrato, Lumen de confianza (10 misiones), Talea en orden (todas), Buena compañía (3 personajes), Todos a bordo, Me gusta difícil, Maestro de los desafíos, Marea imparable (20 min de horda).

### Mapas
- **Zona 01 ampliada ×4** (310 × 255 unidades en lugar de 166 × 110): ahora incluye el río completo con sus **islas y puentes del norte**, las rocas del este y las praderas del sur del mapa original. Antes, al cruzar los puentes el mapa se acababa. Suelo, colisiones, ~35 000 matas de hierba y flores y 607 pinos originales rehechos para el área nueva.
- La gota naranja de arriba del minimapa es la **brújula (norte)** del original; ahora lleva una **N** para no confundirla con la **flecha roja** que guía al jefe.
- La prueba de colisiones (0.14.1) ahora es una **auditoría de todos los mapas horneados**, así que cualquier mapa nuevo se revisa solo.

### Pruebas
- Nueva `_test/contratos.gd` 19/19 (datos, sprites, desbloqueos, pasivas, Max caminando con sus sprites, misión de los Smellwing que desbloquea a Ales, Sin objetos, Monotipo, Horda, Contrarreloj, logros). Colisiones 17/17, smoke 118/118, mapas 57/57, audio 11/11, animaciones 12/12. Capturas del mapa de Talea, personajes, misiones, desafíos y una partida con Ales.

### Pendiente
- Recompensas de piezas del Holoken, objetos y aspectos.
- Los personajes no-Trey no tienen animación propia de lanzar el Holoken (el original no la tiene).
- Motor de eventos y cinemáticas (0.15) en pausa; después, mapas en 3D.

## 0.14.1 — Sin muros invisibles y clima que se va (llega como parche)

### Mapas: puentes, escaleras y plazas
- Los **puentes** (y lo que había detrás), escaleras, plazas elevadas y playas tenían un **muro invisible**. Las colisiones se generaban cortando todo lo que no estuviera a la altura media del mapa y quedándose con una sola isla.
- Nueva rejilla (`tools/hornear/colision2.py`): se puede pasar de una celda a otra si el escalón no supera 1 unidad (rampas, escaleras y puentes sí; acantilados no). Los colliders del original que **no tienen nada visible encima** (muros invisibles) se ignoran.
- Zona transitable: Zona 01 55 % → **86 %**, Zona 05 34 % → **73 %**, Zona 14 27 % → **86 %**, Zona 18 56 % → **93 %**. Las islas del norte de la Zona 01, las mesetas y pasarelas de la 14 y la plaza de la 05 ya se recorren, y los sectores se abren sobre la rejilla nueva.

### Clima
- La niebla (y cualquier clima) empezaba al minuto 2–3 y **ya no se iba**. Ahora cada clima dura **50–90 s** y vuelve a despejarse **100–160 s** antes del siguiente (`balance.json > clima > duracion / pausa`).
- **Niebla mucho más tenue** (velo 0,2 → 0,08, nubes 0,13 → 0,05).
- Opciones › Gráficos › **Intensidad visual del clima** (0–100 %, por defecto 70 %). Los efectos en combate del clima no cambian.

### Pruebas
- Nueva `_test/colisiones.gd` 16/16: zona transitable mínima por mapa, **todo lo transitable alcanzable a pie desde el inicio**, último sector sin barreras, la niebla se va y es tenue. Smoke 118/118, mapas 57/57, audio 11/11, animaciones 12/12. Captura de Trey cruzando un puente de la Zona 01.

### Pendiente
- Vallas muy bajas (< 1 unidad) ahora se pueden cruzar.
- La 0.16 añadirá la auditoría a todos los mapas nuevos, misiones por mapa y desafíos.

## 0.14 — Recursos de mapa y clima originales, Zona 01 y progreso por mapa (llega como parche)

### Suelo corregido
- Las praderas salían **blancas**: el shader original tiñe la hierba (texturas en gris) con su `_Grass_Color`. Se reconstruyó ese teñido y se volvieron a hornear las zonas: ahora son verdes como en el juego (lo que parecía "nieve" en la Zona 18 era esto).

### Vegetación original
- **Hierba, flores y trigo** sacados de los detalles de cada `Terrain` original (texturas `T_Bush_Grass_*`, `T_Flowers_*`, `T_Grano_*`, cobertura real por parche), teñidos con el color del suelo como en el original y dibujados con MultiMesh (miles de matas sin coste): Zona 18 ~26 000, Zona 14 ~15 000.
- **Árboles** del `TreeVertexSpawner` original en sus posiciones reales: pinos (Zonas 01, 05, 14, 18) y palmeras (Zona 14), pre-renderizados desde su malla 3D. Se ordenan en profundidad con Trey, se vuelven **transparentes** cuando lo tapan y sus **troncos bloquean** el paso.
- Opciones › Gráficos › **Vegetación de los mapas**: Alta, Media, Baja (móviles) o Sin vegetación.

### Fuentes y obstáculos con sus modelos originales
- **Fontanelle di Recupero** originales (centro, norte y sur según la región de la zona) en lugar del icono.
- **Bomba frutal** (`SM_Potere_Holoken_Fuoco_FruitBomb`) y **ventilador de Aura** (`SM_Potere_Holoken_Aura_Ventola`) con sus modelos; **cristales de anivita** con su arte original. En la Zona 14 los cristales salen en las **posiciones de los 26 cristales Anivis** del mapa original.

### Clima con partículas originales
- Lluvia con `t_piercingRainDrop`, nieve, granizo y ceniza con `Snow4`, tormenta de arena y **niebla con nubes** (`T_ParticleCloud`) del juego.

### Nueva zona: Zona 01
- **Zona 01** (río y puentes del centro, la primera ruta) horneada del original con colisiones y su vegetación (68 pinos, ~4 500 matas), música del Área 01. Disponible desde el principio; la Zona 05 se desbloquea tras 5 minutos en la 01.
- Sus Animon son los primeros del pool (Soblin, Smellwing, Mimiral, Tamboad…): **no se encontró su `SpawnMap` original** en los datos extraídos.

### Progreso dentro de cada mapa
- **Niveles de dificultad ★ → ★★★★★** por mapa: al **ganar** en un nivel se desbloquea el siguiente. Cada estrella extra sube +3 niveles y +15 % de vida a los enemigos y +25 % de dinero. Se elige en el mapa de Talea.
- **Sectores:** cada zona se divide en 3 sectores por distancia a pie desde el inicio; el segundo se abre a los **4 min** y el resto a los **8 min**, con una barrera holográfica en el borde y aviso. Las apariciones salen en la parte abierta.
- Todo en `balance.json > progreso_mapa`. El nivel elegido y el sector se guardan en la partida.

### Pruebas
- Smoke 118/118, mapas 57/57 (sectores, vegetación, troncos, niveles), audio 11/11, animaciones 12/12. Bot de 7 minutos estable (~1,5 ms).

## 0.13.1 — Animaciones de skills completas (llega como parche)

- **Lanzamiento e impacto como en el original:** se leyó la línea de tiempo de cada animación (`.playable`): qué parte se enciende y cuándo, en qué momento golpea al objetivo y dónde están las sacudidas y destellos. Cada skill tiene ahora su **fase de lanzamiento** sobre el Animon (carga, aura, brillo) y su **fase de impacto** sobre el enemigo cuando llega el golpe, con sus tiempos reales comprimidos al ritmo survivor. 98 skills tienen lanzamiento propio.
- **Piezas 3D pre-renderizadas:** las 51 combinaciones de mallas originales (cortes, anillos, ondas, conos, rocas, troncos, copos de nieve, esferas…) se pintaron en Godot con su textura original en la vista del survivor y se usan como sprites (298 emisores). Sin coste 3D en el móvil.
- **Estelas** de rayos y rastros (50 emisores) como partículas alargadas en la dirección en que viajan, con el ancho y color de la estela original.
- **Cámara:** 345 eventos originales (impulsos, post-proceso, cambios de FOV) adaptados a **sacudida suave** y **destello breve**. Opciones › Gráficos › «Sacudidas y destellos de las skills» para desactivarlos; fuerza en `balance.json > skill_fx`.
- **VFX Graph** (ZettavoltBeam, etc.): aproximados con sus texturas originales.
- **Skills enemigas:** enemigos a distancia, élites y jefes muestran la animación original de su skill al disparar y al golpear.
- Cobertura: **533 de 543 skills** con su propia animación (antes 498); 182 animaciones.
- Las capas oscuras de contraste (pensadas para el fondo de batalla) se ven más suaves en el campo.
- Herramientas actualizadas en `tools/fx/` (extracción con línea de tiempo, pre-render de mallas `render3d/`).
- Pruebas: smoke 118/118, mapas 49/49, audio 11/11, animaciones 12/12.

## 0.13 — Animaciones originales de las skills (llega como parche)

- **169 animaciones originales** de LumenTale (`Assets/Animation/SkillAnimations/<Tipo>/<Skill>.prefab`, enlazadas desde `SkillData.SkillAnimationAsset`) convertidas de los sistemas de partículas de Unity a partículas 2D de Godot, con **sus 66 texturas originales** (chispas, rayos, ondas, grietas, burbujas, hojas, datos, el atlas HCFX…), sus hojas de animación, colores y degradados, tamaños y su curva, velocidades, ráfagas, retardos, giro, gravedad y mezcla aditiva.
- **498 de las 543 skills** usan su propia animación; el resto (skills internas o sin prefab) usa una animación original de su mismo tipo.
- Se juegan **en el impacto**: al alcanzar el proyectil al enemigo, en los golpes cuerpo a cuerpo y sobre el objetivo de las skills de apoyo (curas, mejoras, escudos), junto con el sonido original de la skill.
- Tiempo comprimido a ~1,4 s por efecto para el ritmo survivor; límite de efectos simultáneos y de frecuencia por Animon para que no tapen la pantalla.
- **Opciones › Gráficos › Animaciones de skills originales:** Alta, Media, Baja (móviles) o Sin animaciones. Ajustes en `balance.json > skill_fx` (escala, tamaño mín./máx., dispersión, velocidad, máximo simultáneo).
- Herramientas en `tools/fx/` (ver su `LEEME.md`).
- **Limitaciones:** las mallas 3D, rastros, efectos de VFX Graph y los movimientos de cámara de las animaciones originales no se convierten; todo se aplana a vista cenital.
- Pruebas: smoke 118/118, mapas 49/49, audio 11/11, animaciones 9/9. Bot de 7 minutos estable.

## 0.12 — Audio original de LumenTale (APK/EXE completas nuevas)

Música, ambientes, gritos y sonidos **tal cual el juego original**, sacados de sus bancos Wwise con sus nombres reales (con autorización del desarrollador y de Tiziano Bellu). Las mezclas por capas, los aleatorios y los bucles salen del propio proyecto Wwise (wwiser + vgmstream, ver `tools/audio/LEEME.md`).

### Música (20 temas)
- **Título** (`Play_TitleScreen`) en el menú y el mapa de Talea.
- **Música de cada zona de día y de noche**, la de su área original: Zona 05 → Área 04-05, Zona 14 → Área 14, Zona 18 → Área 18, Campo → Área 01. Cambia con un fundido cuando cae la noche o amanece.
- **Jefes:** tema de combate contra entrenador (Knequital), Capi Lumen (Blumester) y el encuentro de Morsiver; al pasar a la fase 2 suena el tema de fase 2 de los Tarots.
- **Segador:** tema de peligro (`Danger_Common`). **Victoria** y **derrota** con sus temas.
- Se igualó el volumen entre temas (el original los mezcla en el motor) sin pasar del pico de cada pista.

### Ambiente y clima (12)
- Capa de ambiente de cada zona (pájaros, viento, grillos, olas de la costa) y capa de clima original: lluvia, tormenta, nieve, granizo, lluvia de ceniza y tormenta de arena.
- Bucle de la **Holotabla** en marcha.

### Efectos
- **Gritos originales de las 48 especies** al capturarlas, evolucionar, levantarse y al aparecer el jefe.
- **Sonido original de cada skill** (`ANIMON_MOVES`): 534 de las 543 skills del juego lo tienen.
- **Holoken:** lanzamiento, golpe, y sonido de cada uno de los 13 poderes; inicio y éxito de captura.
- Interfaz original: botones, tienda, mejoras, subida de nivel, logros, mapa, guardado; objetos, cofres, cristales, explosiones, evolución, Animon debilitado, aparición del jefe.

### Opciones › Sonido
- Volumen **general, música, ambiente y clima, efectos y skills, gritos**.

### Actualizador
- El audio pesa ~63 MB, así que la 0.12 trae **APK/EXE completas nuevas** y pasa a ser la nueva base: desde aquí los parches se miden contra la 0.12 y vuelven a ser pequeños. El juego avisa de que hay que bajar el juego completo una vez.

### Pruebas
- Smoke 118/118, mapas 49/49, audio 11/11 (todos los archivos existen, gritos de las 48 especies, 534/543 skills con sonido, cambio de música por zona, jefe, fase, noche y victoria).

## 0.11.1 — Arreglos de Holotabla, bordes del mapa y objetos inteligentes (llega como parche)

- **Holotabla visible:** ahora se ve la tabla holográfica bajo los pies de Trey (con el color del `HoloboardLineMaterial` original), orientada hacia donde vas, en perspectiva, con halo y estela; Trey va subido y flotando un poco.
- **Botones en marcha:** en móvil, Godot solo convertía en pulsación el primer dedo, así que con el joystick agarrado no se podían usar la Holotabla, la bolsa ni el resto de botones. Ahora cualquier dedo los pulsa: se activan mientras te mueves.
- **Bordes de los mapas:** los enemigos se quedaban atascados en la pista de entrenador de la Zona 05 (y en escalones y vallas de los demás mapas). Ahora **enemigos y Animon cruzan esos bordes** para poder atacar; Trey sigue chocando. Configurable en `balance.json > mapa > colision_enemigos / colision_animon`.
- **Uso inteligente de objetos** (botón **INTEL** de la bolsa, por defecto): calcula la urgencia de cada problema y usa el objeto justo. Revivir si un Animon tarda o hay varios caídos; curar a quien más lo necesita (Trey pesa más porque su caída termina la partida); la urgencia sube con los enemigos cerca y el umbral baja cuantas más curas lleves; en emergencia (Trey < 30 %, Animon < 20 %) cura al instante aunque la cura esté en recarga; disolvente, repelente y comida según la amenaza. No gasta curas sin necesidad. Ajustes en `balance.json > objetos_ia`.
- **Dificultad por mapa:** estrellas en el mapa de Talea (Zona 05 ★ Fácil, Zona 18 ★★ Normal, Zona 14 ★★★ Difícil) con más nivel y vida de los enemigos en las zonas difíciles (`mapas.json > dificultad, nivel_extra, pv_mult`).
- Fuentes más pequeñas en el mapa.
- **Roadmap reorganizado:** 0.12 audio original tal cual (música de zona por capas día/noche, combate, jefes, gritos, sonidos), 0.13 animaciones de skills originales, 0.14 recursos de mapa y clima originales (vegetación, fuentes y obstáculos con su modelo, partículas de clima, más zonas, progresión dentro del mapa), 0.15 eventos, misiones y diálogos originales. README actualizado con todo el contenido actual.
- Pruebas: smoke 118/118, mapas 49/49.

## 0.11 — Mapas originales, clima, día/noche, minimapa, guardado y Aniespacio (llega como parche)

### Mapas originales horneados de 3D a 2D
- Tres zonas reales del cliente pasadas a vista cenital con sus **colisiones** (acantilados, agua, muros, rocas y colliders originales): **Zona 05** (Fortaleza Lumen, centro), **Zona 18** (praderas nevadas del norte) y **Zona 14** (costa del sur).
- Cada zona usa los Animon de su **`SpawnMap` original** (la mayoría de las apariciones; el resto del pool sigue entrando con el tiempo).
- Trey, los Animon y los enemigos **chocan y se deslizan** por las paredes; los evanescentes las atraviesan. Las apariciones, hordas y cofres salen siempre en zona transitable. Si un Animon se queda atascado lejos, vuelve junto a Trey.
- Cámara limitada a los bordes del mapa. El **Campo abierto** (modo clásico sin paredes) sigue disponible.
- Herramientas de horneado en `tools/hornear/` (ver su `LEEME.md`).

### Mapa de Talea y desbloqueos
- Al pulsar «¡A JUGAR!» se abre el **mapa original de Talea** (`GameMap`) con los **pines originales**: Animon de la zona (??? hasta verlos), climas posibles y récord.
- **Desbloqueo:** Zona 18 tras sobrevivir 10 min en Zona 05; Zona 14 tras 10 min en Zona 18 (o ganar en la anterior). Configurable en `data/mapas.json`.

### Clima original y ciclo de día/noche
- Climas con los **iconos originales**: despejado, lluvia, lluvia intensa, nieve, granizo, niebla, tormenta de arena, lluvia de ceniza, sol abrasador y arcoíris. Cambian cada 5 min según el mapa.
- **Efectos de las pantallas de carga originales:** lluvia (Agua más fuerte, skills baratas más lentas), ceniza (Fuego más fuerte y puede explotar), niebla (falla más; Hielo, Digital y Virus más fuertes, Aura más débil), tormenta de arena (Roca más fuerte; los Animon de Aura dañan a todos alrededor). Adaptados: nieve (enemigos más lentos, Hielo), granizo (daña poco a poco a los enemigos), sol abrasador (Fuego sí, Agua no) y arcoíris (más críticos).
- **Día/noche** de 10 min con tinte de atardecer y noche. De noche salen **el doble de evanescentes y perdidos**.
- **Evoluciones con condición original:** Cadedro → Nelumbier solo con lluvia (`RequiredWeather`), Chompuff tras 20 capturas (`EvolveChompuff`), Rushog → Blizzbull solo en el norte (`EvolveByArea`). Si un Animon está listo pero le falta el clima, se avisa y ese clima sale más a menudo.
- Todo en `balance.json > clima` y `> ciclo`.

### Minimapa
- Pieza nueva del HUD (movible en el editor) con las piezas originales: círculo, puntero de Trey y norte. Muestra el mapa horneado, fuentes, cofres, élites, el jefe y una **flecha guía al jefe** cuando está fuera. Debajo: clima y hora.

### Fuentes e interactuables
- **Fuentes** (icono original): al acercarte curan a todo el equipo durante 10 s y luego se recargan.
- **Interactuables que se activan con los poderes del Holoken:** cristales de anivita (Roca: sueltan Anivita/Cuarzo), bombas frutales (Fuego: explotan y dañan) y ventiladores de Aura (empujan y aturden).

### Guardado
- **3 ranuras**, **autoguardado** cada 60 s con **respaldo** (`.bak`, se usa si el principal falla) y escritura segura.
- **Guardar y salir** desde la pausa; **Partidas guardadas** en el menú para continuar, **exportar** (código copiado al portapapeles y archivo), **importar** (pegar el código) y borrar.
- Se guarda: mapa, tiempo, jefes superados, nivel/XP, Trey, mejoras, equipo completo (nivel, skills, rasgo, atributo, perdido, equipable, PV), bolsa, clima y hora. Los enemigos y gemas del suelo no se guardan. Al terminar la partida la ranura se borra.

### Aniespacio (cajas)
- El equipo con el que terminas una partida se guarda en el **Aniespacio** (mejor nivel por especie, hasta 30).
- En el mapa de Talea eliges **1 Animon extra** de la caja para empezar (entra a Nv 5 como máximo para no romper el equilibrio). Configurable en `balance.json > aniespacio`.

### Problemas conocidos
- La vegetación instanciada por GPU (hierba y árboles) no sale en el horneado; el suelo se ve algo vacío en praderas.
- Solo 3 zonas por ahora; el resto se hornea con la misma herramienta.

### Pruebas
- Smoke: 118/118. Pruebas nuevas de mapas (`_test/mapas.gd`): 45/45 (colisiones, apariciones, especies del SpawnMap, fuentes, cristales/bombas, climas y sus efectos, evolución por lluvia, día/noche, guardar/respaldo/exportar/importar/cargar, desbloqueo, Aniespacio). Lógica con 150 enemigos en Zona 18: ~1,4 ms por frame.

## 0.10 — Enemigos con identidad: arquetipos, jefes con fases, atributos, perdidos, evanescentes y Segador (llega como parche)

### Arquetipos (según los datos originales de cada especie)
- **Rápido** (AGI alta), **resistente** (DEF/PV altos), **curandero** (si su especie tiene skills de curación: cura a los cercanos), **a distancia** (si tiene skills especiales a distancia: mantiene la distancia y dispara proyectiles de su tipo), **explosivo** (Fuego, Roca, Chispa: estalla al acercarse o al caer) e **invocador** (Anómalo, Demonio, Virus: llama Animon débiles).
- Aparecen más con el tiempo; cada uno lleva un aro de color.
- **Proyectiles enemigos** con el color de su tipo; dañan a Trey y a los Animon (tipo contra debilidades y DEF).

### Comportamientos
- **Manadas** de la misma especie, **ladrones** que roban Lumen del suelo y huyen (si los atrapas devuelven lo robado ×1.5), los que **huyen heridos** y **pasivos** que solo atacan si les pegas (más fáciles de capturar).

### Élites y jefes
- **Élites con habilidades** según sus skills: ráfaga a distancia, mejora propia o embestida.
- **Jefes con fases** (`BossData.ExtraHealthBars`): Knequital, Blumester y Morsiver usan sus fases originales (4); el resto, 3. En cada fase: más velocidad y daño, onda que empuja, invocaciones y anillos de proyectiles. La barra del jefe muestra la fase.
- **Rasgos de jefe originales:** Desenvaine (Knequital saca sus espadas en la última fase), Cambio de fase (Blumester se da la vuelta y pasa a su **forma Sur**) y Espíritu flamígero (Morsiver hace más daño cuanto más dura el combate).

### Animon
- **Atributos originales** (Felicis, Mestus, Furor, Horrens y Sereum) en cada Animon, con sus **rasgos de atributo** del tutorial original (Felicis cura a los aliados, Mestus usa PV para más daño, Furor más daño, Horrens ignora resistencias, Sereum asegura el crítico). Bono de **equipo equilibrado** por atributos distintos. Se ven en la pausa.
- **Animon perdidos:** variante rara con su **paleta original** (`LostPalette`, 30 especies) y su aro. Siempre dejan su **Bilia perdida**; capturado, el Animon conserva su color. En modo bilia, la Bilia perdida es ideal para ellos.
- **Bilias de atributo:** ×3 si coinciden con el atributo del Animon.
- **Formas alternativas** con sus sprites originales: Norte/Sur (Blumester, Canabble, Cimitrick, Rushog) y las formas de Toypette.
- **Animon evanescentes:** aparecen cada cierto tiempo, se vuelven intangibles a ratos y se van si no los derrotas; dan mucha experiencia.
- **Botín original de cada especie** (`ItemDropInfos`: Piritas y objetos de entrenamiento).

### Segador
- Si el jefe final sigue vivo 60 s después del tiempo del mapa, llega el **Segador**: imparable, cada vez más rápido y mortal.

### Logros originales nuevos (33 en total)
- Primer encuentro, Disuasión espectral y El Lumen definitivo (evanescentes), Una vez en la vida (perdido), los 5 de rasgos de atributo (Exultante, En el vertedero, Frenesí, Terror, Nirvana) y Templanza (Blumester Norte).

### Pruebas
- Smoke: 117/117. Bot de 7 minutos estable (lógica ~1 ms por frame).

## 0.9.1 — Cambio inteligente al capturar (llega como parche)
- Con el equipo lleno, la ventana de captura tiene el botón **"Cambio inteligente"** y dice a quién reemplazaría.
- Al usarlo (o con Opciones › Gráficos › "Cambio inteligente al capturar con el equipo lleno") **ya no aparece la ventana**: el juego compara al capturado con cada Animon del equipo en el contexto del resto (estadísticas y nivel, rol que falta, tipos nuevos y sinergias), reemplaza al que menos aporta o lo libera (+XP) si tu equipo ya es mejor, y avisa con un mensaje.
- Tu Animon inicial (y su línea evolutiva) nunca se reemplaza solo.
- Pesos configurables en `balance.json > cambio_inteligente`.
- Smoke: 102/102.

## 0.9 — Holotabla, objetos activos, Holoken por tienda y skills a elección (llega como parche)

Todo lo que se compra usa el **dinero del juego**; no hay nada con dinero real.

### Holotabla (objeto clave original)
- Botón temporal: Trey sube a la Holotabla unos segundos y va mucho más rápido; luego recarga.
- Sprites originales `Trey_Holoboard_*` en 8 direcciones. La tabla en el original es un efecto 3D: aquí es una línea holográfica bajo los pies (alternativa documentada).
- Como en el tutorial original, **no se puede usar el Holoken sobre la tabla** (la mejora "Equilibrio Lumen" lo permite, marcada como adaptación).
- Tienda: nivel 1 la desbloquea; cada nivel da más duración y velocidad y menos recarga; desde el nivel 3 atropella y aturde.

### Más botones (pieza nueva del HUD "Holotabla y habilidades", editable)
- **Codificador de EXP:** más experiencia durante 20 s.
- **Reliquia mística:** revive a todo el equipo (cargas por partida).
- **Modo bilia** (modo original del Holoken): lanza la mejor Bilia de la bolsa a un enemigo aturdido para capturarlo; si falla, se enfurece como en el original.
- **Control del Holoken:** fija un poder o vuelve a alternarlos.

### Holoken por tienda (nueva pestaña "Holoken y Trey")
- El Holoken **ya no empieza con todo**: los 13 poderes se compran uno a uno.
- Mejoras: daño, alcance, aturdimiento y golpes por lanzamiento. Habilidades de Trey: modo bilia, control del Holoken y Equilibrio Lumen.

### Skills
- Opción **"Aprender skills automáticamente"** (Opciones › Gráficos). Apagada: cada skill nueva abre una ventana para elegir cuál olvidar o no aprenderla.
- Pausa › **Skills**: cambiar las skills equipadas y recuperar las olvidadas.
- **Memopiedra** (original): enseña una skill que la especie no aprende por nivel (351 skills de la lista original de Memopiedra). Cae de élites y cofres.

### Resto de objetos originales
- **Piritas** (14): +8 % de daño a las skills de su tipo (la común, a las sin tipo) durante la partida.
- **Entrenamiento:** Compi balancín (físico), Magiamuleto (especial) y Pelaje grueso (curación) del equipo.
- **Bilias especiales:** +, EX, veloz (mejor en los primeros minutos) y de experiencia (el capturado llega con más nivel).
- **Gemas, materiales e ingredientes:** botín que se vende solo al terminar la partida (precio original × 0.03). Mejora "Buen comerciante".
- Arreglo: **Trey en reposo con mochila en las 4 direcciones** (`idle_trey_back/left/right` originales).

### Pruebas
- Smoke: 100/100 (14 nuevas).

## 0.8 — Holoken de Trey, rasgos originales y meta-progresión (llega como parche)

### Holoken de Trey (el "yo-yo" de los Lumen)
- Trey lanza el Holoken solo al enemigo más cercano. Va y vuelve con su cordón, golpea a varios enemigos, los empuja y los **aturde** (el "modo Animon" del original).
- Pega mucho menos que los Animon: es apoyo. Un enemigo aturdido por el Holoken suelta Bilia con más probabilidad (como en el original).
- **Animación original** de lanzamiento (`Trey_Holoken_Launch_Still`) en 4 direcciones; el Holoken es el icono original del objeto.
- **Poderes del Holoken (13, originales):** como en el juego, se imbuye con el poder de los tipos de tu equipo y se alternan en cada lanzamiento. Efecto adaptado de cada tutorial original:
  - Fuego: explota y quema. Roca: más daño y aturde más. Agua: empuje fuerte.
  - Hielo, Chakra y Demonio: si vuelve **sin golpear nada**, ralentiza a los cercanos / Trey corre más / Trey pasa desapercibido (igual que el original).
  - Planta: cura un poco a Trey. Chispa: descarga en cadena. Aura: atrae Lumen y objetos.
  - Virus: baja DEF. Digital: rebota a otro enemigo. Anómalo: manda lejos al enemigo. Ancestral: golpes seguidos al mismo enemigo hacen más daño.
- 4 mejoras nuevas al subir de nivel: Holoken reforzado, Lanzamiento rápido, Cordón largo, Doble lanzamiento.
- Configurable en `balance.json > holoken`.

### Rasgos originales (quirks)
- Cada Animon recibe un rasgo de los posibles de su especie (`FormData.PossibleQuirks`), con nombre y descripción originales (`data/quirks.json`). Los ocultos salen con poca probabilidad.
- 43 rasgos con efecto survivor: Golpe de suerte, Terquedad, Corazón implacable, Carga curativa, Típico, Zoquete, Apropiación, Alma marcial, Último tramo, Arma perfecta, Instinto protector, Regalo de despedida, Manitas, Hiperfuerza, Ecogolpe, Ánodo/Cátodo, Arte viva, etc.
- Se ven en la pausa y en la Animonpedia. Valores en `balance.json > quirks`.

### Meta-progresión (se guarda entre partidas en `user://meta.json`)
- **Dinero** con el icono original de la moneda. Se gana al terminar cada partida (derrotados, élites, jefes, capturas, minutos y victoria) y con los logros.
- **Tienda permanente** (11 mejoras) con los iconos originales de potenciadores (daño, XP, captura, botín, dinero): daño, experiencia, captura, botín, dinero, Holoken, PV y velocidad de Trey, imán, Pociones y Revitabaya al empezar.
- **Logros originales de LumenTale** (23 adaptados, de `AchievementData`) con nombre, descripción e insignias originales (bronce, plata, oro, platino). Avisos durante la partida y resumen al final.
- **Desbloqueos:** Crocobit (logro "Nuevo recluta"), Sapsy ("Necesita mejorar") y Rushog ("Héroe en ciernes") empiezan bloqueados.
- **Animonpedia:** especies vistas, derrotadas y capturadas, sus rasgos posibles y estrella por especie. Bonos: +0.5 % de daño por especie registrada y +1 % de dinero por estrella.
- Menú: botones Tienda, Logros y Animonpedia.

### Pruebas
- Smoke: 86/86 (14 nuevas de Holoken, rasgos y meta).

## 0.7 — Objetos, bolsa y cofres originales + logo (llega como parche)

### Objetos originales (`data/objetos.json`, 144 objetos sacados de `ItemData`)
Nombres, descripciones en español, iconos y efectos tal cual el cliente:
- **Consumibles (16):** Poción / Poción + / Poción EX, Revitabaya / Revitabaya EX, Disolvente / Disolvente EX, Repelente / + / EX y las frutas de estadística.
- **Comida (112 recetas):** cada receta conserva sus efectos originales (ChangeStat, escudo, PV, PH, XP, velocidad...) y se aplica a todo el equipo.
- **Equipables (16):** Cartas gélida/ardiente/cargada/maldita, Reloj de arena arcano, Manual del usuario, Instascudo, Supertirita, Garra salvaje, Brazalete antiguo, Guante de plomo, Chaqueta gruesa, Curatodo, Filoraíz, Raíztola y Silucadena. Efecto según su descripción original; los números son adaptación survivor (`balance.json > equipables`).
- Herramienta: `tools/build_items.py` (en local) regenera la base y los iconos.

### Sistemas nuevos
- `ObjectSystem` (`scripts/progression/object_system.gd`): bolsa, uso automático con prioridades (revivir > cura de emergencia > disolvente > repelente > comida en combates difíciles > cura normal) y uso manual.
- Cura inteligente: usa el objeto más pequeño que cubre lo que falta.
- Revitabaya no gasta las reanimaciones automáticas.
- Repelente: aleja a los enemigos (no jefes) durante un tiempo proporcional al original.
- Frutas: mejora permanente al Animon que más destaca en esa estadística.
- Equipables: se equipan solos al Animon que mejor los aprovecha (tipo de sus skills, rol, estadísticas). Si no hay hueco quedan guardados.
- **Cofres** con las cajas originales (`Oggetti_General_Box*`): uno cada 100 s, de élite (35 %) y del jefe (3 recompensas con un equipable garantizado).
- Enemigos normales pueden soltar consumibles (probabilidad baja).

### Interfaz
- Pieza de HUD **"Objetos (bolsa)"**: 5 ranuras (Curar, Revivir, Disolver, Repeler, Comida) con el icono del mejor objeto, cantidad y recarga. Tocar = usar. Botón AUTO/MAN. Editable en el editor de HUD.
- El joystick flotante ya no roba los toques de la bolsa.
- Pausa: icono del objeto equipado por Animon, bolsa y botón "Objetos: AUTO/MANUAL".
- Ventana de cofre con icono, descripción original y a quién se equipó.
- **Logo nuevo:** logo de *Animon: Memories of Trey* con "SURVIVOR" en el mismo estilo; también como icono de la app (se ve al instalar la APK/EXE 0.7 completa).

### Arreglos
- **Trey ya no se queda congelado corriendo al parar:** pose de reposo original en 4 direcciones. Limitación: el cliente solo trae la pose frontal con mochila; las de espalda y lados son las originales sin mochila.

### Configuración nueva (`balance.json`)
- `objetos`: recargas, umbrales del auto-uso, cofres, pesos, duración de buffs, bolsa inicial.
- `equipables`: valores de cada objeto equipable.

### Pruebas
- Smoke: 72/72 (14 nuevas de objetos).

## 0.6 — HUD e interfaz originales de LumenTale (llega como parche)

### Recursos originales integrados (`assets/ui/`)
Sacados de `team17_battle_scene_textures`, `game_ui_assets` y texturas generales del cliente:
- **Iconos de los 13 tipos** (Fuego, Planta, Agua, Hielo, Chispa, Aura, Chakra, Roca, Virus, Digital, Demonio, Ancestral, Anómalo).
- **Insignias de categoría** Físico, Especial y Estado.
- **Barras:** `DataBox_Hp`, `DataBox_HpBG`, `HPBarBg`, `HUD_Standard_Bar` y `LargeHealthbar`.
- **Avisos:** `SkillNotification`, `StatUp`/`StatDown`, `EffectivenessRing`, `NoEffect` y `Reflect`.
- **Ranura del equipo** `Downbox_Slot`, **Holoken** (`Holoken_Fillable`, contorno), `Icona_Syncro`, `CircleOutline` y `CaughtIcon`.
- **Iconos de menú** (entrenar, medicinas, Lumen, control, audio, deshacer, nivel).
- **Logo de LumenTale** y el **retrato original de Trey** (expresión `Trey_Normal`).

### Interfaz
- **Estilo del original:** paneles y botones en paralelogramo con la paleta azul marino, crema y naranja del juego, en el menú, la pausa, las opciones y todas las ventanas.
- **HUD:**
  - Vida de Trey con su retrato y la barra original, que cambia de verde a rojo según la vida.
  - XP con la barra estándar del original y nivel con la flecha original.
  - Barra de jefe con la barra grande original.
- **Equipo:** cada ranura usa la `Downbox_Slot` original y muestra el icono de tipo, el rol, el nivel, el icono del Animon y su barra de vida.
- **Avisos de skill** (`SkillNotification`, pieza nueva editable en el editor de HUD): «Animon: Skill» con el icono del tipo cada vez que se usa una skill de apoyo o de estado, o se aprende una nueva.
- **Indicadores de combate originales:**
  - `StatUp`/`StatDown` con la stat afectada.
  - Anillo de eficacia en golpes eficaces.
  - Escudo `NoEffect` cuando casi no hace efecto y `Reflect` al reflejar daño.
- **Captura:** animación con el Holoken original (contorno que gira y se llena).
- **Escena de evolución:** el remolino Syncro, el destello y el cambio de icono, con la carta de la nueva forma de fondo. Se salta tocando la pantalla y se puede desactivar en Opciones › Gráficos. Es una adaptación 2D: el original usa una escena 3D.
- **Pausa:** cada Animon con su icono, sus tipos con iconos, su rol y sus skills con insignia de categoría, icono de tipo y poder. También muestra las sinergias.
- **Subida de nivel** con iconos (entrenar, medicinas, Lumen…). La **captura con equipo lleno** muestra el icono, los tipos y el rol del Animon nuevo, y el icono de cada miembro.
- **Menú:** logo de LumenTale, tipos con iconos y rol del inicial, botones con iconos. Las pestañas de Opciones también llevan iconos.

### Pruebas
- `_test/smoke.gd` **58/58**. Capturas del menú, partida, subida de nivel, pausa, captura y evolución.

## 0.5 — IA táctica por rol y combate avanzado (llega como parche)

### IA táctica por rol
Los Animon ya no van todos pegados a Trey. Cada uno decide qué hacer varias veces por segundo:
- **Atacantes:** salen a cazar al enemigo más cercano dentro del radio de caza (320 px alrededor de Trey).
- **Especialistas:** van a por élites y jefes; si no hay, buscan el centro del grupo más denso para debilitarlo.
- **Tanques:** el de más vida es el **escolta** y se pone entre Trey y el enemigo más cercano. Los demás tanques van a por élites, jefes o la horda.
- **Sanadores:** se quedan en la formación y van hacia el aliado herido para curarlo.
- **Correa:** nadie se aleja de Trey más de 380 px. Con menos de 30% de vida, el Animon vuelve a la formación.
- **Junto a Trey solo quedan los necesarios:** el escolta, los sanadores y quien se esté retirando.
- Velocidad propia de cada Animon según su AGI original, y separación entre ellos para que no se encimen.

### Combate avanzado con datos originales
- **Skills de contacto** (campo `IsContact` del juego): se usan cuerpo a cuerpo, sin proyectil, así que el Animon tiene que acercarse. El resto se dispara a distancia.
- **Categoría original corregida:** 0 = físico (usa ATQ y la DEF del enemigo), 1 = especial (usa ATQ.E y DEF.E), 2 = estado.
- **Efectos de estado originales** (`scripts/combat/estados.gd`), con 1 turno del original = 2 s:
  - `ChangeStat`: subidas y bajadas por etapas de ATQ, DEF, ATQ.E, DEF.E, AGI y daño crítico (bits del original; −1 = todas). Ejemplos: Ascua baja DEF, Filo sube ATQ, Lágrima baja AGI, Nostalgia baja DEF y DEF.E, Entrenamiento sube ATQ, DEF, AGI y crítico.
  - `ApplyEoT` tipo 1: daño por turno (Aguacero, Aguas revueltas).
  - `ChangeIncomingDamageEffect` (vulnerable), `ChangeOutgoingDamageEffect` (potencia), `ChangeHealing` (curación aumentada).
  - `DrainEffect` (Absorción roba vida), `RecoilEffect` (retroceso con su tope original), `DispelEffect` (quita mejoras o males).
  - `ChangeCritChanceEffect`: Agua con gas siempre es crítico.
  - Las curas que bajan stats (Analgésico, Ibuprofeno) aplican también su penalización original.
- **Skills de estado en uso automático:** las de debilitar (objetivo enemigo) sobre el objetivo de la IA, en área si la skill lo es; las de mejora (propias, a un aliado o a todos) cuando hay combate cerca.
- **Críticos:** 6% de base, x1.5 de daño, modificados por la etapa de CRÍT. Se muestran como «¡123!» en amarillo.
- **Efectos de los enemigos:** su AGI cambia su velocidad, su ATQ cambia su daño de contacto y su DEF el daño que reciben.

### Adaptaciones survivor (no son del original, están marcadas)
- **Sinergias de tipo:** con 2 o más Animon activos que comparten tipo, ese tipo gana +10% de daño por miembro extra (máximo +40%). Se ven en la pausa.
- **PH (puntos de habilidad):** los efectos que recuperan PH (`ApplyEoT` tipo 0, `ChangeSPEffect`) se traducen en recargar las skills un 30% más rápido. Los efectos que quitan PH a enemigos no tienen equivalente y se ignoran.

### Pruebas
- `_test/smoke.gd`: **58/58 correctas**. Se suman:
  - Ascua baja DEF y eso aumenta el daño recibido.
  - Aguacero aplica daño por turno y el daño por turno hace tick.
  - Absorción drena vida; Agua con gas siempre es crítico.
  - Filo sube ATQ y Dispel lo quita.
  - Atacantes y especialistas salen a combatir; el sanador se queda; hay escolta; nadie pasa la correa; las sinergias se calculan.
- Simulación de 7 minutos con un bot que esquiva de cerca: el equipo combate separado, cae y se reanima (7 caídas) y Trey sobrevive. Unos 200 derrotados por minuto y menos de 1 ms de lógica.

## 0.4 — Supervivencia individual y roles (llega como parche)

### Funcionalidades
- **Vida propia por Animon**, calculada con su stat original de PV y su nivel. Los enemigos que lo tocan le hacen daño con el **tipo de su skill más fuerte** (dato original) contra las **debilidades originales** del Animon, reducido por su **DEF** original.
- **Debilitado:** con 0 PV el Animon deja de atacar y de seguir a Trey, sale de la formación y queda en el suelo en gris con un anillo de reanimación. Las hojas de overworld no traen animación de derrota, así que se usa el sprite quieto en gris.
- **Reanimación configurable:** se recupera sola en 30 s, x4 más rápido si Trey se acerca. Vuelve con 40% de vida y 2.5 s de protección. El máximo de reanimaciones también es configurable.
- **Modo emergencia:** si caen todos, la partida sigue con Trey solo (+15% de velocidad) hasta que alguno vuelva. Solo hay derrota cuando muere Trey.
- **Roles** deducidos de las **skills originales** de cada especie:
  - Sanador: conoce curas a aliados con `ChangeHP`, como Masaje, Analgésico, Ibuprofeno o Hidroterapia.
  - Tanque: conoce Atracción (`TauntEffect`) o Aegis/Magna Parma (`ShieldEffect`), o tiene mucha PV+DEF+DEF.E.
  - Especialista: conoce debilitamientos (`ChangeStat`, `ApplyEoT`, `DispelEffect`) sobre enemigos.
  - Atacante: el resto.
- **Skills de apoyo originales en uso automático:**
  - Curas a aliados, incluido Trey, al más herido. El % de vida sale del `Amount` original.
  - Curas propias.
  - Escudos (`ShieldEffect`: fuerza, mitigación y reflejo originales).
  - Provocar (Atracción): atrae a los enemigos cercanos.
  - Enfriamiento según el `CD` original de cada skill.
- **Tanques protegen a Trey:** los enemigos cerca de un tanque lo persiguen a él. Además los tanques reciben menos daño.
- **Formación por roles:** tanques al frente, atacantes y especialistas a los lados, sanadores atrás. Gira según hacia dónde camina Trey y nadie se encima.
- **HUD del equipo:** barra de vida, rol y cuenta atrás de reanimación por Animon, más una barrita de vida sobre cada uno.
- Nuevas secciones `supervivencia` y `roles` en `balance.json`.

### Datos
- `data/animon.json` ahora incluye por skill el objetivo, el CD y los **efectos originales** (`ChangeHP`, `ShieldEffect`, `TauntEffect`, `ChangeStat`, `ApplyEoT`, etc.).

### Pruebas
- `_test/smoke.gd`: **45/45 correctas**. Se suman: roles de 4 especies, vida propia, daño enemigo, caída sin fin de partida, salida de la formación, reanimación con vida parcial, modo emergencia de entrada y salida, curación del sanador con su skill original y provocación del tanque.
- Simulaciones: quedándose quieto, el equipo cae y Trey muere en el minuto 2:14 (una horda lo rodea). Moviéndose, el equipo aguanta 10 minutos.

### Limitaciones
- Los cambios de stats (`ChangeStat`) y los daños por turno (`ApplyEoT`) de las skills se aplican en la 0.5 (efectos de estado).

## 0.3 — Actualizador por parches, Opciones y editor de HUD

### Funcionalidades
- **Actualizador** (`scripts/core/actualizador.gd`, primer autoload):
  - Botón «Buscar actualización» en la pausa, en el menú principal y en Opciones › Actualizador.
  - Descarga solo un **parche `.pck`** con los archivos cambiados desde la APK/EXE base. Un cambio de balance más un script pesa unos 38 KB.
  - Manifiesto en la rama `builds` (`actualizador/manifiesto.json`), sin depender de Releases.
  - Verificación **SHA-256** antes de activar; una descarga dañada no se instala.
  - **Huella nativa** (versión de Godot + protocolo): si cambia el motor, avisa y abre la descarga del juego completo.
  - **Vuelta atrás automática** si el parche no llega al menú en 2 arranques. Botón «Volver al contenido de la APK».
  - En PC se reinicia solo; en Android pide cerrar y abrir el juego.
- **Opciones** (`scripts/ui/opciones_ui.gd`, `scripts/core/opciones.gd`) con pestañas:
  - Gráficos: límite de FPS, números de daño y contador de FPS.
  - Sonido: volúmenes que ya quedan guardados para la 1.0.
  - Controles: joystick flotante o fijo, lado, tamaño y perfil de HUD.
  - Guardado y Actualizador.
  - Todo se guarda en `user://opciones.json`.
- **HUD por piezas** (`scripts/ui/hud.gd`): XP, nivel, PV, tiempo, derrotados, pausa, barra de jefe, avisos, equipo, FPS y joystick fijo, todas independientes.
- **Editor de HUD** (`scripts/ui/hud_editor.gd`), desde la pausa, desde Opciones o desde el menú principal (con un HUD de muestra):
  - Mover arrastrando, tamaño, giro, opacidad, ocultar y mostrar.
  - Perfil táctil y perfil de PC.
  - Preajustes Zurdo, Compacto, Grande y Transparente.
  - 3 diseños propios, deshacer y restablecer pieza o todo.
- **Joystick fijo** opcional, colocado con el editor; el flotante puede ir a la izquierda o a la derecha.
- Botones con estilo propio en toda la interfaz.
- APK con permiso de internet (necesario para el actualizador).

### Herramienta nueva
- `tools/hacer_parche.py <ref_de_la_apk> <versión> <salida>`: genera el `.pck` con solo lo cambiado y el manifiesto. Se niega a parchear `project.godot`, `export_presets.cfg` o el propio actualizador, porque esos cambios necesitan APK/EXE nueva.

### Pruebas realizadas
- `_test/smoke.gd`: **32/32 correctas**. A las 15 de la 0.2 se suman:
  - Opciones desde la pausa y editor de HUD (escalar, preajuste Zurdo, deshacer, arrastrar, ocultar, guardar en disco, que la pausa siga intacta).
  - Actualizador: comparar versiones; decidir entre al día, disponible y juego completo; rechazar un SHA incorrecto; instalar uno correcto; volver a la APK.
- **Ciclo real de parche** sobre la versión exportada:
  1. Generar un parche 0.3.1 (balance + script del menú, 38 KB) e instalarlo desde la base 0.3.
  2. Arrancar: carga la 0.3.1, el menú parcheado confirma el arranque y la vida de Trey cambia a 150 (balance parcheado).
  3. Simular 2 arranques fallidos: vuelve solo a la 0.3 y marca la 0.3.1 para omitirla.
- Capturas de la pausa, el editor y las opciones.

### Limitaciones
- El primer actualizador viene en la APK/EXE 0.3: hay que instalarla una vez.
- La descarga HTTPS se probó con la lógica y con el archivo real, pero no desde un teléfono.
- En Android no se puede reiniciar la app sola: hay que cerrarla y abrirla.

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
