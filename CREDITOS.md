# Créditos y licencias

Juego de Santa María de Melque (San Martín de Montalbán, Toledo). Aquí se acredita todo lo que va dentro del juego: autor, licencia, enlace y cambios. Lo descargado y no usado se resume en el apartado 9.

Revisado el 30 de diciembre de 2026 sobre los archivos del juego, con la noche, las cinco épocas pasadas y la mesa de `secretos/`.

## 1. Condición principal: sin uso comercial

**El juego completo no admite uso comercial.** El modelo de la iglesia es CC BY-NC y también lo son sus derivados: malla, colisión, texturas, luz calculada, planos, la iglesia de cada época pasada y cualquier versión exportada del juego.

Quien comparta el juego debe conservar estos créditos y no puede venderlo ni usarlo con fines comerciales sin permiso de Global Digital Heritage. Los demás recursos conservan su propia licencia.

La mención de autores y organismos no significa que respalden este juego.

| Parte | Licencia |
|---|---|
| Iglesia | CC BY-NC 4.0 (única excepción no comercial) |
| Relieve y ortofotos, planos de la excavación, movimiento de las personas, algunas prendas, parte de los cantos de aves, los gruñidos de cerdo, icono de Godot | CC BY 4.0 |
| Un golpe de pico contra roca | CC BY 3.0 |
| Materiales, cielo, plantas, piedras, cuerpo y ropa del personaje, sonidos | CC0 |
| Motor Godot y sus componentes | MIT y otras licencias libres (apartado 8 y anexo) |

## 2. La iglesia

| | |
|---|---|
| Obra | «Santa María de Melque (Toledo, Spain)» |
| Autor | Global Digital Heritage (en Sketchfab, «Global Digital Heritage and GDH-Afrika») |
| Página del autor | https://sketchfab.com/3d-models/santa-maria-de-melque-toledo-spain-36cacabf9f364f8cbd45ff659a6144d4 |
| Archivo descargado | https://zenodo.org/records/21370373 (DOI 10.5281/zenodo.21370373) |
| Licencia | CC BY-NC 4.0, https://creativecommons.org/licenses/by-nc/4.0/ (véase la discrepancia) |
| Toma de datos | Septiembre de 2018: 1.110 fotos de dron, 112 escaneos láser terrestres y 1.702 fotos desde el suelo, según el autor |

**Discrepancia de licencia.** No todas las fuentes indican la misma versión:

- El propio archivo GLB declara `CC-BY-NC-4.0`, con enlace a esa licencia. La ficha de la obra en Sketchfab, la página del autor, enlaza a la misma versión.
- El registro de Zenodo indica `cc-by-nc-1.0` (https://creativecommons.org/licenses/by-nc/1.0/) y cita como origen «Objaverse 1.0 / Sketchfab».

Aquí se cita la 4.0, que es la que indican el autor en Sketchfab y el propio archivo, y se deja constancia de la otra. Las dos exigen citar al autor y las dos prohíben el uso comercial.

**Modificado.** Cambios hechos:

- Escala 1:1 (factor 1,1981) y nuevo origen de coordenadas.
- Cierre de cinco huecos de milímetros; el resto de la geometría está sin retocar.
- Coordenadas de textura nuevas y color trasladado a ellas.
- Luz del escaneo atenuada, color ajustado por zonas (muros, suelos, tejas, tarima y puertas), sombras de barandilla borradas del suelo y texturas ampliadas cuatro veces con Real-ESRGAN.
- Relieve fino añadido, luz indirecta calculada en Blender y tiras de luz del suelo redibujadas.
- Malla de colisión simplificada aparte y plano generado a partir del escaneo.

Archivos: `modelos/melque.glb`, `modelos/melque_colision.glb`, `texturas/melque/`, `texturas/luz/`, `texturas/plano.png`. El color de la plaza y del borde del terreno, en `paisaje/texturas/orto0.jpg`, también sale del escaneo.

## 3. El paisaje

### Relieve y ortofoto del Instituto Geográfico Nacional

> Obra derivada de MDT05-cob1 2008-2015 CC-BY 4.0 scne.es
>
> Obra derivada de PNOA 2024 CC-BY 4.0 scne.es

- Autor: Instituto Geográfico Nacional y Sistema Cartográfico Nacional, https://www.scne.es/
- Licencia: CC BY 4.0, https://creativecommons.org/licenses/by/4.0/
- Condiciones del IGN: https://www.ign.es/resources/licencia/Condiciones_licenciaUso_IGN.pdf
- Servicios: https://servicios.idee.es/wcs-inspire/mdt (relieve) y https://www.ign.es/wms-inspire/pnoa-ma (ortofoto, vuelo de junio y julio de 2024)
- Las dos fórmulas son las de la [tabla oficial de productos](https://www.scne.es/tablaProductos.php) («MDT05 - 1ª Cobertura» y «Ortofotos PNOA anuales», 2024), con «Obra derivada de» delante, como piden las condiciones del IGN cuando se modifica el producto.

**Modificado.** El relieve se ha suavizado, convertido en malla, ajustado al borde del escaneo y completado con pequeñas irregularidades. La ortofoto se ha girado, recortado y corregido de color, y se han borrado copas, sombras, construcciones y vehículos cercanos. De ella se dedujeron la posición de árboles y rocas, la planta de los edificios vecinos y el tipo de suelo.

Archivos: `paisaje/terreno.scn`, `paisaje/colision.scn`, `paisaje/mallas/consulta.res`, `paisaje/texturas/orto0.jpg` a `orto3.jpg` y `suelos.png`. También derivan de la ortofoto las posiciones de `paisaje/vegetacion.scn` y la planta de `paisaje/edificios.scn`.

### Recursos de Poly Haven usados en el paisaje

Todos son CC0 (https://polyhaven.com/license) y **todos están modificados**.

| Recurso | Autores | Uso y cambios | Archivos en `paisaje/` |
|---|---|---|---|
| [withered_grass](https://polyhaven.com/a/withered_grass) | Charlotte Baglioni | Suelo de hierba; reducido a 2K, con la altura guardada en el canal alfa | `texturas/det_hierba*` |
| [dry_ground_rocks](https://polyhaven.com/a/dry_ground_rocks) | Rob Tuytel | Suelo de tierra; mismos cambios | `texturas/det_tierra*` |
| [gravelly_sand](https://polyhaven.com/a/gravelly_sand) | Dario Barresi | Caminos; mismos cambios | `texturas/det_grava*` |
| [rock_boulder_dry](https://polyhaven.com/a/rock_boulder_dry) | Dimitrios Savva, Rico Cilliers | Suelo rocoso y superficie de las rocas grandes; mismos cambios y tono más gris en las rocas | `texturas/det_roca*` |
| [jolcham_oak_bark_01](https://polyhaven.com/a/jolcham_oak_bark_01) | Charlotte Baglioni | Corteza; reducida y teñida | `texturas/corteza*` y, a través de ella, los troncos de `texturas/impostor*` |
| [island_tree_01](https://polyhaven.com/a/island_tree_01) | Rob Tuytel, Rico Cilliers | Solo sus ramillas, convertidas en imagen y recoloreadas como encina. No se usa el árbol | `texturas/ramillas*` y, a través de ellas, `texturas/impostor*` |
| [grass_medium_02](https://polyhaven.com/a/grass_medium_02) | Rico Cilliers | Matojos secos; malla simplificada y reagrupada, textura reducida a 2K | `mallas/hierba*`, `texturas/hierba_seca.png`, `texturas/hierba_lejos.png` |
| [namaqualand_boulder_05](https://polyhaven.com/a/namaqualand_boulder_05) | Jenelle van Heerden, Dario Barresi | **Solo piedras sueltas pequeñas**; malla simplificada a 500 triángulos, textura reducida a 1K y pasada a tono de granito | `mallas/piedra.res`, `texturas/namaqualand_boulder_05*` |
| [old_stone_wall](https://polyhaven.com/a/old_stone_wall) | Charlotte Baglioni | Mampostería de edificios y tapias; mortero retocado | `texturas/muro*` |
| [rough_wood](https://polyhaven.com/a/rough_wood) | Rob Tuytel | Madera de vigas y puertas; reducida | `texturas/madera*` |
| [weathered_planks](https://polyhaven.com/a/weathered_planks) | Dario Barresi, Dimitrios Savva | Tablas; reducidas | `texturas/tabla*` |

### Elaboración propia

Hecho por programa para este juego, sin modelos ajenos:

- **Rocas grandes:** tres formas calculadas (`mallas/bolo*`). Solo su textura es de Poly Haven, `rock_boulder_dry`. El modelo `namaqualand_boulder_03`, que se usó en una versión anterior, ya no está en el juego.
- **Encinas y matas:** troncos y copas (`mallas/encina*`, `mallas/mata*`), con las ramillas y la corteza de la tabla. Las imágenes para verlas de lejos (`texturas/impostor*`) se sacaron de esos mismos árboles.
- **Edificios vecinos, tapias y pretil** (`edificios.scn`), sillares de granito (`texturas/granito*`) y tejas.
- **Pavimento de la plaza** (`texturas/losa.png` y `plaza_m.png`).
- **Reparto de la vegetación** (`vegetacion.scn`), materiales (`mallas/mat_*`) y sombreadores (`sombreadores/`).

## 4. Materiales y cielo de Poly Haven usados en la iglesia

Todos son CC0 (https://polyhaven.com/license) y **todos están modificados**.

| Recurso | Autores | Uso y cambios | Archivos en `texturas/` |
|---|---|---|---|
| [rock_surface](https://polyhaven.com/a/rock_surface) | Amal Kumar | Relieve fino de la piedra y variación muy leve de su tono; reducido a 2K | `detalle/piedra_*` |
| [granite_tile_03](https://polyhaven.com/a/granite_tile_03) | Charlotte Baglioni | Grano del granito; recorte de una baldosa sin juntas, hecho repetible y pasado a gris | `detalle/granito_color.jpg` |
| [weathered_planks](https://polyhaven.com/a/weathered_planks) | Dario Barresi, Dimitrios Savva | Relieve de tablas; reducido a 2K. El archivo va en el juego, pero el sombreador actual no lo muestra | `detalle/madera_normal.jpg` |
| [kloofendal_43d_clear_puresky](https://polyhaven.com/a/kloofendal_43d_clear_puresky) | Greg Zaal | Cielo; brillo del sol recortado y panorama girado según la hora | `cielo/cielo.hdr` |
| [Deep Star Maps (2012)](https://science.nasa.gov/svs/deep-star-maps/) | NASA/Goddard Space Flight Center Scientific Visualization Studio (Ernie Wright, Tom Bridgman) | Estrellas y Vía Láctea de la noche: mapa celeste hecho por la NASA con los catálogos Bright Star, Tycho-2 y UCAC3. Girado para verse como desde Melque, estrellas redibujadas y brillo ajustado; el fondo del cielo y la luna son de elaboración propia. Material de la NASA, sin derechos de autor en Estados Unidos según sus normas de uso (nasa.gov/nasa-brand-center/images-and-media). La NASA no avala este juego | `cielo/noche.hdr` |

La veta de la tarima que se ve en el juego (`detalle/madera_color.jpg`) es de elaboración propia, calculada por programa.

## 5. El personaje

| Parte | Recurso y autor | Licencia |
|---|---|---|
| Cuerpo y esqueleto `game_engine` | MakeHuman (Data Collection AB, Joel Palmius y Jonas Hauquier), incluidos en [MPFB](https://extensions.blender.org/add-ons/mpfb/) | CC0, [licencia oficial](https://github.com/makehumancommunity/mpfb2/blob/master/LICENSE.md) |
| Expresión y parpadeo: `eye-left-closure`, `eye-right-closure` y `mouth-corner-puller` | MakeHuman; obra original de Manuel Bastioni (2014), con derechos cedidos después a los titulares anteriores. Incluidos en MPFB | CC0, [licencia oficial](https://github.com/makehumancommunity/mpfb2/blob/master/LICENSE.md) |
| Ropa `male_casualsuit05`, zapatos `shoes01`, pelo `short01`, ojos `high-poly` (iris `brown_eye`), pestañas `eyelashes01` y color de piel `middleage_caucasian_male` | MakeHuman, [recursos del sistema](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) | CC0 |
| Relieve y brillo de la piel, `mindfront_aksel_skin` | Mindfront, [skins02](https://static.makehumancommunity.org/assets/assetpacks/skins02.html) | CC0 |
| Cejas, `mindfront_eyebrows_01` | Mindfront, [eyebrows01](https://static.makehumancommunity.org/assets/assetpacks/eyebrows01.html) | CC0 |
| Mochila y sus texturas, con `mochila_costuras.jpg` | Elaboración propia | - |
| Movimiento | The 100STYLE Dataset - Ian Mason | CC BY 4.0 |

CC0: https://creativecommons.org/publicdomain/zero/1.0/

Archivos: `modelos/personaje.glb` y las imágenes `modelos/personaje_*`.

**Modificado, aspecto:** proporciones elegidas, piel oculta eliminada, ropa y zapatos suavizados y ajustados, córneas y pestañas inferiores quitadas. Colores y texturas retocados, grano de tela y poros añadidos, cejas, sombra de barba y nacimiento del pelo pintados en la piel, y arrugas del ceño atenuadas. Con las tres formas de expresión se relajó el gesto y se creó el parpadeo.

**Licencia de las formas de expresión: confirmada, CC0.** La licencia oficial de MPFB declara CC0 los datos que contribuyen al resultado y nombra «Targets and modifiers» y «Rigs, poses and expressions»; solo el código del programa es GPL. Los tres archivos usados son idénticos a los publicados en el repositorio oficial de MPFB. Sus valores coinciden también con los del repositorio de MakeHuman, cuya cabecera dice «explicitly released as CC0 in september 2020».

**Licencia de `mindfront_aksel_skin`: confirmada, CC0.** Lo indican la [página oficial del paquete](https://static.makehumancommunity.org/assets/assetpacks/skins02.html) y la ficha `packs/skins02.json` que viaja dentro del zip, que nombran a Mindfront como autor. El archivo de material (`.mhmat`) no menciona licencia, y la página original del recurso (`makehumancommunity.org/node/850`) ya no existe. Según esa ficha, el color lo hizo un amigo de Mindfront, sin nombrarlo, a partir de una piel de MakeHuman, y el relieve y el brillo son del propio Mindfront. **El juego usa solo el relieve y el brillo**, no el color.

**Movimiento.** «The 100STYLE Dataset - Ian Mason», CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/).

- Datos: https://zenodo.org/records/8127870. Página: https://www.ianxmason.com/100style/
- Artículo: I. Mason, S. Starke y T. Komura, «Real-Time Style Modelling of Human Locomotion via Feature-Wise Transformations and Local Motion Phases», 2022, https://doi.org/10.1145/3522618
- **Modificado:** recortado, cerrado en bucle, adaptado a otro esqueleto, con zancada y cadencia aumentadas y pies corregidos. En `mirar_alrededor`, los giros y los escalones, la cabeza o las piernas se animan por fórmula sobre esa base.

## 6. El sonido

Ningún sonido se grabó en Melque. **Todos están modificados.**

### Pasos y ambientes

BigSoundBank, CC0 (https://bigsoundbank.com/licenses.html). Autor: Joseph SARDIN; el 3216, Joseph SARDIN y Axeline T. Cambios: pasos separados uno a uno, filtrados, igualados de volumen y con la resonancia de cada zona; ambientes recortados, mezclados y cerrados en bucle.

| Uso | Original |
|---|---|
| Madera | https://bigsoundbank.com/steps-on-a-wooden-floor-1-s1515.html |
| Piedra | https://bigsoundbank.com/step-shoe-on-stone-staircase-s0606.html |
| Tierra | https://bigsoundbank.com/footsteps-on-gravels-4-s3216.html |
| Grava | https://bigsoundbank.com/steps-on-gravels-s0510.html y https://bigsoundbank.com/footsteps-on-gravels-3-s3202.html |
| Hierba | https://bigsoundbank.com/steps-in-the-grass-slow-s1253.html y https://bigsoundbank.com/steps-in-the-grass-quick-s1254.html |
| Ambiente: viento | https://bigsoundbank.com/wind-in-shrub-s0907.html |
| Ambiente: follaje | https://bigsoundbank.com/wind-in-a-cornfield-s1097.html |
| Ambiente: aves lejanas | No es de BigSoundBank: está en la tabla de cantos, con `abubilla_1` a `5` |
| Ambiente: grillos | https://bigsoundbank.com/countryside-3-s1911.html |

### Cantos de aves

Recortados, filtrados, con menos ruido de fondo e igualados de nivel; la versión `_dentro` lleva además la resonancia de la iglesia. Autor, licencia y especie son los que declara cada ficha. CC BY 4.0: https://creativecommons.org/licenses/by/4.0/ · CC0: https://creativecommons.org/publicdomain/zero/1.0/

| Archivos en `sonido/cantos` | Especie | Autor | Licencia | Original |
|---|---|---|---|---|
| `cogujada_1` a `2` | *Galerida cristata* | Cristobal Jimenez | CC BY 4.0 | https://www.inaturalist.org/observations/96767908 |
| `cogujada_3` a `5` | *Galerida cristata* | Yves Bas | CC BY 4.0 | https://www.inaturalist.org/observations/335582102 |
| `triguero_1` | *Emberiza calandra* | Cristobal Jimenez | CC BY 4.0 | https://www.inaturalist.org/observations/150123095 |
| `gorrion_chillon_1` a `3` | *Petronia petronia* | Carlo Fracasso | CC0 | https://commons.wikimedia.org/wiki/File:Gorri%C3%B3n_chill%C3%B3n_(Petronia_petronia).mp3 |
| `gorrion_chillon_4` a `7` | *Petronia petronia* | sastreo | CC0 | https://www.inaturalist.org/observations/154082067 |
| `gorrion_1` a `5` | *Passer domesticus* | botaflo | CC0 | https://www.inaturalist.org/observations/205203351 |
| `gorrion_6` a `9` | *Passer domesticus* | Yves Bas | CC BY 4.0 | https://www.inaturalist.org/observations/211773219 |
| `rabilargo_1` a `4` | *Cyanopica cooki* | yennenga | CC0 | https://www.inaturalist.org/observations/182919693 |
| `rabilargo_5` a `6` | *Cyanopica cooki* | Pedro Eça | CC BY 4.0 | https://www.inaturalist.org/observations/130349634 |
| `grajilla_1` a `5` | *Coloeus monedula* | flaview | CC0 | https://www.inaturalist.org/observations/126830079 |
| `estornino_1` a `3` | *Sturnus unicolor* | yennenga | CC0 | https://www.inaturalist.org/observations/213125420 |
| `cernicalo_1` a `2` | *Falco tinnunculus* | euqirneto | CC0 | https://www.inaturalist.org/observations/88657451 |
| `cernicalo_3` a `5` | *Falco tinnunculus* | Yves Bas | CC BY 4.0 | https://www.inaturalist.org/observations/325171034 |
| `cernicalo_6` | *Falco tinnunculus* | Albert Rainbow | CC BY 4.0 | https://www.inaturalist.org/observations/326768910 |
| `abubilla_1` a `5`, y las aves lejanas del ambiente de mañana y tarde | *Upupa epops* y otras | Andrew Skotnicki | CC BY 4.0 | https://www.inaturalist.org/observations/286615861 |
| `mochuelo_1` a `4` | *Athene noctua* | paolasiligardi | CC0 | https://www.inaturalist.org/observations/134755491 |
| `mirlo_1` a `3` | *Turdus merula* | Gianni Del Bufalo bygdb | CC BY 4.0 | https://www.inaturalist.org/observations/257935618 |
| `mirlo_4` a `5` | *Turdus merula* | Thibaud | CC BY 4.0 | https://www.inaturalist.org/observations/71058007 |
| `bisbita_1` a `4` | *Anthus campestris* | Sonothèque ADVL | CC0 | https://commons.wikimedia.org/wiki/File:Bisbita_campestre_(Anthus_campestris).mp3 |
| `carbonero_1` a `2` | *Parus major* | francescocecere | CC0 | https://www.inaturalist.org/observations/72367007 |
| `golondrina_1` a `2` | *Hirundo rustica* | margherita_bg | CC0 | https://www.inaturalist.org/observations/277415802 |
| `golondrina_3` | *Hirundo rustica* | Yves Bas | CC BY 4.0 | https://www.inaturalist.org/observations/316503563 |
| `abejaruco_1` a `2` | *Merops apiaster* | alexis_loiseau | CC0 | https://www.inaturalist.org/observations/134301236 |

**Dos cantos con origen en xeno-canto.** `gorrion_chillon_1` a `3` y `bisbita_1` a `4` se bajaron de Wikimedia Commons, que los tomó de https://xeno-canto.org/919127 y https://xeno-canto.org/959585 . Commons los da como CC0 y el registro de xeno-canto en GBIF también: audio CC0; lo no comercial son allí los datos de la ficha, que no se usan.

### Resonancia

Calculada para este juego con un trazado de rayos sobre el escaneo y ajustada a las medidas hechas en Melque por Díaz, Pedrero, Navacerrada y Carro, «Las características acústicas de las iglesias prerrománicas hispanas», Tecniacústica 2008, Coímbra, [PDF](https://www.sea-acustica.es/archivo/congresos/Coimbra08/id149.pdf). El artículo solo se consultó.

### Menú

[Interface Sounds 1.0](https://kenney.nl/assets/interface-sounds), de Kenney (www.kenney.nl), CC0: `pulsar` (`select_002`), `pasar` (`tick_001`) y `abrir` (`open_001`). Filtro, fundidos y nivel modificados.

## 7. Las épocas pasadas

Lo que se ve al viajar a 770, 820, 950, 1200 y 1911. Archivos: `epocas/` y `protagonista/`. **Todo lo ajeno está modificado.**

### La iglesia en cada época

La iglesia de las cinco épocas es el mismo escaneo de Global Digital Heritage (apartado 2, CC BY-NC 4.0), recortado y completado. Son derivados suyos, con la misma condición no comercial: `epocas/escaneo/`, `epocas/luz/`, `epocas/obra/huecos/`, las imágenes de `epocas/obra/e1911/sombreador/`, los planos `epocas/<época>/plano.png` y estas piezas de `epocas/obra/juntas/`, que tapan huecos y juntas con sillería copiada del propio escaneo: `juntas_piedra_a770`, `juntas_piedra_b820`, `juntas_piedra_c950`, `juntas_piedra_d1200`, `juntas_piedra_e1911`, `juntas_piedra_r1_b820`, `r2_piedra_a770`, `r2_piedra_b820`, `r3_piedra_a770`, `r3_piedra_b820`, `remate_paso_d1200`, `remate_piedra_d1200`, `remiendos2_piedra_e1911`, `remiendos3_esquina_e1911`, `remiendos3_testero_e1911`, `remiendos_piedra_e1911`.

### Planos y fotografía aérea que han servido para construir

De estas obras se han tomado medidas y trazados. Los planos no van en el juego; de la fotografía aérea van dos recortes en las fichas de 1911.

| Obra | Autor | Licencia | Uso y cambios |
|---|---|---|---|
| [Melque. Planta de la iglesia](https://commons.wikimedia.org/wiki/File:Melque._Planta_de_la_iglesia.jpg) | Amadeo Felipez; dibujo de J. I. Latorre (1980), según Wikimedia Commons | CC BY 4.0 | Pórtico, habitaciones, muralla y tumbas; pasado a coordenadas y levantado en tres dimensiones |
| [Melque. Planta de la zona residencial](https://commons.wikimedia.org/wiki/File:Melque._Planta_de_la_zona_residencial.jpg) | Amadeo Felipez, según Wikimedia Commons | CC BY 4.0 | Edificios del monasterio; mismos cambios |
| [Melque. Parcela](https://commons.wikimedia.org/wiki/File:Melque._Parcela.jpg) | Amadeo Felipez, según Wikimedia Commons | CC BY 4.0 | Cerca de la finca, presas y embalses; ajustado a la ortofoto |

También se han consultado, sin copiarlas, estas otras obras publicadas por Amadeo Felipez en Commons con licencia CC BY 4.0:

- [Melque. Iglesia. Sección longitudinal](https://commons.wikimedia.org/wiki/File:Melque._Iglesia._Secci%C3%B3n_longitudinal.jpg) y [Melque. Iglesia. Sección transversal](https://commons.wikimedia.org/wiki/File:Melque._Iglesia._Secci%C3%B3n_transversal.jpg), con dibujo de J. I. Latorre: alturas y profundidad del pozo.
- [Melque. Escultura decorativa](https://commons.wikimedia.org/wiki/File:Melque._Escultura_decorativa.jpg): tono y talla del mármol de los canceles.
- [Melque. Muralla](https://commons.wikimedia.org/wiki/File:Melque._Muralla.jpg), fotografía de 2002: tono y aparejo de la muralla.

En la planta de la iglesia y en las dos secciones, Commons pone como autor a Amadeo Felipez y aclara en la descripción «Dibujo de J. I. Latorre». En la planta de la zona residencial y en la parcela no nombra a ningún dibujante. Aquí se cita lo que consta en cada ficha. La licencia es la que declaró Amadeo Felipez al publicarlas.

> Obra derivada de Orto-AMS 1956-1957 CC-BY 4.0 ejercito.defensa.gob.es

Vuelo americano, serie B. Titular según la [tabla oficial de productos](https://www.scne.es/tablaProductos.php): Centro Geográfico del Ejército de Tierra. Consultado en el servicio `pnoa-historico` del IGN, cuya capa `AMS_1956-1957` declara CC BY 4.0. Es el vuelo que el Army Map Service estadounidense hizo sobre España entre 1956 y 1957. Los recortes `datos/fotos/aerea_1956_casas.jpg` y `datos/fotos/aerea_1956_embalse.jpg` llevan más contraste y, añadidos, el contorno aproximado de la iglesia, rótulos, norte y escala. De él salen la planta de las casas y corrales de 1911, los caminos y el arbolado. El relieve de todas las épocas parte del MDT05, y el grano del suelo, de la ortofoto PNOA 2024 (apartado 3).

El dibujo de las impostas del portal del monasterio es una simplificación propia del que muestra la figura 22 de L. Caballero, *Urbs Regia* 5 (2020). Las láminas de M. Gómez-Moreno, *Iglesias mozárabes* (1919), sirvieron para reconstruir 1911. Ninguna de esas imágenes va en el juego: Gómez-Moreno murió en 1970 y su obra sigue protegida en España.

#### Fotografías antiguas que se ven en las fichas de 1911

| Archivo | Autor | Obra | Licencia |
|---|---|---|---|
| `datos/fotos/lamperez_exterior.jpg` | Vicente Lampérez y Romea (1861-1923) | *Historia de la arquitectura cristiana española en la Edad Media*, tomo I, 2.ª ed., Espasa-Calpe, 1930, fig. 99, p. 252, «Fot. del autor» | Dominio público |
| `datos/fotos/lamperez_interior.jpg` | Vicente Lampérez y Romea | La misma, fig. 102, p. 254, «Fot. del autor» | Dominio público |

Lampérez murió en 1923: en España los derechos de los autores fallecidos antes del 7 de diciembre de 1987 duran 80 años, así que acabaron con el año 2003. La [digitalización](https://archive.org/details/HistoriaDeLaArquitecturaCristianaEspaolaEnLaEdadMediaSegnEl), de la Biblioteca de la Fundación Juanelo Turriano, se publicó con [CC0](https://creativecommons.org/publicdomain/zero/1.0/). Cambios: recorte de la fotografía, paso a gris, trama de imprenta suavizada y aclarado.

### Gente y protagonistas

La licencia de cada pieza se ha comprobado en la página oficial de su paquete, en https://static.makehumancommunity.org/assets/assetpacks/ .

| Recurso | Autor | Licencia | Paquete | Dónde se usa y cambios |
|---|---|---|---|---|
| Cuerpo, esqueleto y pesos | MakeHuman, incluidos en MPFB | CC0 | [MPFB](https://github.com/makehumancommunity/mpfb2/blob/master/LICENSE.md) | Todas las personas; proporciones y rasgos cambiados, solo cabeza, cuello y manos a la vista |
| Ojos `low-poly`, pestañas `eyelashes01`, cejas `eyebrow001`, `010` y `012`, pelo `short02`, `short04` y `braid01`, pieles `old_caucasian_male`, `middleage_caucasian_male`, `middleage_caucasian_female`, `young_caucasian_male`, `young_caucasian_male2`, `young_caucasian_female` y `young_caucasian_female2`, traje `male_elegantsuit01`, sombrero `fedora01` | MakeHuman | CC0 | [makehuman_system_assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) | Todas las personas; reducidos y retocados de color |
| Zapatos `toigo_mj_cloth_shoes` | Margaret Toigo (MRT) | CC0 | [shoes01](https://static.makehumancommunity.org/assets/assetpacks/shoes01.html) | Casi todas las personas y los cinco protagonistas; reducidos y retocados |
| Pantalón `toigo_wool_pants` | Margaret Toigo (MRT) | CC0 | [pants01](https://static.makehumancommunity.org/assets/assetpacks/pants01.html) | Hombres del campo de 1911 y su protagonista |
| Melena `toigo_blunt_bob_with_bangs` | Margaret Toigo (MRT) | CC0 | [hair01](https://static.makehumancommunity.org/assets/assetpacks/hair01.html) | Protagonista de 1200 |
| Piel `toigo_light_skin_male_bronze` | Margaret Toigo (MRT) | CC0 | [skins02](https://static.makehumancommunity.org/assets/assetpacks/skins02.html) | Hombres andalusíes y protagonista de 950 |
| Piel `jartur69_middleage_slavic_male_with_genitals_and_beard` | jartur69, a partir de una piel de MakeHuman | CC0 | [skins02](https://static.makehumancommunity.org/assets/assetpacks/skins02.html) | Laicos de 770 y 820, campesinos y templarios; solo cara, cuello y manos |
| **Velo `elvs_charity_veil1`** | **Elvaerwyn** | **CC BY** | [hats03](https://static.makehumancommunity.org/assets/assetpacks/hats03.html) | `mujer_velo`, andalusíes y campesinas; color, anchura y reducción |
| **Gorra `elvs_male_flat_cap1`** | **Elvaerwyn** | **CC BY 4.0** | [hats03](https://static.makehumancommunity.org/assets/assetpacks/hats03.html) | Nadie la lleva puesta; quedan sus texturas retocadas, `labrador_sombrero.jpg` y `nino_1911_sombrero.jpg` |
| **Botas `punkduck_medieval_boots`** | **punkduck** | **CC BY 4.0** | [shoes03](https://static.makehumancommunity.org/assets/assetpacks/shoes03.html) | Campesinos, pastor, cura y templarios de 1200; color y reducción |
| **Zapatos `mindfront_shoes_oxford_male`** | **Mindfront** | **CC BY 4.0** | [shoes02](https://static.makehumancommunity.org/assets/assetpacks/shoes02.html) | Gómez-Moreno, sus acompañantes y `senor`; color y reducción |
| **The 100STYLE Dataset** | **Ian Mason** | **CC BY 4.0** | https://zenodo.org/records/8127870 | Estar de pie, andar y piernas al cargar; en los protagonistas, los mismos clips que el visitante. Recortado, en bucle y adaptado a cada esqueleto |

CC BY 4.0: https://creativecommons.org/licenses/by/4.0/ . La página del paquete `hats03` escribe solo «CC-BY», sin versión; el archivo del velo, también. El de la gorra dice CC BY 4.0.

**Propio:** túnicas, faldas, mantos, casullas, tocas, turbantes, gorros, capuchas, cintos, chalecos, sombreros de ala, barbas, iris y tejido de lana; los diecisiete animales con sus movimientos, y sus texturas de vellón, pelaje y pluma; todos los útiles; los candiles y el farol; los demás gestos y el cálculo de las telas.

### Materiales de la obra y del campo

Poly Haven, CC0 (https://polyhaven.com/license). Tono igualado y sombra ancha quitada. Archivos en `epocas/obra/comun/texturas/`.

| Recurso | Autores | Uso | Archivos |
|---|---|---|---|
| [clay_plaster](https://polyhaven.com/a/clay_plaster) | Amal Kumar | Revoco | `revoco_*` |
| [thatch_roof_angled](https://polyhaven.com/a/thatch_roof_angled) | Rob Tuytel, Dimitrios Savva | Paja | `paja_*` |
| [rough_linen](https://polyhaven.com/a/rough_linen) | colormass, Rico Cilliers | Tela | `lino_*` |
| [oak_veneer_01](https://polyhaven.com/a/oak_veneer_01) | Jenelle van Heerden | Madera de roble | `roble_*` |
| [rust_coarse_01](https://polyhaven.com/a/rust_coarse_01) | Dimitrios Savva, Rico Cilliers | Hierro | `oxido_*` |
| [brown_leather](https://polyhaven.com/a/brown_leather) | Rob Tuytel | Cuero | `cuero_*` |
| [clay_floor_001](https://polyhaven.com/a/clay_floor_001) | Dimitrios Savva, Rico Cilliers | Suelo de barro y adobe | `barro_*` |

`tierra_*`, `roca_*`, `muro_*`, `madera_vieja_*`, `granito_*` y `piedra_*` son versiones de texturas de Poly Haven ya citadas en los apartados 3 y 4: `dry_ground_rocks`, `rock_boulder_dry`, `old_stone_wall`, `rough_wood`, `granite_tile_03` y `rock_surface`. La corteza de los árboles nuevos es `jolcham_oak_bark_01`.

**Propio:** el suelo rojizo (`signinum_*`), las briznas (`briznas*`), sillares, tejas, tallas, torres, murallas, casas, muebles y carro; álamos, olmos, sauces, frutales, olivos, higueras, alcornoques, retamas, vides y sus hojas; cebada, junco, nenúfar y huerta; agua, terreno y sombreadores; la luz calculada en Blender.

**Propio, en la época actual:** la mesa y el túnel de `secretos/`, sus sombreadores y su ficha. La ficha cuenta una leyenda publicada, con sus fuentes. El aspecto de la mesa y del túnel, y la forma de descubrirla, son cosa del juego; no es una pieza de Melque. El túnel usa las texturas de piedra ya citadas.

### Sonido de la noche y de las épocas

Todos modificados: recorte, filtro, nivel, mezcla o resonancia. Ninguno se grabó en Melque. Los cantos nocturnos están en `sonido/cantos/`, el fondo de la noche en `sonido/*_noche.ogg` y lo demás en `epocas/sonido/`.

Licencias: [CC0](https://creativecommons.org/publicdomain/zero/1.0/), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) y [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).

#### Hay que citar (CC BY)

| Archivos | Autor | Licencia | Original |
|---|---|---|---|
| `autillo_1` a `4` (*Otus scops*) | Fionn Ó Marcaigh | CC BY 4.0 | https://www.inaturalist.org/observations/311415332 |
| `autillo_5` | David Delon | CC BY 4.0 | https://www.inaturalist.org/observations/205292760 |
| `autillo_6` a `8` | Clément Maouche | CC BY 4.0 | https://www.inaturalist.org/observations/268988527 |
| `mochuelo_8` y `9` (*Athene noctua*) | Yves Bas | CC BY 4.0 | https://www.inaturalist.org/observations/325035330 |
| `chotacabras_1` a `4` (*Caprimulgus ruficollis*) | Jan Ebr e Ivana Ebrová | CC BY 4.0 | https://www.inaturalist.org/observations/74259291 |
| `chotacabras_5` | Oscar Hazell | CC BY 4.0 | https://www.inaturalist.org/observations/370151594 |
| `cerdo_*` (gruñidos reales de cerdos de granja, reunidos en series) | Elodie F. Briefer y otros | CC BY 4.0 | The Soundwel Database, https://zenodo.org/records/8252482 |
| `cincel_*` (pico contra roca, "Mining Pick") | spookymodem | CC BY 3.0 | https://opengameart.org/content/mining-pick |
| `rezo_bucle*` (introito "Resurrexi et adhuc tecum sum", con el salmo 138), `pater_*` ("Pater noster") y `misa_*` (colecta "Deus, qui hodierna" y poscomunión "Spiritum nobis, Domine") | The Tudor Consort, dir. Simon Ravens; grabación de John Button, catedral de San Pablo de Wellington, 1992 | CC BY 3.0 | «Giovanni Animuccia: Missa Victimae Paschali Laudes», https://freemusicarchive.org/music/The_Tudor_Consort/Giovanni_Animuccia_Missa_Victimae_Paschali_Laudes/ , bajado de https://archive.org/details/Giovanni_Animuccia_Missa_Victimae_Paschali_Laudes-7165 y https://commons.wikimedia.org/wiki/File:The_Tudor_Consort_-_05_-_Collect_-_Deus_Qui_Hodierna.ogg |

Autores de The Soundwel Database (2022): Elodie F. Briefer, Ciara C. R. Sypherd, Lisette M. C. Leliveld, Monica Padilla de la Torre, Eva R. Read, Carole Guérin, Véronique Deiss, Chloé Monestier, Jeppe H. Rasmussen, Marek Špinka, Sandra Düpjan, Alain Boissy, Andrew M. Janczak, Edna Hillmann y Céline Tallet. Artículo: https://doi.org/10.1038/s41598-022-07174-8 .

#### CC0

| Archivos | Autor | Original |
|---|---|---|
| `mochuelo_5` a `7` | Nicolás Tamargo | https://www.inaturalist.org/observations/232371579 |
| `carabo_1` y `2` (*Strix aluco*) | Joseph SARDIN | https://bigsoundbank.com/tawny-owl-1-s1763.html |
| `carabo_3` y `4` | Joseph SARDIN | https://bigsoundbank.com/owls-s0429.html |
| Noche: coro de insectos | Joseph SARDIN | https://bigsoundbank.com/campaign-at-night-1-s0110.html |
| Noche: insectos del seto | Joseph SARDIN | https://bigsoundbank.com/nocturnal-insects-4-s1470.html |
| Noche: grillos | Joseph SARDIN | https://bigsoundbank.com/countryside-3-s1911.html |
| Noche: viento y follaje | Joseph SARDIN | https://bigsoundbank.com/wind-in-shrub-s0907.html y https://bigsoundbank.com/wind-in-a-cornfield-s1097.html |
| `campana_*` | Pierre SIBANARCO | https://bigsoundbank.com/bronze-bell-1-s2703.html |
| `simandro_*` (solo el ataque) | Joseph SARDIN | https://bigsoundbank.com/gavel-1-blow-s1588.html |
| `azada_*` | Joseph SARDIN | https://bigsoundbank.com/dig-with-a-shovel-s1305.html |
| `cincel_*` (timbre del hierro) | Pablo BERGEL | https://bigsoundbank.com/anvil-1-s3589.html |
| `cincel_*` (piedras) | Joseph SARDIN | https://bigsoundbank.com/fall-of-stone-s1022.html |
| `rebano_*` | Joseph SARDIN | https://bigsoundbank.com/small-herd-of-goats-s0821.html y https://bigsoundbank.com/herd-of-300-sheep-2-s2972.html |
| `oveja_*`, y balidos de `rebano_*` | Joseph SARDIN | https://bigsoundbank.com/sheep-1-s2343.html y https://bigsoundbank.com/sheep-4-s2346.html |
| `gallina_1` a `4`, `gallinas_*` | Joseph SARDIN | https://bigsoundbank.com/hens-lays-s0978.html |
| `gallina_5` y `6`, `gallinas_*` | DenisChardonnet | https://bigsoundbank.com/henhouse-s0282.html |
| `gallo_1` | charlesdu76 | https://bigsoundbank.com/rooster-s0104.html |
| `fuego_*` | Joseph SARDIN | https://bigsoundbank.com/fireplace-5-s2857.html y https://bigsoundbank.com/big-branching-fire-1-s0987.html |
| `burro_*` | Joseph SARDIN | https://bigsoundbank.com/donkey-braying-1-s1549.html , https://bigsoundbank.com/donkey-braying-2-s1550.html y https://bigsoundbank.com/donkey-braying-3-s1551.html |
| `buey_*` (vaca) | Joseph SARDIN | https://bigsoundbank.com/cow-moos-2-s2382.html , https://bigsoundbank.com/cow-moos-3-s2383.html y https://bigsoundbank.com/cow-moos-6-s2386.html |
| `arroyo_*` | Joseph SARDIN | https://bigsoundbank.com/brooklet-s0864.html |
| `chicharra_*` | Joseph SARDIN | https://bigsoundbank.com/cicada-1-long-s2397.html |
| `moscas_*` | Joseph SARDIN | https://bigsoundbank.com/many-flies-s0822.html |

Dominio público (Public Domain Mark 1.0): `rezo_solo_*`, salmo 50, «Miserere mei, Deus», leído en latín. Lectura de la «Vulgata Clementina» hecha para LibriVox; la página no da el nombre del lector. https://archive.org/details/Vulgata_Clementina , archivo bibliasacra_065_vulgataclementina.mp3, de 26:11 a 29:03.

#### Qué es cada sonido

Todos son una **hipótesis**: no se ha encontrado ninguna fuente que documente estos sonidos en Melque.

| Sonido | Cómo está hecho | Aviso |
|---|---|---|
| Campana | Campanilla de bronce real, bajada una octava aproximadamente | No reproduce ninguna campana concreta |
| Simandro (tablilla) | **Sintetizado**: tabla de madera calculada, con el ataque real de un mazo | Ritmo inventado |
| Azada | Pala cavando tierra, algo más grave | Es una pala, no una azada |
| Cincel sobre granito | Pico contra roca, más agudo, con timbre breve de yunque y caída de piedras | **Montaje**; la grabación no dice que la roca sea granito |
| Rebaño | Cabras con cencerros, ovejas con cencerros al fondo y balidos | Montaje de rebaños actuales |
| Gallinas, gallo | Grabaciones reales; el bucle es un montaje | |
| Fuego | Chimenea y hoguera, con los chasquidos moderados | |
| Rezos y misa | Voces reales en latín, con las frases enteras: salmo 138 con su antífona, en grupo; padrenuestro cantado; colecta y poscomunión de la misa de Pascua, subiendo despacio las partes más flojas del sacerdote; salmo 50 (Miserere) leído junto a las tumbas, sin resonancia añadida al aire libre. Sin trocear ni cambiar el tono o la velocidad: recorte, filtro, ecualización, nivel, pausas y, dentro de la iglesia, algo de resonancia | Intérpretes actuales y textos del rito romano. En 770 y 820 el rito era el hispánico: no se halló una grabación libre de ese canto. No consta qué se rezaba en Melque |
| Burro, buey, cerdo | Rebuznos, mugidos de vaca y gruñidos reales; el compás de los gruñidos es nuestro | Animales actuales; ninguno es de una raza antigua |
| Arroyo, chicharra, moscas | Grabaciones reales en bucle | |

## 8. Programas

### Dentro del juego: Godot Engine 4.8

This game uses Godot Engine, available under the following license:

```text
Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md).
Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

Godot incorpora además componentes de terceros con sus propios avisos. Están todos, con los textos completos de las licencias, en el anexo. **Este archivo debe acompañar al ejecutable** cuando se comparta el juego.

Avisos que piden algunos de esos componentes:

- Portions of this software are copyright © 1996-2026 The FreeType Project (https://freetype.org). All rights reserved.
- This software is based in part on the work of the Independent JPEG Group.
- Los certificados de Mozilla (MPL 2.0) que incluye Godot pueden obtenerse en https://github.com/godotengine/godot/tree/4.8-stable/thirdparty/certs

**Icono del ejecutable:** logotipo de Godot, © 2017 Andrea Calabró, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), https://godotengine.org/press/. Sin modificar.

**Elaboración propia para este juego:** los guiones, los sombreadores, la interfaz y la redacción de los textos.

### Usados para prepararlo; no se distribuyen con el juego

| Programa | Uso | Licencia |
|---|---|---|
| [Blender 5.3.1](https://www.blender.org/) | Personaje, luz calculada, simplificación de modelos | GPL 3.0 o posterior |
| [MPFB 2.0.18](https://extensions.blender.org/add-ons/mpfb/) (Joel Palmius y colaboradores) | Creación del personaje | GPL 3.0 o posterior; recursos base, CC0 |
| [Real-ESRGAN](https://github.com/xinntao/Real-ESRGAN) (Xintao Wang), modelo `realesrgan-x4plus` | Ampliación de texturas | BSD de 3 cláusulas |
| [Real-ESRGAN ncnn Vulkan](https://github.com/xinntao/Real-ESRGAN-ncnn-vulkan) (Xintao Wang; nihui) | Programa que ejecuta el modelo | MIT |
| [Python](https://www.python.org/) con NumPy, SciPy, OpenCV, Pillow, trimesh, Embree y otras bibliotecas | Tratamiento de mallas, texturas y datos | Licencias libres propias |
| [FFmpeg](https://ffmpeg.org/) | Tratamiento del sonido | LGPL o GPL, según la compilación |

## 9. Consultado, pero no incluido en el juego

- **Fotos de Wikimedia Commons.** Sirvieron para comparar el aspecto y ajustar el color. Ninguna imagen, ni parte de ella, va en el juego. [Categoría en Commons](https://commons.wikimedia.org/wiki/Category:Church_of_Sta._Mar%C3%ADa_de_Melque_in_San_Mart%C3%ADn_de_Montalb%C3%A1n).
- **Artículos en PDF, láminas y planos publicados.** Sirvieron para la escala, los textos y la reconstrucción de las épocas. No se distribuyen ni se reproducen, salvo las dos fotografías de Vicente Lampérez citadas en el apartado 7; los planos con licencia CC BY están en el apartado 7. Las fichas del juego citan sus fuentes una a una.
- **Referencia de la escala:** J. F. Esteban Lorente, «La metrología y sus consecuencias en las iglesias de la Alta Edad Media española. I», *Artigrama* 20 (2005), pp. 215-254, [PDF](https://papiro.unizar.es/ojs/index.php/artigrama/article/download/8314/7018/28974).
- **Recursos descargados y descartados:** otras texturas, plantas, rocas (entre ellas `namaqualand_boulder_03`), cielos y sonidos, una respuesta acústica de una capilla de Aquisgrán y la Universal Animation Library de Quaternius.

## 10. Qué es real y qué se ha añadido o supuesto

Este apartado trata de «hoy». Lo de cada época pasada está dentro del juego, en la etiqueta de cada ficha y de cada escena: documentado, probable o hipótesis.

### Real

- **La forma de la iglesia.** Es el escaneo de 2018, sin arquitectura añadida ni corregida. Muestra el edificio como estaba ese año.
- **El relieve y la imagen del terreno.** Son datos del IGN; la ortofoto es de 2024.
- **La situación aproximada de caminos, edificios vecinos, tapias, árboles y rocas,** deducida de la ortofoto. Las copas y las rocas las detecta un programa y puede haber errores: una roca del juego es, en origen, una mancha clara de la imagen.
- **Los textos.** Se redactaron a partir de las publicaciones citadas en cada ficha, que también recoge los desacuerdos entre expertos.

### Calculado o estimado

- **La escala.** Se ajustó con seis cotas interiores publicadas. La diferencia mayor es de 9,4 cm. La cúpula queda en 10,99 m, frente a los «11 m» aproximados que se han publicado.
- **La orientación.** Las fuentes dan entre 61° y 67° para el eje hacia el ábside; el encaje con la ortofoto da 68° (±0,7°), que es lo que usa el juego.
- **El color.** El escaneo llevaba la luz del día en que se tomó. Se ha quitado por cálculo y se ha ajustado mirando fotos: es una aproximación, no una medición.
- **El sol de la mañana y de la tarde.** Son dos posiciones elegidas; no corresponden a un día y una hora concretos.
- **La luz artificial.** Las tiras y los focos del suelo están en el escaneo. Los proyectores altos aparecen en las fotos, pero su posición exacta y su potencia son estimadas.

### Añadido

- **El detalle muy fino de piedra y madera.** El escaneo tenía unos 3 cm por píxel. Lo más pequeño lo han creado la red neuronal que amplía las texturas, unos materiales genéricos y, en la tarima, una veta calculada. **No sirve para estudiar marcas de cantería, grietas ni desgaste.**
- **Cinco cierres de milímetros** en la malla del escaneo.
- **El faldón del borde del escaneo.** Una banda vertical une el recinto escaneado con el terreno. En la esquina noroeste cierra, con mampostería inventada, un muro que el escaneo dejó cortado.
- **El volumen de los edificios vecinos y las tapias.** La planta se trazó a mano sobre la ortofoto. Las fachadas que salen en fotos de Commons siguen esas fotos; las demás (norte, este y traseras), con sus puertas y ventanas, y las alturas de las tapias son supuestas.
- **El pavimento de la plaza.** Imita el hormigón impreso que se ve en las fotos, pero el dibujo de las losas es inventado.
- **La vegetación.** Todos los árboles son encinas genéricas hechas por programa; su especie y su altura son supuestas. La hierba se reparte al azar.
- **Las rocas y las piedras sueltas.** Las rocas grandes tienen formas calculadas, no las reales. Las piedras sueltas se reparten al azar. Proceden de un modelo de roca de Sudáfrica.
- **El límite invisible del recorrido,** a una distancia de entre 60 y 209 m del centro de la iglesia.
- **El visitante.** Es un personaje ficticio.
- **Todo el sonido.** Nada se grabó en Melque. La resonancia está calculada sobre el escaneo y ajustada a medidas acústicas publicadas de la iglesia; supone las puertas abiertas y absorciones de catálogo para madera y vidrio. Las especies de aves son verosímiles, no un censo del lugar.
- **Las marcas** de los puntos de interés, el cielo y la bruma.

## 11. Comprobaciones

Hechas el 27 de diciembre de 2026, con las épocas; la cuenta de archivos, el 30 de diciembre de 2026:

- **Archivos.** Los 2.394 archivos del juego tienen origen conocido. Ningún modelo lleva dentro un aviso de derechos ajeno.
- **Licencias.** Se han vuelto a leer en línea, una a una: 22 recursos de Poly Haven, 37 grabaciones de BigSoundBank, 28 observaciones de iNaturalist (la licencia es la del sonido, no la de la ficha), 3 grabaciones, 3 planos y otras 4 láminas de Commons, los 9 paquetes de MakeHuman, MPFB, OpenGameArt, Kenney, Zenodo, Sketchfab, Godot y la tabla de productos del SCNE. Todas son CC0 o CC BY, salvo la iglesia, CC BY-NC.
- **Godot.** Los 104 componentes y las 19 licencias que declara el propio motor 4.8 están en el anexo.

Hechas el 25 de diciembre de 2026:

- **Procedencia de las texturas.** Las de Poly Haven y la veta de la tarima se rehicieron desde la fuente citada y salieron idénticas. Las que entraron después (`old_stone_wall`, `rough_wood`, `weathered_planks` en tablas y `jolcham_oak_bark_01`) constan en el programa que las creó.
- **Procedencia de los sonidos.** Consta en los guiones que los prepararon a partir de cada original, con su ficha y su licencia.
- **Licencias.** Se leyeron de nuevo en línea las páginas o los registros oficiales de cada recurso de Poly Haven, BigSoundBank, Kenney, OpenGameArt, Zenodo, MakeHuman, MPFB, Real-ESRGAN, FFmpeg y Python; la ficha de la iglesia en Sketchfab; y las condiciones, los servicios y la tabla de productos del IGN.
- **Artículo académico.** El título y los autores del que acompaña a los datos de movimiento coinciden con el registro oficial de su DOI.

Sin comprobar o con límites:

- Los créditos de los planos de Commons dependen de lo que declaró quien los publicó. No se ha comprobado si J. I. Latorre, a quien se atribuye el dibujo de la planta de la iglesia y de las dos secciones, dio su permiso.
- La web de xeno-canto rechazó la consulta automática; su licencia se leyó en GBIF.
- Casi todos los sonidos se comprobaron solo con medidas.
- Las licencias son las que declara cada autor o plataforma. No se ha investigado si alguno publicó material ajeno.
- Las páginas de las revistas a las que llevan los DOI, las fichas web de Zenodo y la web de Blender rechazaron la consulta automática. Los datos y las licencias de Zenodo se leyeron en su servicio público, y la licencia de Blender, en su copia del código en GitHub.

## Anexo: componentes de terceros de Godot Engine 4.8

Lista y textos obtenidos del propio motor, salvo el efecto de cambio de tono, que el motor no nombra en su lista y se ha tomado de su archivo [COPYRIGHT.txt](https://github.com/godotengine/godot/blob/4.8-stable/COPYRIGHT.txt). «Expat» es el nombre que Godot da a la licencia MIT. Algunos componentes son solo de otros sistemas o del editor.

- **Godot Engine**: © 2014-present, Godot Engine contributors; © 2007-2014, Juan Linietsky, Ariel Manzur. Licencia: Expat
- **Bullet Continuous Collision Detection and Physics Library**: © 2011, Ole Kniemeyer, MAXON, www.maxon.net; © 2014-present, Godot Engine contributors; © 2007-2014, Juan Linietsky, Ariel Manzur. Licencia: Expat and Zlib
- **Bullet Continuous Collision Detection and Physics Library**: © 2003-2008, Erwin Coumans; © 2014-present, Godot Engine contributors; © 2007-2014, Juan Linietsky, Ariel Manzur. Licencia: Expat and Zlib
- **Bullet Continuous Collision Detection and Physics Library**: © 2007, Starbreeze Studios; © 2014-present, Godot Engine contributors; © 2007-2014, Juan Linietsky, Ariel Manzur. Licencia: Expat and Zlib
- **Linux AppStream Metadata File**: © 2017-2022, Rémi Verschelde. Licencia: CC0-1.0
- **Godot Engine logo**: © 2017, Andrea Calabró. Licencia: CC-BY-4.0
- **Betsy**: © 2020-2022, Matias N. Goldberg. Licencia: Expat
- **Chipmunk2D Joint Constraints**: © 2007, Scott Lembcke. Licencia: Expat
- **Open Dynamics Engine**: © 2001-2003, Russell L. Smith, Alen Ladavac, Nguyen Binh. Licencia: BSD-3-clause
- **Jolt Physics**: © 2021, Jorrit Rouwe; © 2014-present, Godot Engine contributors; © 2007-2014, Juan Linietsky, Ariel Manzur. Licencia: Expat
- **Jolt Physics**: © 2021, Jorrit Rouwe. Licencia: Expat
- **Joint Non-Local Means (JNLM) denoiser**: © 2020, Manuel Prandini; © 2014-present, Godot Engine contributors; © 2007-2014, Juan Linietsky, Ariel Manzur. Licencia: Expat
- **The Android Open Source Project**: © 2016-2020, The Android Open Source Project. Licencia: Apache-2.0
- **ProcessPhoenix**: © 2015, Jake Wharton. Licencia: Apache-2.0
- **Robert Penner's Easing Functions**: © 2001, Robert Penner; © 2014-present, Godot Engine contributors; © 2007-2014, Juan Linietsky, Ariel Manzur. Licencia: Expat
- **CozyCubeGames' trail and lines plugin**: © 2024, CozyCubeGames. Licencia: Expat
- **Audio effect pitch shift** (`servers/audio/effects/audio_effect_pitch_shift.cpp`): © 2014-present, Godot Engine contributors; © 2007-2014, Juan Linietsky, Ariel Manzur; © 1999-2015, Stephan M. Bernsee <s.bernsee [AT] zynaptiq [DOT] com>. Licencia: Expat and WOL
- **NVidia's FXAA 3.11, simplified by Simon Rodriguez**: © 2014-2015, NVIDIA CORPORATION; © 2017 Simon Rodriguez. Licencia: BSD-3-clause and Expat
- **Intel ASSAO and related files**: © 2016, Intel Corporation. Licencia: Expat
- **Temporal Anti-Aliasing resolve implementation**: © 2016, Panos Karabelas. Licencia: Expat
- **Subpixel Morphological Antialiasing**: © 2013, Jorge Jimenez; © 2013, Jose I. Echevarria; © 2013, Belen Masia; © 2013, Fernando Navarro; © 2013, Diego Gutierrez. Licencia: Expat
- **AccessKit**: © 2023, The AccessKit Authors.. Licencia: Expat
- **AMD FidelityFX Super Resolution**: © 2021, Advanced Micro Devices, Inc.. Licencia: Expat
- **AMD FidelityFX Super Resolution 2**: © 2022-2023, Advanced Micro Devices, Inc.. Licencia: Expat
- **ANGLE**: © 2018, The ANGLE Project Authors.. Licencia: BSD-3-clause
- **Arm ASTC Encoder**: © 2011-2025, Arm Limited. Licencia: Apache-2.0
- **Basis Universal**: © 2019-2025, Binomial LLC.. Licencia: Apache-2.0
- **Brotli**: © 2009, 2010, 2013-2016 by the Brotli Authors.. Licencia: Expat
- **CA certificates**: © Mozilla Contributors. Licencia: MPL-2.0
- **Clipper2**: © 2010-2025, Angus Johnson. Licencia: BSL-1.0
- **Convection Texture Tools Stand-Alone Kernels**: © 2018, Eric Lasota; © 2018, Microsoft Corp.. Licencia: Expat
- **D3D12 Memory Allocator**: © 2019-2026, Advanced Micro Devices, Inc.. Licencia: Expat
- **DirectX Headers**: © Microsoft Corporation. Licencia: Expat
- **doctest**: © 2016-2023, Viktor Kirilov. Licencia: Expat
- **dr_libs**: © 2020, David Reid. Licencia: Unlicense or MIT-0
- **Embree**: © 2009-2021 Intel Corporation. Licencia: Apache-2.0
- **ENet**: © 2002-2024, Lee Salzman. Licencia: Expat
- **etcpak**: © 2013-2026, Bartosz Taudul. Licencia: BSD-3-clause
- **DroidSans font**: © 2008, The Android Open Source Project. Licencia: Apache-2.0
- **Inter font**: © 2016, The Inter Project Authors. Licencia: OFL-1.1
- **JetBrains Mono font**: © 2020, JetBrains s.r.o.. Licencia: OFL-1.1
- **Noto Sans font**: © 2012, Google Inc.. Licencia: OFL-1.1
- **Open Sans font**: © 2020, The Open Sans Project Authors. Licencia: OFL-1.1
- **Vazirmatn font**: © 2015, The Vazirmatn Project Authors.. Licencia: OFL-1.1
- **The FreeType Project**: © 1996-2026, David Turner, Robert Wilhelm, and Werner Lemberg.. Licencia: FTL
- **GamepadMotionHelpers**: © 2020-2023, Julian "Jibb" Smart. Licencia: Expat
- **glad**: © 2013-2022, David Herberth; © 2013-2020, The Khronos Group Inc.. Licencia: CC0-1.0 and Apache-2.0
- **glslang**: © 2015-2020, Google, Inc.; © 2014-2020, The Khronos Group Inc; © 2002, NVIDIA Corporation.. Licencia: glslang
- **Graphite engine**: © 2010, SIL International. Licencia: Expat
- **Grisu2 float serialization algorithm**: © 2009, Florian Loitsch; © 2018-2023, The simdjson authors. Licencia: Expat and Apache-2.0
- **HarfBuzz text shaping library**: © 2010-2022, Google, Inc.; © 2015-2020, Ebrahim Byagowi; © 2019,2020, Facebook, Inc.; © 2012, 2015, Mozilla Foundation; © 2011, Codethink Limited; © 2008, 2010, Nokia Corporation and/or its subsidiary(-ies); © 2009, Keith Stribley; © 2011, Martin Hosken and SIL International; © 2007, Chris Wilson; © 2005-2006, 2020-2023, Behdad Esfahbod; © 2004, 2007-2010, 2013, 2021-2023, Red Hat, Inc.; © 1998-2005, David Turner and Werner Lemberg; © 2016, Igalia, S.L.; © 2022, Matthias Clasen; © 2018, 2021, Khaled Hosny; © 2018-2020, Adobe, Inc.; © 2013-2015, Alexei Podtelezhnikov. Licencia: HarfBuzz
- **International Components for Unicode**: © 1991-2026, Unicode, Inc.. Licencia: Unicode
- **libbacktrace**: © 2012-2021, Free Software Foundation, Inc.. Licencia: BSD-3-clause
- **libjpeg-turbo**: © 2009-2025, D. R. Commander; © 2015, Viktor Szathmáry.; © 1991-2020, Thomas G. Lane, Guido Vollbeding. Licencia: BSD-3-clause and IJG
- **KTX**: © 2013-2020, Mark Callow; © 2010-2020 The Khronos Group, Inc.. Licencia: Apache-2.0
- **OggVorbis**: © 2002, Xiph.org Foundation. Licencia: BSD-3-clause
- **OggVorbis**: © 2002-2020, Xiph.org Foundation. Licencia: BSD-3-clause
- **libpng**: © 1995-2026, The PNG Reference Library Authors.; © 2018-2026, Cosmin Truta.; © 2000-2002, 2004, 2006-2018 Glenn Randers-Pehrson.; © 1996-1997, Andreas Dilger.; © 1995-1996, Guy Eric Schalnat, Group 42, Inc.. Licencia: Zlib
- **OggTheora**: © 2002-2009, Xiph.org Foundation. Licencia: BSD-3-clause
- **WebP codec**: © 2010, Google Inc.. Licencia: BSD-3-clause
- **Manifold**: © 2020-2026, The Manifold Authors. Licencia: Apache-2.0
- **Mbed TLS**: © The Mbed TLS Contributors. Licencia: Apache-2.0
- **meshoptimizer**: © 2016-2026, Arseny Kapoulkine. Licencia: Expat
- **metal-cpp**: © 2024, Apple Inc.. Licencia: Apache-2.0
- **mingw-std-threads**: © 2016, Mega Limited. Licencia: BSD-2-clause
- **MiniUPnP Project**: © 2005-2025, Thomas Bernard. Licencia: BSD-3-clause
- **MiniZip**: © 1998-2026, Gilles Vollant; © 2007-2008, Even Rouault; © 2009-2010, Mathias Svensson. Licencia: Zlib
- **bcdec**: © 2022, Sergii Kudlai. Licencia: Unlicense or Expat
- **Fast Filtering of Reflection Probes**: © 2016, Activision Publishing, Inc.. Licencia: Expat
- **FastLZ**: © 2005-2020, Ariya Hidayat. Licencia: Expat
- **FastNoise Lite**: © 2023, Jordan Peck and contributors. Licencia: Expat
- **libjingle**: © 2012-2013, Google Inc.. Licencia: BSD-3-clause
- **NVIDIA NVAPI (minimal excerpt)**: © 2019-2022, NVIDIA Corporation. Licencia: Expat
- **OK Lab color space**: © 2021, Björn Ottosson. Licencia: Expat
- **Minimal PCG32 implementation**: © 2014, M.E. O'Neill. Licencia: Apache-2.0
- **PolyPartition / Triangulator**: © 2011-2021, Ivan Fratric and contributors. Licencia: Expat
- **Quite OK Audio Format**: © 2023, Dominic Szablewski. Licencia: Expat
- **r128 library**: © Alan Hickman. Licencia: Unlicense
- **SMAZ**: © 2006-2009, Salvatore Sanfilippo. Licencia: BSD-3-clause
- **SMOL-V**: © 2016-2024, Aras Pranckevicius. Licencia: Unlicense or Expat
- **stb libraries**: © Sean Barrett. Licencia: Unlicense or Expat
- **YUV2RGB**: © 2008-2011, Robin Watts. Licencia: BSD-2-clause
- **Multi-channel signed distance field generator**: © 2014-2025, Viktor Chlumsky. Licencia: Expat
- **OffsetAllocator**: © 2023, Sebastian Aaltonen. Licencia: Expat
- **OpenXR Loader**: © 2020-2026, The Khronos Group Inc.. Licencia: Apache-2.0
- **PCRE2**: © 1997-2007, University of Cambridge; © 2007-2024, Philip Hazel; © 2009-2024, Zoltan Herczeg. Licencia: BSD-3-clause
- **re-spirv**: © 2024, renderbag and contributors. Licencia: Expat
- **Recast**: © 2009, Mikko Mononen. Licencia: Zlib
- **RVO2**: © 2016, University of North Carolina at Chapel Hill. Licencia: Apache-2.0
- **SDL**: © 1997-2026, Sam Lantinga. Licencia: Zlib
- **hidapi**: © 2010, Alan Ott, Signal 11 Software. Licencia: BSD-3-clause
- **SPIRV-Cross**: © 2015-2021, Arm Limited. Licencia: Apache-2.0 or Expat
- **SPIRV-Headers**: © 2015-2024, The Khronos Group Inc.. Licencia: Expat
- **SPIRV-Reflect**: © 2017-2022, Google Inc.. Licencia: Apache-2.0
- **Swappy**: © 2019, The Android Open Source Project. Licencia: Apache-2.0
- **ThorVG**: © 2020-2026, The ThorVG Project. Licencia: Expat
- **TinyEXR**: © 2014-2021, Syoyo Fujita; © 2002, Industrial Light & Magic, a division of Lucas Digital Ltd. LLC. Licencia: BSD-3-clause
- **ufbx**: © 2020, Samuli Raivio. Licencia: Expat
- **V-HACD**: © 2011, Khaled Mamou; © 2003-2009, Erwin Coumans. Licencia: BSD-3-clause
- **volk**: © 2018-2025, Arseny Kapoulkine. Licencia: Expat
- **Vulkan Headers**: © 2015-2025, The Khronos Group Inc.; © 2015-2025, Valve Corporation; © 2015-2025, LunarG, Inc.. Licencia: Apache-2.0
- **Vulkan Memory Allocator**: © 2017-2025, Advanced Micro Devices, Inc.. Licencia: Expat
- **Wayland core protocol**: © 2008-2012, Kristian Høgsberg; © 2010-2012, Intel Corporation; © 2011, Benjamin Franzke; © 2012, Collabora, Ltd.. Licencia: Expat
- **Wayland protocols**: © 2008-2013, Kristian Høgsberg; © 2010-2013, Intel Corporation; © 2013, Rafael Antognolli; © 2013, Jasper St. Pierre; © 2014, Jonas Ådahl; © 2014, Jason Ekstrand; © 2014-2015, Collabora, Ltd.; © 2015, Red Hat Inc.. Licencia: Expat
- **Mesa Wayland protocols**: © 2008-2011, Kristian Høgsberg; © 2010-2011, Intel Corporation. Licencia: X11
- **Wslay**: © 2011, 2012, 2015, Tatsuhiro Tsujikawa. Licencia: Expat
- **xatlas**: © 2018-2020, Jonathan Young; © 2013, Thekla, Inc; © 2006, NVIDIA Corporation, Ignacio Castano. Licencia: Expat
- **zlib**: © 1995-2026, Jean-loup Gailly and Mark Adler. Licencia: Zlib
- **Zstandard**: © Meta Platforms, Inc. and affiliates.. Licencia: BSD-3-clause

### Textos de las licencias

#### Apache-2.0

~~~~text
Apache License
Version 2.0, January 2004
http://www.apache.org/licenses/

TERMS AND CONDITIONS FOR USE, REPRODUCTION, AND DISTRIBUTION

1. Definitions.

"License" shall mean the terms and conditions for use, reproduction,
and distribution as defined by Sections 1 through 9 of this document.

"Licensor" shall mean the copyright owner or entity authorized by
the copyright owner that is granting the License.

"Legal Entity" shall mean the union of the acting entity and all
other entities that control, are controlled by, or are under common
control with that entity. For the purposes of this definition,
"control" means (i) the power, direct or indirect, to cause the
direction or management of such entity, whether by contract or
otherwise, or (ii) ownership of fifty percent (50%) or more of the
outstanding shares, or (iii) beneficial ownership of such entity.

"You" (or "Your") shall mean an individual or Legal Entity
exercising permissions granted by this License.

"Source" form shall mean the preferred form for making modifications,
including but not limited to software source code, documentation
source, and configuration files.

"Object" form shall mean any form resulting from mechanical
transformation or translation of a Source form, including but
not limited to compiled object code, generated documentation,
and conversions to other media types.

"Work" shall mean the work of authorship, whether in Source or
Object form, made available under the License, as indicated by a
copyright notice that is included in or attached to the work
(an example is provided in the Appendix below).

"Derivative Works" shall mean any work, whether in Source or Object
form, that is based on (or derived from) the Work and for which the
editorial revisions, annotations, elaborations, or other modifications
represent, as a whole, an original work of authorship. For the purposes
of this License, Derivative Works shall not include works that remain
separable from, or merely link (or bind by name) to the interfaces of,
the Work and Derivative Works thereof.

"Contribution" shall mean any work of authorship, including
the original version of the Work and any modifications or additions
to that Work or Derivative Works thereof, that is intentionally
submitted to Licensor for inclusion in the Work by the copyright owner
or by an individual or Legal Entity authorized to submit on behalf of
the copyright owner. For the purposes of this definition, "submitted"
means any form of electronic, verbal, or written communication sent
to the Licensor or its representatives, including but not limited to
communication on electronic mailing lists, source code control systems,
and issue tracking systems that are managed by, or on behalf of, the
Licensor for the purpose of discussing and improving the Work, but
excluding communication that is conspicuously marked or otherwise
designated in writing by the copyright owner as "Not a Contribution."

"Contributor" shall mean Licensor and any individual or Legal Entity
on behalf of whom a Contribution has been received by Licensor and
subsequently incorporated within the Work.

2. Grant of Copyright License. Subject to the terms and conditions of
this License, each Contributor hereby grants to You a perpetual,
worldwide, non-exclusive, no-charge, royalty-free, irrevocable
copyright license to reproduce, prepare Derivative Works of,
publicly display, publicly perform, sublicense, and distribute the
Work and such Derivative Works in Source or Object form.

3. Grant of Patent License. Subject to the terms and conditions of
this License, each Contributor hereby grants to You a perpetual,
worldwide, non-exclusive, no-charge, royalty-free, irrevocable
(except as stated in this section) patent license to make, have made,
use, offer to sell, sell, import, and otherwise transfer the Work,
where such license applies only to those patent claims licensable
by such Contributor that are necessarily infringed by their
Contribution(s) alone or by combination of their Contribution(s)
with the Work to which such Contribution(s) was submitted. If You
institute patent litigation against any entity (including a
cross-claim or counterclaim in a lawsuit) alleging that the Work
or a Contribution incorporated within the Work constitutes direct
or contributory patent infringement, then any patent licenses
granted to You under this License for that Work shall terminate
as of the date such litigation is filed.

4. Redistribution. You may reproduce and distribute copies of the
Work or Derivative Works thereof in any medium, with or without
modifications, and in Source or Object form, provided that You
meet the following conditions:

(a) You must give any other recipients of the Work or
Derivative Works a copy of this License; and

(b) You must cause any modified files to carry prominent notices
stating that You changed the files; and

(c) You must retain, in the Source form of any Derivative Works
that You distribute, all copyright, patent, trademark, and
attribution notices from the Source form of the Work,
excluding those notices that do not pertain to any part of
the Derivative Works; and

(d) If the Work includes a "NOTICE" text file as part of its
distribution, then any Derivative Works that You distribute must
include a readable copy of the attribution notices contained
within such NOTICE file, excluding those notices that do not
pertain to any part of the Derivative Works, in at least one
of the following places: within a NOTICE text file distributed
as part of the Derivative Works; within the Source form or
documentation, if provided along with the Derivative Works; or,
within a display generated by the Derivative Works, if and
wherever such third-party notices normally appear. The contents
of the NOTICE file are for informational purposes only and
do not modify the License. You may add Your own attribution
notices within Derivative Works that You distribute, alongside
or as an addendum to the NOTICE text from the Work, provided
that such additional attribution notices cannot be construed
as modifying the License.

You may add Your own copyright statement to Your modifications and
may provide additional or different license terms and conditions
for use, reproduction, or distribution of Your modifications, or
for any such Derivative Works as a whole, provided Your use,
reproduction, and distribution of the Work otherwise complies with
the conditions stated in this License.

5. Submission of Contributions. Unless You explicitly state otherwise,
any Contribution intentionally submitted for inclusion in the Work
by You to the Licensor shall be under the terms and conditions of
this License, without any additional terms or conditions.
Notwithstanding the above, nothing herein shall supersede or modify
the terms of any separate license agreement you may have executed
with Licensor regarding such Contributions.

6. Trademarks. This License does not grant permission to use the trade
names, trademarks, service marks, or product names of the Licensor,
except as required for reasonable and customary use in describing the
origin of the Work and reproducing the content of the NOTICE file.

7. Disclaimer of Warranty. Unless required by applicable law or
agreed to in writing, Licensor provides the Work (and each
Contributor provides its Contributions) on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or
implied, including, without limitation, any warranties or conditions
of TITLE, NON-INFRINGEMENT, MERCHANTABILITY, or FITNESS FOR A
PARTICULAR PURPOSE. You are solely responsible for determining the
appropriateness of using or redistributing the Work and assume any
risks associated with Your exercise of permissions under this License.

8. Limitation of Liability. In no event and under no legal theory,
whether in tort (including negligence), contract, or otherwise,
unless required by applicable law (such as deliberate and grossly
negligent acts) or agreed to in writing, shall any Contributor be
liable to You for damages, including any direct, indirect, special,
incidental, or consequential damages of any character arising as a
result of this License or out of the use or inability to use the
Work (including but not limited to damages for loss of goodwill,
work stoppage, computer failure or malfunction, or any and all
other commercial damages or losses), even if such Contributor
has been advised of the possibility of such damages.

9. Accepting Warranty or Additional Liability. While redistributing
the Work or Derivative Works thereof, You may choose to offer,
and charge a fee for, acceptance of support, warranty, indemnity,
or other liability obligations and/or rights consistent with this
License. However, in accepting such obligations, You may act only
on Your own behalf and on Your sole responsibility, not on behalf
of any other Contributor, and only if You agree to indemnify,
defend, and hold each Contributor harmless for any liability
incurred by, or claims asserted against, such Contributor by reason
of your accepting any such warranty or additional liability.

END OF TERMS AND CONDITIONS

APPENDIX: How to apply the Apache License to your work.

To apply the Apache License to your work, attach the following
boilerplate notice, with the fields enclosed by brackets "[]"
replaced with your own identifying information. (Don't include
the brackets!)  The text should be enclosed in the appropriate
comment syntax for the file format. We also recommend that a
file or class name and description of purpose be included on the
same "printed page" as the copyright notice for easier
identification within third-party archives.

Copyright [yyyy] [name of copyright owner]

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
~~~~

#### BSD-2-clause

~~~~text
Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

* Redistributions of source code must retain the above copyright notice, this
list of conditions and the following disclaimer.

* Redistributions in binary form must reproduce the above copyright notice,
this list of conditions and the following disclaimer in the documentation
and/or other materials provided with the distribution.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
~~~~

#### BSD-3-clause

~~~~text
Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions
are met:

1. Redistributions of source code must retain the above copyright
notice, this list of conditions and the following disclaimer.

2. Redistributions in binary form must reproduce the above copyright
notice, this list of conditions and the following disclaimer in the
documentation and/or other materials provided with the distribution.

3. Neither the name of the copyright holder nor the names of its
contributors may be used to endorse or promote products derived from
this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE REGENTS AND CONTRIBUTORS ``AS IS'' AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
ARE DISCLAIMED.  IN NO EVENT SHALL THE REGENTS OR CONTRIBUTORS BE LIABLE
FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS
OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION)
HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT
LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY
OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF
SUCH DAMAGE.
~~~~

#### BSL-1.0

~~~~text
Boost Software License - Version 1.0 - August 17th, 2003

Permission is hereby granted, free of charge, to any person or organization
obtaining a copy of the software and accompanying documentation covered by
this license (the "Software") to use, reproduce, display, distribute,
execute, and transmit the Software, and to prepare derivative works of the
Software, and to permit third-parties to whom the Software is furnished to
do so, all subject to the following:

The copyright notices in the Software and this entire statement, including
the above license grant, this restriction and the following disclaimer,
must be included in all copies of the Software, in whole or in part, and
all derivative works of the Software, unless such copies or derivative
works are solely in the form of machine-executable object code generated by
a source language processor.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE, TITLE AND NON-INFRINGEMENT. IN NO EVENT
SHALL THE COPYRIGHT HOLDERS OR ANYONE DISTRIBUTING THE SOFTWARE BE LIABLE
FOR ANY DAMAGES OR OTHER LIABILITY, WHETHER IN CONTRACT, TORT OR OTHERWISE,
ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
DEALINGS IN THE SOFTWARE.
~~~~

#### CC-BY-4.0

~~~~text
Creative Commons Attribution 4.0 International Public License

By exercising the Licensed Rights (defined below), You accept and agree
to be bound by the terms and conditions of this Creative Commons
Attribution 4.0 International Public License ("Public
License"). To the extent this Public License may be interpreted as a
contract, You are granted the Licensed Rights in consideration of Your
acceptance of these terms and conditions, and the Licensor grants You
such rights in consideration of benefits the Licensor receives from
making the Licensed Material available under these terms and
conditions.

Section 1 -- Definitions.

a. Adapted Material means material subject to Copyright and Similar
Rights that is derived from or based upon the Licensed Material
and in which the Licensed Material is translated, altered,
arranged, transformed, or otherwise modified in a manner requiring
permission under the Copyright and Similar Rights held by the
Licensor. For purposes of this Public License, where the Licensed
Material is a musical work, performance, or sound recording,
Adapted Material is always produced where the Licensed Material is
synched in timed relation with a moving image.

b. Adapter's License means the license You apply to Your Copyright
and Similar Rights in Your contributions to Adapted Material in
accordance with the terms and conditions of this Public License.

c. Copyright and Similar Rights means copyright and/or similar rights
closely related to copyright including, without limitation,
performance, broadcast, sound recording, and Sui Generis Database
Rights, without regard to how the rights are labeled or
categorized. For purposes of this Public License, the rights
specified in Section 2(b)(1)-(2) are not Copyright and Similar
Rights.

d. Effective Technological Measures means those measures that, in the
absence of proper authority, may not be circumvented under laws
fulfilling obligations under Article 11 of the WIPO Copyright
Treaty adopted on December 20, 1996, and/or similar international
agreements.

e. Exceptions and Limitations means fair use, fair dealing, and/or
any other exception or limitation to Copyright and Similar Rights
that applies to Your use of the Licensed Material.

f. Licensed Material means the artistic or literary work, database,
or other material to which the Licensor applied this Public
License.

g. Licensed Rights means the rights granted to You subject to the
terms and conditions of this Public License, which are limited to
all Copyright and Similar Rights that apply to Your use of the
Licensed Material and that the Licensor has authority to license.

h. Licensor means the individual(s) or entity(ies) granting rights
under this Public License.

i. Share means to provide material to the public by any means or
process that requires permission under the Licensed Rights, such
as reproduction, public display, public performance, distribution,
dissemination, communication, or importation, and to make material
available to the public including in ways that members of the
public may access the material from a place and at a time
individually chosen by them.

j. Sui Generis Database Rights means rights other than copyright
resulting from Directive 96/9/EC of the European Parliament and of
the Council of 11 March 1996 on the legal protection of databases,
as amended and/or succeeded, as well as other essentially
equivalent rights anywhere in the world.

k. You means the individual or entity exercising the Licensed Rights
under this Public License. Your has a corresponding meaning.

Section 2 -- Scope.

a. License grant.

1. Subject to the terms and conditions of this Public License,
the Licensor hereby grants You a worldwide, royalty-free,
non-sublicensable, non-exclusive, irrevocable license to
exercise the Licensed Rights in the Licensed Material to:

a. reproduce and Share the Licensed Material, in whole or
in part; and

b. produce, reproduce, and Share Adapted Material.

2. Exceptions and Limitations. For the avoidance of doubt, where
Exceptions and Limitations apply to Your use, this Public
License does not apply, and You do not need to comply with
its terms and conditions.

3. Term. The term of this Public License is specified in Section
6(a).

4. Media and formats; technical modifications allowed. The
Licensor authorizes You to exercise the Licensed Rights in
all media and formats whether now known or hereafter created,
and to make technical modifications necessary to do so. The
Licensor waives and/or agrees not to assert any right or
authority to forbid You from making technical modifications
necessary to exercise the Licensed Rights, including
technical modifications necessary to circumvent Effective
Technological Measures. For purposes of this Public License,
simply making modifications authorized by this Section 2(a)
(4) never produces Adapted Material.

5. Downstream recipients.

a. Offer from the Licensor -- Licensed Material. Every
recipient of the Licensed Material automatically
receives an offer from the Licensor to exercise the
Licensed Rights under the terms and conditions of this
Public License.

b. No downstream restrictions. You may not offer or impose
any additional or different terms or conditions on, or
apply any Effective Technological Measures to, the
Licensed Material if doing so restricts exercise of the
Licensed Rights by any recipient of the Licensed
Material.

6. No endorsement. Nothing in this Public License constitutes or
may be construed as permission to assert or imply that You
are, or that Your use of the Licensed Material is, connected
with, or sponsored, endorsed, or granted official status by,
the Licensor or others designated to receive attribution as
provided in Section 3(a)(1)(A)(i).

b. Other rights.

1. Moral rights, such as the right of integrity, are not
licensed under this Public License, nor are publicity,
privacy, and/or other similar personality rights; however, to
the extent possible, the Licensor waives and/or agrees not to
assert any such rights held by the Licensor to the limited
extent necessary to allow You to exercise the Licensed
Rights, but not otherwise.

2. Patent and trademark rights are not licensed under this
Public License.

3. To the extent possible, the Licensor waives any right to
collect royalties from You for the exercise of the Licensed
Rights, whether directly or through a collecting society
under any voluntary or waivable statutory or compulsory
licensing scheme. In all other cases the Licensor expressly
reserves any right to collect such royalties.

Section 3 -- License Conditions.

Your exercise of the Licensed Rights is expressly made subject to the
following conditions.

a. Attribution.

1. If You Share the Licensed Material (including in modified
form), You must:

a. retain the following if it is supplied by the Licensor
with the Licensed Material:

i. identification of the creator(s) of the Licensed
Material and any others designated to receive
attribution, in any reasonable manner requested by
the Licensor (including by pseudonym if
designated);

ii. a copyright notice;

iii. a notice that refers to this Public License;

iv. a notice that refers to the disclaimer of
warranties;

v. a URI or hyperlink to the Licensed Material to the
extent reasonably practicable;

b. indicate if You modified the Licensed Material and
retain an indication of any previous modifications; and

c. indicate the Licensed Material is licensed under this
Public License, and include the text of, or the URI or
hyperlink to, this Public License.

2. You may satisfy the conditions in Section 3(a)(1) in any
reasonable manner based on the medium, means, and context in
which You Share the Licensed Material. For example, it may be
reasonable to satisfy the conditions by providing a URI or
hyperlink to a resource that includes the required
information.

3. If requested by the Licensor, You must remove any of the
information required by Section 3(a)(1)(A) to the extent
reasonably practicable.

4. If You Share Adapted Material You produce, the Adapter's
License You apply must not prevent recipients of the Adapted
Material from complying with this Public License.

Section 4 -- Sui Generis Database Rights.

Where the Licensed Rights include Sui Generis Database Rights that
apply to Your use of the Licensed Material:

a. for the avoidance of doubt, Section 2(a)(1) grants You the right
to extract, reuse, reproduce, and Share all or a substantial
portion of the contents of the database;

b. if You include all or a substantial portion of the database
contents in a database in which You have Sui Generis Database
Rights, then the database in which You have Sui Generis Database
Rights (but not its individual contents) is Adapted Material; and

c. You must comply with the conditions in Section 3(a) if You Share
all or a substantial portion of the contents of the database.

For the avoidance of doubt, this Section 4 supplements and does not
replace Your obligations under this Public License where the Licensed
Rights include other Copyright and Similar Rights.

Section 5 -- Disclaimer of Warranties and Limitation of Liability.

a. UNLESS OTHERWISE SEPARATELY UNDERTAKEN BY THE LICENSOR, TO THE
EXTENT POSSIBLE, THE LICENSOR OFFERS THE LICENSED MATERIAL AS-IS
AND AS-AVAILABLE, AND MAKES NO REPRESENTATIONS OR WARRANTIES OF
ANY KIND CONCERNING THE LICENSED MATERIAL, WHETHER EXPRESS,
IMPLIED, STATUTORY, OR OTHER. THIS INCLUDES, WITHOUT LIMITATION,
WARRANTIES OF TITLE, MERCHANTABILITY, FITNESS FOR A PARTICULAR
PURPOSE, NON-INFRINGEMENT, ABSENCE OF LATENT OR OTHER DEFECTS,
ACCURACY, OR THE PRESENCE OR ABSENCE OF ERRORS, WHETHER OR NOT
KNOWN OR DISCOVERABLE. WHERE DISCLAIMERS OF WARRANTIES ARE NOT
ALLOWED IN FULL OR IN PART, THIS DISCLAIMER MAY NOT APPLY TO YOU.

b. TO THE EXTENT POSSIBLE, IN NO EVENT WILL THE LICENSOR BE LIABLE
TO YOU ON ANY LEGAL THEORY (INCLUDING, WITHOUT LIMITATION,
NEGLIGENCE) OR OTHERWISE FOR ANY DIRECT, SPECIAL, INDIRECT,
INCIDENTAL, CONSEQUENTIAL, PUNITIVE, EXEMPLARY, OR OTHER LOSSES,
COSTS, EXPENSES, OR DAMAGES ARISING OUT OF THIS PUBLIC LICENSE OR
USE OF THE LICENSED MATERIAL, EVEN IF THE LICENSOR HAS BEEN
ADVISED OF THE POSSIBILITY OF SUCH LOSSES, COSTS, EXPENSES, OR
DAMAGES. WHERE A LIMITATION OF LIABILITY IS NOT ALLOWED IN FULL OR
IN PART, THIS LIMITATION MAY NOT APPLY TO YOU.

c. The disclaimer of warranties and limitation of liability provided
above shall be interpreted in a manner that, to the extent
possible, most closely approximates an absolute disclaimer and
waiver of all liability.

Section 6 -- Term and Termination.

a. This Public License applies for the term of the Copyright and
Similar Rights licensed here. However, if You fail to comply with
this Public License, then Your rights under this Public License
terminate automatically.

b. Where Your right to use the Licensed Material has terminated under
Section 6(a), it reinstates:

1. automatically as of the date the violation is cured, provided
it is cured within 30 days of Your discovery of the
violation; or

2. upon express reinstatement by the Licensor.

For the avoidance of doubt, this Section 6(b) does not affect any
right the Licensor may have to seek remedies for Your violations
of this Public License.

c. For the avoidance of doubt, the Licensor may also offer the
Licensed Material under separate terms or conditions or stop
distributing the Licensed Material at any time; however, doing so
will not terminate this Public License.

d. Sections 1, 5, 6, 7, and 8 survive termination of this Public
License.

Section 7 -- Other Terms and Conditions.

a. The Licensor shall not be bound by any additional or different
terms or conditions communicated by You unless expressly agreed.

b. Any arrangements, understandings, or agreements regarding the
Licensed Material not stated herein are separate from and
independent of the terms and conditions of this Public License.

Section 8 -- Interpretation.

a. For the avoidance of doubt, this Public License does not, and
shall not be interpreted to, reduce, limit, restrict, or impose
conditions on any use of the Licensed Material that could lawfully
be made without permission under this Public License.

b. To the extent possible, if any provision of this Public License is
deemed unenforceable, it shall be automatically reformed to the
minimum extent necessary to make it enforceable. If the provision
cannot be reformed, it shall be severed from this Public License
without affecting the enforceability of the remaining terms and
conditions.

c. No term or condition of this Public License will be waived and no
failure to comply consented to unless expressly agreed to by the
Licensor.

d. Nothing in this Public License constitutes or may be interpreted
as a limitation upon, or waiver of, any privileges and immunities
that apply to the Licensor or You, including from the legal
processes of any jurisdiction or authority.
~~~~

#### CC0-1.0

~~~~text
CC0 1.0 Universal

Statement of Purpose

The laws of most jurisdictions throughout the world automatically confer
exclusive Copyright and Related Rights (defined below) upon the creator and
subsequent owner(s) (each and all, an "owner") of an original work of
authorship and/or a database (each, a "Work").

Certain owners wish to permanently relinquish those rights to a Work for the
purpose of contributing to a commons of creative, cultural and scientific
works ("Commons") that the public can reliably and without fear of later
claims of infringement build upon, modify, incorporate in other works, reuse
and redistribute as freely as possible in any form whatsoever and for any
purposes, including without limitation commercial purposes. These owners may
contribute to the Commons to promote the ideal of a free culture and the
further production of creative, cultural and scientific works, or to gain
reputation or greater distribution for their Work in part through the use and
efforts of others.

For these and/or other purposes and motivations, and without any expectation
of additional consideration or compensation, the person associating CC0 with a
Work (the "Affirmer"), to the extent that he or she is an owner of Copyright
and Related Rights in the Work, voluntarily elects to apply CC0 to the Work
and publicly distribute the Work under its terms, with knowledge of his or her
Copyright and Related Rights in the Work and the meaning and intended legal
effect of CC0 on those rights.

1. Copyright and Related Rights. A Work made available under CC0 may be
protected by copyright and related or neighboring rights ("Copyright and
Related Rights"). Copyright and Related Rights include, but are not limited
to, the following:

i. the right to reproduce, adapt, distribute, perform, display, communicate,
and translate a Work;

ii. moral rights retained by the original author(s) and/or performer(s);

iii. publicity and privacy rights pertaining to a person's image or likeness
depicted in a Work;

iv. rights protecting against unfair competition in regards to a Work,
subject to the limitations in paragraph 4(a), below;

v. rights protecting the extraction, dissemination, use and reuse of data in
a Work;

vi. database rights (such as those arising under Directive 96/9/EC of the
European Parliament and of the Council of 11 March 1996 on the legal
protection of databases, and under any national implementation thereof,
including any amended or successor version of such directive); and

vii. other similar, equivalent or corresponding rights throughout the world
based on applicable law or treaty, and any national implementations thereof.

2. Waiver. To the greatest extent permitted by, but not in contravention of,
applicable law, Affirmer hereby overtly, fully, permanently, irrevocably and
unconditionally waives, abandons, and surrenders all of Affirmer's Copyright
and Related Rights and associated claims and causes of action, whether now
known or unknown (including existing as well as future claims and causes of
action), in the Work (i) in all territories worldwide, (ii) for the maximum
duration provided by applicable law or treaty (including future time
extensions), (iii) in any current or future medium and for any number of
copies, and (iv) for any purpose whatsoever, including without limitation
commercial, advertising or promotional purposes (the "Waiver"). Affirmer makes
the Waiver for the benefit of each member of the public at large and to the
detriment of Affirmer's heirs and successors, fully intending that such Waiver
shall not be subject to revocation, rescission, cancellation, termination, or
any other legal or equitable action to disrupt the quiet enjoyment of the Work
by the public as contemplated by Affirmer's express Statement of Purpose.

3. Public License Fallback. Should any part of the Waiver for any reason be
judged legally invalid or ineffective under applicable law, then the Waiver
shall be preserved to the maximum extent permitted taking into account
Affirmer's express Statement of Purpose. In addition, to the extent the Waiver
is so judged Affirmer hereby grants to each affected person a royalty-free,
non transferable, non sublicensable, non exclusive, irrevocable and
unconditional license to exercise Affirmer's Copyright and Related Rights in
the Work (i) in all territories worldwide, (ii) for the maximum duration
provided by applicable law or treaty (including future time extensions), (iii)
in any current or future medium and for any number of copies, and (iv) for any
purpose whatsoever, including without limitation commercial, advertising or
promotional purposes (the "License"). The License shall be deemed effective as
of the date CC0 was applied by Affirmer to the Work. Should any part of the
License for any reason be judged legally invalid or ineffective under
applicable law, such partial invalidity or ineffectiveness shall not
invalidate the remainder of the License, and in such case Affirmer hereby
affirms that he or she will not (i) exercise any of his or her remaining
Copyright and Related Rights in the Work or (ii) assert any associated claims
and causes of action with respect to the Work, in either case contrary to
Affirmer's express Statement of Purpose.

4. Limitations and Disclaimers.

a. No trademark or patent rights held by Affirmer are waived, abandoned,
surrendered, licensed or otherwise affected by this document.

b. Affirmer offers the Work as-is and makes no representations or warranties
of any kind concerning the Work, express, implied, statutory or otherwise,
including without limitation warranties of title, merchantability, fitness
for a particular purpose, non infringement, or the absence of latent or
other defects, accuracy, or the present or absence of errors, whether or not
discoverable, all to the greatest extent permissible under applicable law.

c. Affirmer disclaims responsibility for clearing rights of other persons
that may apply to the Work or any use thereof, including without limitation
any person's Copyright and Related Rights in the Work. Further, Affirmer
disclaims responsibility for obtaining any necessary consents, permissions
or other rights required for any use of the Work.

d. Affirmer understands and acknowledges that Creative Commons is not a
party to this document and has no duty or obligation with respect to this
CC0 or use of the Work.
~~~~

#### Expat

~~~~text
Permission is hereby granted, free of charge, to any person obtaining
a copy of this software and associated documentation files (the
"Software"), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to
the following conditions:

The above copyright notice and this permission notice shall be
included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
~~~~

#### FTL

~~~~text
The FreeType Project LICENSE
----------------------------

2006-Jan-27

Copyright 1996-2002, 2006 by
David Turner, Robert Wilhelm, and Werner Lemberg



Introduction
============

The FreeType  Project is distributed in  several archive packages;
some of them may contain, in addition to the FreeType font engine,
various tools and  contributions which rely on, or  relate to, the
FreeType Project.

This  license applies  to all  files found  in such  packages, and
which do not  fall under their own explicit  license.  The license
affects  thus  the  FreeType   font  engine,  the  test  programs,
documentation and makefiles, at the very least.

This  license   was  inspired  by  the  BSD,   Artistic,  and  IJG
(Independent JPEG  Group) licenses, which  all encourage inclusion
and  use of  free  software in  commercial  and freeware  products
alike.  As a consequence, its main points are that:

o We don't promise that this software works. However, we will be
interested in any kind of bug reports. (`as is' distribution)

o You can  use this software for whatever you  want, in parts or
full form, without having to pay us. (`royalty-free' usage)

o You may not pretend that  you wrote this software.  If you use
it, or  only parts of it,  in a program,  you must acknowledge
somewhere  in  your  documentation  that  you  have  used  the
FreeType code. (`credits')

We  specifically  permit  and  encourage  the  inclusion  of  this
software, with  or without modifications,  in commercial products.
We  disclaim  all warranties  covering  The  FreeType Project  and
assume no liability related to The FreeType Project.


Finally,  many  people  asked  us  for  a  preferred  form  for  a
credit/disclaimer to use in compliance with this license.  We thus
encourage you to use the following text:

"""
Portions of this software are copyright © <year> The FreeType
Project (https://freetype.org).  All rights reserved.
"""

Please replace <year> with the value from the FreeType version you
actually use.


Legal Terms
===========

0. Definitions
--------------

Throughout this license,  the terms `package', `FreeType Project',
and  `FreeType  archive' refer  to  the  set  of files  originally
distributed  by the  authors  (David Turner,  Robert Wilhelm,  and
Werner Lemberg) as the `FreeType Project', be they named as alpha,
beta or final release.

`You' refers to  the licensee, or person using  the project, where
`using' is a generic term including compiling the project's source
code as  well as linking it  to form a  `program' or `executable'.
This  program is  referred to  as  `a program  using the  FreeType
engine'.

This  license applies  to all  files distributed  in  the original
FreeType  Project,   including  all  source   code,  binaries  and
documentation,  unless  otherwise  stated   in  the  file  in  its
original, unmodified form as  distributed in the original archive.
If you are  unsure whether or not a particular  file is covered by
this license, you must contact us to verify this.

The FreeType  Project is copyright (C) 1996-2000  by David Turner,
Robert Wilhelm, and Werner Lemberg.  All rights reserved except as
specified below.

1. No Warranty
--------------

THE FREETYPE PROJECT  IS PROVIDED `AS IS' WITHOUT  WARRANTY OF ANY
KIND, EITHER  EXPRESS OR IMPLIED,  INCLUDING, BUT NOT  LIMITED TO,
WARRANTIES  OF  MERCHANTABILITY   AND  FITNESS  FOR  A  PARTICULAR
PURPOSE.  IN NO EVENT WILL ANY OF THE AUTHORS OR COPYRIGHT HOLDERS
BE LIABLE  FOR ANY DAMAGES CAUSED  BY THE USE OR  THE INABILITY TO
USE, OF THE FREETYPE PROJECT.

2. Redistribution
-----------------

This  license  grants  a  worldwide, royalty-free,  perpetual  and
irrevocable right  and license to use,  execute, perform, compile,
display,  copy,   create  derivative  works   of,  distribute  and
sublicense the  FreeType Project (in  both source and  object code
forms)  and  derivative works  thereof  for  any  purpose; and  to
authorize others  to exercise  some or all  of the  rights granted
herein, subject to the following conditions:

o Redistribution of  source code  must retain this  license file
(`FTL.TXT') unaltered; any  additions, deletions or changes to
the original  files must be clearly  indicated in accompanying
documentation.   The  copyright   notices  of  the  unaltered,
original  files must  be  preserved in  all  copies of  source
files.

o Redistribution in binary form must provide a  disclaimer  that
states  that  the software is based in part of the work of the
FreeType Team,  in  the  distribution  documentation.  We also
encourage you to put an URL to the FreeType web page  in  your
documentation, though this isn't mandatory.

These conditions  apply to any  software derived from or  based on
the FreeType Project,  not just the unmodified files.   If you use
our work, you  must acknowledge us.  However, no  fee need be paid
to us.

3. Advertising
--------------

Neither the  FreeType authors and  contributors nor you  shall use
the name of the  other for commercial, advertising, or promotional
purposes without specific prior written permission.

We suggest,  but do not require, that  you use one or  more of the
following phrases to refer  to this software in your documentation
or advertising  materials: `FreeType Project',  `FreeType Engine',
`FreeType library', or `FreeType Distribution'.

As  you have  not signed  this license,  you are  not  required to
accept  it.   However,  as  the FreeType  Project  is  copyrighted
material, only  this license, or  another one contracted  with the
authors, grants you  the right to use, distribute,  and modify it.
Therefore,  by  using,  distributing,  or modifying  the  FreeType
Project, you indicate that you understand and accept all the terms
of this license.

4. Contacts
-----------

There are two mailing lists related to FreeType:

o freetype@nongnu.org

Discusses general use and applications of FreeType, as well as
future and  wanted additions to the  library and distribution.
If  you are looking  for support,  start in  this list  if you
haven't found anything to help you in the documentation.

o freetype-devel@nongnu.org

Discusses bugs,  as well  as engine internals,  design issues,
specific licenses, porting, etc.

Our home page can be found at

https://freetype.org
~~~~

#### HarfBuzz

~~~~text
HarfBuzz is licensed under the so-called "Old MIT" license.  Details follow.
For parts of HarfBuzz that are licensed under different licenses see individual
files names COPYING in subdirectories where applicable.

Copyright (C) 2010,2011,2012,2013,2014,2015,2016,2017,2018,2019,2020  Google, Inc.
Copyright (C) 2018,2019,2020  Ebrahim Byagowi
Copyright (C) 2019,2020  Facebook, Inc.
Copyright (C) 2012  Mozilla Foundation
Copyright (C) 2011  Codethink Limited
Copyright (C) 2008,2010  Nokia Corporation and/or its subsidiary(-ies)
Copyright (C) 2009  Keith Stribley
Copyright (C) 2009  Martin Hosken and SIL International
Copyright (C) 2007  Chris Wilson
Copyright (C) 2005,2006,2020,2021  Behdad Esfahbod
Copyright (C) 2005  David Turner
Copyright (C) 2004,2007,2008,2009,2010  Red Hat, Inc.
Copyright (C) 1998-2004  David Turner and Werner Lemberg

For full copyright notices consult the individual files in the package.


Permission is hereby granted, without written agreement and without
license or royalty fees, to use, copy, modify, and distribute this
software and its documentation for any purpose, provided that the
above copyright notice and the following two paragraphs appear in
all copies of this software.

IN NO EVENT SHALL THE COPYRIGHT HOLDER BE LIABLE TO ANY PARTY FOR
DIRECT, INDIRECT, SPECIAL, INCIDENTAL, OR CONSEQUENTIAL DAMAGES
ARISING OUT OF THE USE OF THIS SOFTWARE AND ITS DOCUMENTATION, EVEN
IF THE COPYRIGHT HOLDER HAS BEEN ADVISED OF THE POSSIBILITY OF SUCH
DAMAGE.

THE COPYRIGHT HOLDER SPECIFICALLY DISCLAIMS ANY WARRANTIES, INCLUDING,
BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND
FITNESS FOR A PARTICULAR PURPOSE.  THE SOFTWARE PROVIDED HEREUNDER IS
ON AN "AS IS" BASIS, AND THE COPYRIGHT HOLDER HAS NO OBLIGATION TO
PROVIDE MAINTENANCE, SUPPORT, UPDATES, ENHANCEMENTS, OR MODIFICATIONS.
~~~~

#### IJG

~~~~text
The authors make NO WARRANTY or representation, either express or implied,
with respect to this software, its quality, accuracy, merchantability, or
fitness for a particular purpose.  This software is provided "AS IS", and you,
its user, assume the entire risk as to its quality and accuracy.

This software is copyright (C) 1991-2020, Thomas G. Lane, Guido Vollbeding.
All Rights Reserved except as specified below.

Permission is hereby granted to use, copy, modify, and distribute this
software (or portions thereof) for any purpose, without fee, subject to these
conditions:
(1) If any part of the source code for this software is distributed, then this
README file must be included, with this copyright and no-warranty notice
unaltered; and any additions, deletions, or changes to the original files
must be clearly indicated in accompanying documentation.
(2) If only executable code is distributed, then the accompanying
documentation must state that "this software is based in part on the work of
the Independent JPEG Group".
(3) Permission for use of this software is granted only if the user accepts
full responsibility for any undesirable consequences; the authors accept
NO LIABILITY for damages of any kind.

These conditions apply to any software derived from or based on the IJG code,
not just to the unmodified library.  If you use our work, you ought to
acknowledge us.

Permission is NOT granted for the use of any IJG author's name or company name
in advertising or publicity relating to this software or products derived from
it.  This software may be referred to only as "the Independent JPEG Group's
software".

We specifically permit and encourage the use of this software as the basis of
commercial products, provided that all warranty or liability claims are
assumed by the product vendor.
~~~~

#### MIT-0

~~~~text
Permission is hereby granted, free of charge, to any person obtaining
a copy of this software and associated documentation files (the
"Software"), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
~~~~

#### MPL-2.0

~~~~text
Mozilla Public License Version 2.0
==================================

1. Definitions
--------------

1.1. "Contributor"
means each individual or legal entity that creates, contributes to
the creation of, or owns Covered Software.

1.2. "Contributor Version"
means the combination of the Contributions of others (if any) used
by a Contributor and that particular Contributor's Contribution.

1.3. "Contribution"
means Covered Software of a particular Contributor.

1.4. "Covered Software"
means Source Code Form to which the initial Contributor has attached
the notice in Exhibit A, the Executable Form of such Source Code
Form, and Modifications of such Source Code Form, in each case
including portions thereof.

1.5. "Incompatible With Secondary Licenses"
means

(a) that the initial Contributor has attached the notice described
in Exhibit B to the Covered Software; or

(b) that the Covered Software was made available under the terms of
version 1.1 or earlier of the License, but not also under the
terms of a Secondary License.

1.6. "Executable Form"
means any form of the work other than Source Code Form.

1.7. "Larger Work"
means a work that combines Covered Software with other material, in
a separate file or files, that is not Covered Software.

1.8. "License"
means this document.

1.9. "Licensable"
means having the right to grant, to the maximum extent possible,
whether at the time of the initial grant or subsequently, any and
all of the rights conveyed by this License.

1.10. "Modifications"
means any of the following:

(a) any file in Source Code Form that results from an addition to,
deletion from, or modification of the contents of Covered
Software; or

(b) any new file in Source Code Form that contains any Covered
Software.

1.11. "Patent Claims" of a Contributor
means any patent claim(s), including without limitation, method,
process, and apparatus claims, in any patent Licensable by such
Contributor that would be infringed, but for the grant of the
License, by the making, using, selling, offering for sale, having
made, import, or transfer of either its Contributions or its
Contributor Version.

1.12. "Secondary License"
means either the GNU General Public License, Version 2.0, the GNU
Lesser General Public License, Version 2.1, the GNU Affero General
Public License, Version 3.0, or any later versions of those
licenses.

1.13. "Source Code Form"
means the form of the work preferred for making modifications.

1.14. "You" (or "Your")
means an individual or a legal entity exercising rights under this
License. For legal entities, "You" includes any entity that
controls, is controlled by, or is under common control with You. For
purposes of this definition, "control" means (a) the power, direct
or indirect, to cause the direction or management of such entity,
whether by contract or otherwise, or (b) ownership of more than
fifty percent (50%) of the outstanding shares or beneficial
ownership of such entity.

2. License Grants and Conditions
--------------------------------

2.1. Grants

Each Contributor hereby grants You a world-wide, royalty-free,
non-exclusive license:

(a) under intellectual property rights (other than patent or trademark)
Licensable by such Contributor to use, reproduce, make available,
modify, display, perform, distribute, and otherwise exploit its
Contributions, either on an unmodified basis, with Modifications, or
as part of a Larger Work; and

(b) under Patent Claims of such Contributor to make, use, sell, offer
for sale, have made, import, and otherwise transfer either its
Contributions or its Contributor Version.

2.2. Effective Date

The licenses granted in Section 2.1 with respect to any Contribution
become effective for each Contribution on the date the Contributor first
distributes such Contribution.

2.3. Limitations on Grant Scope

The licenses granted in this Section 2 are the only rights granted under
this License. No additional rights or licenses will be implied from the
distribution or licensing of Covered Software under this License.
Notwithstanding Section 2.1(b) above, no patent license is granted by a
Contributor:

(a) for any code that a Contributor has removed from Covered Software;
or

(b) for infringements caused by: (i) Your and any other third party's
modifications of Covered Software, or (ii) the combination of its
Contributions with other software (except as part of its Contributor
Version); or

(c) under Patent Claims infringed by Covered Software in the absence of
its Contributions.

This License does not grant any rights in the trademarks, service marks,
or logos of any Contributor (except as may be necessary to comply with
the notice requirements in Section 3.4).

2.4. Subsequent Licenses

No Contributor makes additional grants as a result of Your choice to
distribute the Covered Software under a subsequent version of this
License (see Section 10.2) or under the terms of a Secondary License (if
permitted under the terms of Section 3.3).

2.5. Representation

Each Contributor represents that the Contributor believes its
Contributions are its original creation(s) or it has sufficient rights
to grant the rights to its Contributions conveyed by this License.

2.6. Fair Use

This License is not intended to limit any rights You have under
applicable copyright doctrines of fair use, fair dealing, or other
equivalents.

2.7. Conditions

Sections 3.1, 3.2, 3.3, and 3.4 are conditions of the licenses granted
in Section 2.1.

3. Responsibilities
-------------------

3.1. Distribution of Source Form

All distribution of Covered Software in Source Code Form, including any
Modifications that You create or to which You contribute, must be under
the terms of this License. You must inform recipients that the Source
Code Form of the Covered Software is governed by the terms of this
License, and how they can obtain a copy of this License. You may not
attempt to alter or restrict the recipients' rights in the Source Code
Form.

3.2. Distribution of Executable Form

If You distribute Covered Software in Executable Form then:

(a) such Covered Software must also be made available in Source Code
Form, as described in Section 3.1, and You must inform recipients of
the Executable Form how they can obtain a copy of such Source Code
Form by reasonable means in a timely manner, at a charge no more
than the cost of distribution to the recipient; and

(b) You may distribute such Executable Form under the terms of this
License, or sublicense it under different terms, provided that the
license for the Executable Form does not attempt to limit or alter
the recipients' rights in the Source Code Form under this License.

3.3. Distribution of a Larger Work

You may create and distribute a Larger Work under terms of Your choice,
provided that You also comply with the requirements of this License for
the Covered Software. If the Larger Work is a combination of Covered
Software with a work governed by one or more Secondary Licenses, and the
Covered Software is not Incompatible With Secondary Licenses, this
License permits You to additionally distribute such Covered Software
under the terms of such Secondary License(s), so that the recipient of
the Larger Work may, at their option, further distribute the Covered
Software under the terms of either this License or such Secondary
License(s).

3.4. Notices

You may not remove or alter the substance of any license notices
(including copyright notices, patent notices, disclaimers of warranty,
or limitations of liability) contained within the Source Code Form of
the Covered Software, except that You may alter any license notices to
the extent required to remedy known factual inaccuracies.

3.5. Application of Additional Terms

You may choose to offer, and to charge a fee for, warranty, support,
indemnity or liability obligations to one or more recipients of Covered
Software. However, You may do so only on Your own behalf, and not on
behalf of any Contributor. You must make it absolutely clear that any
such warranty, support, indemnity, or liability obligation is offered by
You alone, and You hereby agree to indemnify every Contributor for any
liability incurred by such Contributor as a result of warranty, support,
indemnity or liability terms You offer. You may include additional
disclaimers of warranty and limitations of liability specific to any
jurisdiction.

4. Inability to Comply Due to Statute or Regulation
---------------------------------------------------

If it is impossible for You to comply with any of the terms of this
License with respect to some or all of the Covered Software due to
statute, judicial order, or regulation then You must: (a) comply with
the terms of this License to the maximum extent possible; and (b)
describe the limitations and the code they affect. Such description must
be placed in a text file included with all distributions of the Covered
Software under this License. Except to the extent prohibited by statute
or regulation, such description must be sufficiently detailed for a
recipient of ordinary skill to be able to understand it.

5. Termination
--------------

5.1. The rights granted under this License will terminate automatically
if You fail to comply with any of its terms. However, if You become
compliant, then the rights granted under this License from a particular
Contributor are reinstated (a) provisionally, unless and until such
Contributor explicitly and finally terminates Your grants, and (b) on an
ongoing basis, if such Contributor fails to notify You of the
non-compliance by some reasonable means prior to 60 days after You have
come back into compliance. Moreover, Your grants from a particular
Contributor are reinstated on an ongoing basis if such Contributor
notifies You of the non-compliance by some reasonable means, this is the
first time You have received notice of non-compliance with this License
from such Contributor, and You become compliant prior to 30 days after
Your receipt of the notice.

5.2. If You initiate litigation against any entity by asserting a patent
infringement claim (excluding declaratory judgment actions,
counter-claims, and cross-claims) alleging that a Contributor Version
directly or indirectly infringes any patent, then the rights granted to
You by any and all Contributors for the Covered Software under Section
2.1 of this License shall terminate.

5.3. In the event of termination under Sections 5.1 or 5.2 above, all
end user license agreements (excluding distributors and resellers) which
have been validly granted by You or Your distributors under this License
prior to termination shall survive termination.

************************************************************************
*                                                                      *
*  6. Disclaimer of Warranty                                           *
*  -------------------------                                           *
*                                                                      *
*  Covered Software is provided under this License on an "as is"       *
*  basis, without warranty of any kind, either expressed, implied, or  *
*  statutory, including, without limitation, warranties that the       *
*  Covered Software is free of defects, merchantable, fit for a        *
*  particular purpose or non-infringing. The entire risk as to the     *
*  quality and performance of the Covered Software is with You.        *
*  Should any Covered Software prove defective in any respect, You     *
*  (not any Contributor) assume the cost of any necessary servicing,   *
*  repair, or correction. This disclaimer of warranty constitutes an   *
*  essential part of this License. No use of any Covered Software is   *
*  authorized under this License except under this disclaimer.         *
*                                                                      *
************************************************************************

************************************************************************
*                                                                      *
*  7. Limitation of Liability                                          *
*  --------------------------                                          *
*                                                                      *
*  Under no circumstances and under no legal theory, whether tort      *
*  (including negligence), contract, or otherwise, shall any           *
*  Contributor, or anyone who distributes Covered Software as          *
*  permitted above, be liable to You for any direct, indirect,         *
*  special, incidental, or consequential damages of any character      *
*  including, without limitation, damages for lost profits, loss of    *
*  goodwill, work stoppage, computer failure or malfunction, or any    *
*  and all other commercial damages or losses, even if such party      *
*  shall have been informed of the possibility of such damages. This   *
*  limitation of liability shall not apply to liability for death or   *
*  personal injury resulting from such party's negligence to the       *
*  extent applicable law prohibits such limitation. Some               *
*  jurisdictions do not allow the exclusion or limitation of           *
*  incidental or consequential damages, so this exclusion and          *
*  limitation may not apply to You.                                    *
*                                                                      *
************************************************************************

8. Litigation
-------------

Any litigation relating to this License may be brought only in the
courts of a jurisdiction where the defendant maintains its principal
place of business and such litigation shall be governed by laws of that
jurisdiction, without reference to its conflict-of-law provisions.
Nothing in this Section shall prevent a party's ability to bring
cross-claims or counter-claims.

9. Miscellaneous
----------------

This License represents the complete agreement concerning the subject
matter hereof. If any provision of this License is held to be
unenforceable, such provision shall be reformed only to the extent
necessary to make it enforceable. Any law or regulation which provides
that the language of a contract shall be construed against the drafter
shall not be used to construe this License against a Contributor.

10. Versions of the License
---------------------------

10.1. New Versions

Mozilla Foundation is the license steward. Except as provided in Section
10.3, no one other than the license steward has the right to modify or
publish new versions of this License. Each version will be given a
distinguishing version number.

10.2. Effect of New Versions

You may distribute the Covered Software under the terms of the version
of the License under which You originally received the Covered Software,
or under the terms of any subsequent version published by the license
steward.

10.3. Modified Versions

If you create software not governed by this License, and you want to
create a new license for such software, you may create and use a
modified version of this License if you rename the license and remove
any references to the name of the license steward (except to note that
such modified license differs from this License).

10.4. Distributing Source Code Form that is Incompatible With Secondary
Licenses

If You choose to distribute Source Code Form that is Incompatible With
Secondary Licenses under the terms of this version of the License, the
notice described in Exhibit B of this License must be attached.

Exhibit A - Source Code Form License Notice
-------------------------------------------

This Source Code Form is subject to the terms of the Mozilla Public
License, v. 2.0. If a copy of the MPL was not distributed with this
file, You can obtain one at https://mozilla.org/MPL/2.0/.

If it is not possible or desirable to put the notice in a particular
file, then You may include the notice in a location (such as a LICENSE
file in a relevant directory) where a recipient would be likely to look
for such a notice.

You may add additional accurate notices of copyright ownership.

Exhibit B - "Incompatible With Secondary Licenses" Notice
---------------------------------------------------------

This Source Code Form is "Incompatible With Secondary Licenses", as
defined by the Mozilla Public License, v. 2.0.
~~~~

#### OFL-1.1

~~~~text
PREAMBLE
The goals of the Open Font License (OFL) are to stimulate worldwide
development of collaborative font projects, to support the font creation
efforts of academic and linguistic communities, and to provide a free and
open framework in which fonts may be shared and improved in partnership
with others.

The OFL allows the licensed fonts to be used, studied, modified and
redistributed freely as long as they are not sold by themselves. The
fonts, including any derivative works, can be bundled, embedded,
redistributed and/or sold with any software provided that any reserved
names are not used by derivative works. The fonts and derivatives,
however, cannot be released under any other type of license. The
requirement for fonts to remain under this license does not apply
to any document created using the fonts or their derivatives.

DEFINITIONS
"Font Software" refers to the set of files released by the Copyright
Holder(s) under this license and clearly marked as such. This may
include source files, build scripts and documentation.

"Reserved Font Name" refers to any names specified as such after the
copyright statement(s).

"Original Version" refers to the collection of Font Software components as
distributed by the Copyright Holder(s).

"Modified Version" refers to any derivative made by adding to, deleting,
or substituting -- in part or in whole -- any of the components of the
Original Version, by changing formats or by porting the Font Software to a
new environment.

"Author" refers to any designer, engineer, programmer, technical
writer or other person who contributed to the Font Software.

PERMISSION & CONDITIONS
Permission is hereby granted, free of charge, to any person obtaining
a copy of the Font Software, to use, study, copy, merge, embed, modify,
redistribute, and sell modified and unmodified copies of the Font
Software, subject to the following conditions:

1) Neither the Font Software nor any of its individual components,
in Original or Modified Versions, may be sold by itself.

2) Original or Modified Versions of the Font Software may be bundled,
redistributed and/or sold with any software, provided that each copy
contains the above copyright notice and this license. These can be
included either as stand-alone text files, human-readable headers or
in the appropriate machine-readable metadata fields within text or
binary files as long as those fields can be easily viewed by the user.

3) No Modified Version of the Font Software may use the Reserved Font
Name(s) unless explicit written permission is granted by the corresponding
Copyright Holder. This restriction only applies to the primary font name as
presented to the users.

4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font
Software shall not be used to promote, endorse or advertise any
Modified Version, except to acknowledge the contribution(s) of the
Copyright Holder(s) and the Author(s) or with their explicit written
permission.

5) The Font Software, modified or unmodified, in part or in whole,
must be distributed entirely under this license, and must not be
distributed under any other license. The requirement for fonts to
remain under this license does not apply to any document created
using the Font Software.

TERMINATION
This license becomes null and void if any of the above conditions are
not met.

DISCLAIMER
THE FONT SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT
OF COPYRIGHT, PATENT, TRADEMARK, OR OTHER RIGHT. IN NO EVENT SHALL THE
COPYRIGHT HOLDER BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
INCLUDING ANY GENERAL, SPECIAL, INDIRECT, INCIDENTAL, OR CONSEQUENTIAL
DAMAGES, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF THE USE OR INABILITY TO USE THE FONT SOFTWARE.
~~~~

#### Unicode

~~~~text
UNICODE LICENSE V3

COPYRIGHT AND PERMISSION NOTICE

Copyright © 1991-2026 Unicode, Inc.

NOTICE TO USER: Carefully read the following legal agreement. BY
DOWNLOADING, INSTALLING, COPYING OR OTHERWISE USING DATA FILES, AND/OR
SOFTWARE, YOU UNEQUIVOCALLY ACCEPT, AND AGREE TO BE BOUND BY, ALL OF THE
TERMS AND CONDITIONS OF THIS AGREEMENT. IF YOU DO NOT AGREE, DO NOT
DOWNLOAD, INSTALL, COPY, DISTRIBUTE OR USE THE DATA FILES OR SOFTWARE.

Permission is hereby granted, free of charge, to any person obtaining a
copy of data files and any associated documentation (the "Data Files") or
software and any associated documentation (the "Software") to deal in the
Data Files or Software without restriction, including without limitation
the rights to use, copy, modify, merge, publish, distribute, and/or sell
copies of the Data Files or Software, and to permit persons to whom the
Data Files or Software are furnished to do so, provided that either (a)
this copyright and permission notice appear with all copies of the Data
Files or Software, or (b) this copyright and permission notice appear in
associated Documentation.

THE DATA FILES AND SOFTWARE ARE PROVIDED "AS IS", WITHOUT WARRANTY OF ANY
KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT OF
THIRD PARTY RIGHTS.

IN NO EVENT SHALL THE COPYRIGHT HOLDER OR HOLDERS INCLUDED IN THIS NOTICE
BE LIABLE FOR ANY CLAIM, OR ANY SPECIAL INDIRECT OR CONSEQUENTIAL DAMAGES,
OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS,
WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION,
ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THE DATA
FILES OR SOFTWARE.

Except as contained in this notice, the name of a copyright holder shall
not be used in advertising or otherwise to promote the sale, use or other
dealings in these Data Files or Software without prior written
authorization of the copyright holder.
~~~~

#### Unlicense

~~~~text
This is free and unencumbered software released into the public domain.

Anyone is free to copy, modify, publish, use, compile, sell, or
distribute this software, either in source code form or as a compiled
binary, for any purpose, commercial or non-commercial, and by any
means.

In jurisdictions that recognize copyright laws, the author or authors
of this software dedicate any and all copyright interest in the
software to the public domain. We make this dedication for the benefit
of the public at large and to the detriment of our heirs and
successors. We intend this dedication to be an overt act of
relinquishment in perpetuity of all present and future rights to this
software under copyright law.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS BE LIABLE FOR ANY CLAIM, DAMAGES OR
OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE,
ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR
OTHER DEALINGS IN THE SOFTWARE.

For more information, please refer to <https://unlicense.org/>
~~~~

#### WOL

~~~~text
The Wide Open License (WOL)

Permission to use, copy, modify, distribute and sell this software and its
documentation for any purpose is hereby granted without fee, provided that
the above copyright notice and this license appear in all source copies.
THIS SOFTWARE IS PROVIDED "AS IS" WITHOUT EXPRESS OR IMPLIED WARRANTY OF
ANY KIND. See https://dspguru.com/wide-open-license/ for more information.
~~~~

#### X11

~~~~text
Permission to use, copy, modify, distribute, and sell this
software and its documentation for any purpose is hereby granted
without fee, provided that\n the above copyright notice appear in
all copies and that both that copyright notice and this permission
notice appear in supporting documentation, and that the name of
the copyright holders not be used in advertising or publicity
pertaining to distribution of the software without specific,
written prior permission.  The copyright holders make no
representations about the suitability of this software for any
purpose.  It is provided "as is" without express or implied
warranty.

THE COPYRIGHT HOLDERS DISCLAIM ALL WARRANTIES WITH REGARD TO THIS
SOFTWARE, INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND
FITNESS, IN NO EVENT SHALL THE COPYRIGHT HOLDERS BE LIABLE FOR ANY
SPECIAL, INDIRECT OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN
AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION,
ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF
THIS SOFTWARE.
~~~~

#### Zlib

~~~~text
This software is provided 'as-is', without any express or implied
warranty.  In no event will the authors be held liable for any damages
arising from the use of this software.

Permission is granted to anyone to use this software for any purpose,
including commercial applications, and to alter it and redistribute it
freely, subject to the following restrictions:

1. The origin of this software must not be misrepresented; you must not
claim that you wrote the original software. If you use this software
in a product, an acknowledgment in the product documentation would be
appreciated but is not required.
2. Altered source versions must be plainly marked as such, and must not be
misrepresented as being the original software.
3. This notice may not be removed or altered from any source distribution.
~~~~

#### glslang

~~~~text
Here, glslang proper means core GLSL parsing, HLSL parsing, and SPIR-V code
generation. Glslang proper requires use of a number of licenses, one that covers
preprocessing and others that covers non-preprocessing.

Bison was removed long ago. You can build glslang from the source grammar,
using tools of your choice, without using bison or any bison files.

Other parts, outside of glslang proper, include:

- gl_types.h, only needed for OpenGL-like reflection, and can be left out of
a parse and codegen project.  See it for its license.

- update_glslang_sources.py, which is not part of the project proper and does
not need to be used.

- the SPIR-V "remapper", which is optional, but has the same license as
glslang proper

- Google tests and SPIR-V tools, and anything in the external subdirectory
are external and optional; see them for their respective licenses.

--------------------------------------------------------------------------------

The core of glslang-proper, minus the preprocessor is licenced as follows:

--------------------------------------------------------------------------------
3-Clause BSD License
--------------------------------------------------------------------------------

Copyright (C) 2015-2018 Google, Inc.
Copyright (C) <various other dates and companies>

All rights reserved.

See: <License: BSD-3-clause>.

--------------------------------------------------------------------------------
2-Clause BSD License
--------------------------------------------------------------------------------

Copyright 2020 The Khronos Group Inc

See: <License: BSD-2-clause>.

--------------------------------------------------------------------------------
The MIT License
--------------------------------------------------------------------------------

Copyright 2020 The Khronos Group Inc

See: <License: Expat>.

--------------------------------------------------------------------------------
APACHE LICENSE, VERSION 2.0
--------------------------------------------------------------------------------

See: <License: Apache-2.0>.

--------------------------------------------------------------------------------
GPL 3 with special bison exception
--------------------------------------------------------------------------------

Bison implementation for Yacc-like parsers in C

Copyright (C) 1984, 1989-1990, 2000-2015 Free Software Foundation, Inc.

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program.  If not, see <https://www.gnu.org/licenses/>.

As a special exception, you may create a larger work that contains
part or all of the Bison parser skeleton and distribute that work
under terms of your choice, so long as that work isn't itself a
parser generator using the skeleton or a modified version thereof
as a parser skeleton.  Alternatively, if you modify or redistribute
the parser skeleton itself, you may (at your option) remove this
special exception, which will cause the skeleton and the resulting
Bison output files to be licensed under the GNU General Public
License without this special exception.

This special exception was added by the Free Software Foundation in
version 2.2 of Bison.

--------------------------------------------------------------------------------
================================================================================
--------------------------------------------------------------------------------

The preprocessor has the core licenses stated above, plus an additional licence:

Copyright (c) 2002, NVIDIA Corporation.

NVIDIA Corporation("NVIDIA") supplies this software to you in
consideration of your agreement to the following terms, and your use,
installation, modification or redistribution of this NVIDIA software
constitutes acceptance of these terms.  If you do not agree with these
terms, please do not use, install, modify or redistribute this NVIDIA
software.

In consideration of your agreement to abide by the following terms, and
subject to these terms, NVIDIA grants you a personal, non-exclusive
license, under NVIDIA's copyrights in this original NVIDIA software (the
"NVIDIA Software"), to use, reproduce, modify and redistribute the
NVIDIA Software, with or without modifications, in source and/or binary
forms; provided that if you redistribute the NVIDIA Software, you must
retain the copyright notice of NVIDIA, this notice and the following
text and disclaimers in all such redistributions of the NVIDIA Software.
Neither the name, trademarks, service marks nor logos of NVIDIA
Corporation may be used to endorse or promote products derived from the
NVIDIA Software without specific prior written permission from NVIDIA.
Except as expressly stated in this notice, no other rights or licenses
express or implied, are granted by NVIDIA herein, including but not
limited to any patent rights that may be infringed by your derivative
works or by other works in which the NVIDIA Software may be
incorporated. No hardware is licensed hereunder.

THE NVIDIA SOFTWARE IS BEING PROVIDED ON AN "AS IS" BASIS, WITHOUT
WARRANTIES OR CONDITIONS OF ANY KIND, EITHER EXPRESS OR IMPLIED,
INCLUDING WITHOUT LIMITATION, WARRANTIES OR CONDITIONS OF TITLE,
NON-INFRINGEMENT, MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, OR
ITS USE AND OPERATION EITHER ALONE OR IN COMBINATION WITH OTHER
PRODUCTS.

IN NO EVENT SHALL NVIDIA BE LIABLE FOR ANY SPECIAL, INDIRECT,
INCIDENTAL, EXEMPLARY, CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED
TO, LOST PROFITS; PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF
USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) OR ARISING IN ANY WAY
OUT OF THE USE, REPRODUCTION, MODIFICATION AND/OR DISTRIBUTION OF THE
NVIDIA SOFTWARE, HOWEVER CAUSED AND WHETHER UNDER THEORY OF CONTRACT,
TORT (INCLUDING NEGLIGENCE), STRICT LIABILITY OR OTHERWISE, EVEN IF
NVIDIA HAS BEEN ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
~~~~
