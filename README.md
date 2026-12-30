# Santa María de Melque

**Un paseo en 3D por una iglesia de hace más de mil años, hoy y en cinco momentos de su pasado.**

[Descargar el juego](../../releases/latest) · [English summary](#english-summary)

[![Vídeo de presentación: pulse para verlo](docs/imagenes/portada.jpg)](docs/melque.mp4)

[Ver el vídeo](docs/melque.mp4) (un minuto y medio) · [Créditos del vídeo](docs/CREDITOS_VIDEO.txt)

Santa María de Melque es una iglesia altomedieval de San Martín de Montalbán (Toledo). En este juego para Windows puede recorrerla por dentro y por fuera, a partir de un escaneo real hecho en 2018, y viajar a cómo pudo ser hacia 770, 820, 950, 1200 y 1911. Cada época tiene sus edificios, su paisaje, su gente y sus sonidos.

No hay enemigos ni prisa: se pasea, se mira y se lee. Hay 66 fichas, 18 de hoy y 48 del pasado. Todas citan sus fuentes y cuentan lo que se discute o no se sabe. También hay un pequeño secreto, basado en una leyenda.

Es gratis y no se puede vender. Los textos están en español.

## Imágenes

![La iglesia hoy, vista desde la entrada](docs/imagenes/hoy_exterior.jpg)

| | |
|---|---|
| ![Interior de la iglesia hoy, con sus bóvedas](docs/imagenes/hoy_interior.jpg) Hoy: el interior | ![Monjes ante el altar, con cortinas](docs/imagenes/hacia_770.jpg) Hacia 770 |
| ![Muralla con una puerta de rastrillo junto a la iglesia](docs/imagenes/hacia_820.jpg) Hacia 820 | ![Aldea con una tapia, un burro y la torre detrás](docs/imagenes/hacia_950.jpg) Hacia 950 |
| ![Era empedrada con montones de paja y sacos](docs/imagenes/hacia_1200.jpg) Hacia 1200 | ![La iglesia medio arruinada, con un corral delante](docs/imagenes/hacia_1911.jpg) Hacia 1911 |

![Menú para viajar en el tiempo, con las etiquetas documentado, probable e hipótesis](docs/imagenes/viajar_en_el_tiempo.jpg)

Las capturas son del juego. Modelo de la iglesia: Global Digital Heritage, CC BY-NC 4.0, modificado.

## Descargar y jugar

1. Entre en [la última versión](../../releases/latest) y descargue **`Melque.zip`**. No hace falta tener cuenta. Los demás archivos de esa página los descarga el juego por su cuenta.
2. Descomprima el archivo entero en una carpeta suya, por ejemplo en Documentos. No abra el juego desde dentro del `.zip`.
3. Abra **`Melque.exe`**. La primera vez descargará el resto del juego, unos 2,7 GB. Si se corta, vuelva a abrirlo y seguirá por donde iba.

Instalado ocupa unos 5,4 GB.

### Si Windows muestra un aviso

El programa no lleva firma digital y por eso Windows puede decir «Windows protegió su PC». Compruebe que lo ha descargado de esta página, pulse **Más información** y después **Ejecutar de todas formas**. Si su equipo lo bloquea sin darle esa opción, no desactive la protección para abrirlo.

### Actualizar

En el menú del juego, pulse **Buscar actualizaciones**. Si hay una versión nueva, se descarga solo lo que ha cambiado y se conservan sus ajustes y los puntos vistos. El juego solo se conecta a internet para descargar sus propios archivos: la primera vez y cuando usted busca una actualización.

## Qué equipo hace falta

- Windows de 64 bits. La versión para Linux está prevista para la próxima actualización.
- Una tarjeta gráfica con Vulkan. Mejor si es dedicada: en una prueba, el juego ocupó unos 4,5 GB de memoria gráfica en la iglesia de hoy y casi 6 GB en una época pasada.
- Unos 5,6 GB libres en el disco.

**No se conocen los requisitos mínimos.** Solo se ha probado en un ordenador con Windows 11 y una tarjeta gráfica dedicada de gama media-alta. Si va lento, baje la calidad en Opciones.

## Controles

| Acción | Teclado y ratón | Mando |
|---|---|---|
| Caminar | W A S D o flechas | Palanca izquierda |
| Correr | Mayúsculas | Gatillo izquierdo |
| Mirar | Ratón | Palanca derecha |
| Primera o tercera persona | V | Y |
| Zoom o distancia de cámara | Rueda del ratón | Gatillo derecho |
| Leer un punto de interés | E | A |
| Linterna, candil o farol | L | X |
| Mañana, tarde o noche | H | Cruceta derecha |
| Plano | M | Selección |
| Viajar en el tiempo | T | Cruceta arriba |
| Ocultar o mostrar los letreros | O | Cruceta abajo |
| Pausa | Esc | Inicio |
| Volver, en los menús | Esc | B |

## Qué está documentado y qué es hipótesis

En las épocas pasadas, el juego lo dice con una etiqueta:

- **Documentado:** lo prueban el edificio, la excavación, un texto o una fotografía.
- **Probable:** no está probado, pero los indicios apuntan a ello.
- **Hipótesis:** es una propuesta. Pudo ser así o de otra manera.

Lo más importante:

- **La forma de la iglesia de hoy es la real**, tal como se escaneó en 2018. El detalle más fino de la piedra está añadido: no sirve para estudiarla.
- **Las plantas de los edificios antiguos suelen estar documentadas; las alturas, casi nunca.**
- **La gente es una recreación.** De las 72 escenas con personas o animales, 5 están documentadas, 14 son probables y 53 son hipótesis.
- **Los expertos no se ponen de acuerdo** en la fecha del edificio ni en otros puntos. El juego sigue a quienes lo excavaron y cuenta las otras opiniones.
- **Ningún sonido se grabó en Melque.**
- **El secreto es una leyenda**, no historia.
- **No lo ha revisado ningún especialista en Melque.** Si ve un error, puede contarlo en [Issues](../../issues), mejor con la fuente.

## Cómo se ha hecho

Javier ideó y dirigió el proyecto: decidió qué debía tener, puso las condiciones de fidelidad histórica, probó el juego en varias ocasiones y pidió las correcciones. El código, las pruebas y buena parte de los textos y de la preparación de los modelos los hizo Claude Code, una herramienta de inteligencia artificial, siguiendo sus indicaciones.

Funciona con [Godot 4.8](https://godotengine.org/). Para preparar los modelos, las texturas y la luz se usaron Blender, Python y Real-ESRGAN.

### Qué hay en este repositorio

| Carpeta | Contenido |
|---|---|
| `juego/guiones/` | El juego: personaje, cámara, menús, épocas, sonido y pruebas automáticas |
| `juego/actualizador/` | La descarga de versiones nuevas |
| `juego/epocas/`, `juego/protagonista/` | Los datos de cada época: edificios, fichas, escenas y personajes |
| `juego/datos/` | Las fichas de hoy, los créditos y la acústica |
| `juego/paisaje/`, `juego/secretos/`, `juego/sombreadores/` | Paisaje, secreto y efectos visuales |

**Con este código no se puede abrir el juego.** Sirve para leerlo y aprovecharlo. Los guiones, los datos y los sombreadores se ven con cualquier editor de texto. También puede abrir `juego/project.godot` con Godot 4.8 para leerlos allí, pero saldrán errores y el juego no funcionará, porque faltan los modelos, las texturas y los sonidos.

No están aquí porque ocupan unos 3,5 GB, y GitHub recomienda repositorios de menos de 1 GB. El juego descargado los lleva, ya convertidos. Los originales se pueden conseguir en los enlaces de [CREDITOS.md](CREDITOS.md), pero muchos se modificaron después: con ellos no se rehace el juego tal cual.

## Lo que falta por probar

- Otros ordenadores, pantallas 4K y un mando de verdad: las pruebas lo simulan.
- La mayoría de los sonidos solo se ha comprobado con medidas, no de oído.

Durante las pruebas, el juego se quedó parado una vez y no se sabe por qué. Si le ocurre, ciérrelo con Alt+F4 o desde el Administrador de tareas.

## Licencias

- **El código es [MIT](LICENSE).**
- **El juego completo no admite uso comercial.** El modelo de la iglesia, [«Santa María de Melque (Toledo, Spain)»](https://sketchfab.com/3d-models/santa-maria-de-melque-toledo-spain-36cacabf9f364f8cbd45ff659a6144d4), de Global Digital Heritage, es [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/deed.es).
- **Los demás recursos** llevan su propia licencia.

[LICENCIAS.md](LICENCIAS.md) explica qué puede hacer con cada cosa, y [CREDITOS.md](CREDITOS.md) nombra a los autores. Que se los cite no significa que respalden este juego.

## English summary

**Santa María de Melque** is a free 3D walk, for Windows, through an early medieval church near Toledo, Spain. It is based on a real 2018 scan of the building. You can also travel to five moments of its past: around 770, 820, 950, 1200 and 1911. In those periods, labels tell you whether something is documented, probable or a hypothesis. In-game text is in Spanish only.

- **Play:** download `Melque.zip` from the [latest release](../../releases/latest), extract it and open `Melque.exe`. The first run downloads the rest of the game (about 2.7 GB; 5.4 GB installed).
- **Windows warning:** the program is not digitally signed, so Windows may show a warning. If you got it from this page, choose *More info* and then *Run anyway*.
- **Update:** choose *Buscar actualizaciones* in the game menu.
- **System:** 64-bit Windows and a Vulkan graphics card. A Linux version is planned for the next update. Minimum requirements are unknown: it has only been tested on one Windows 11 PC with an upper mid-range dedicated graphics card.
- **Source code:** this repository has the code and text data, not the models, textures or sounds, so the game cannot be run from it.
- **How it was made:** Javier conceived and directed the project: deciding what it should include, setting the historical accuracy requirements, testing the game on several occasions and requesting corrections. The code, the tests and much of the text and model preparation were done by Claude Code, an AI tool, following those directions.
- **Licences:** the code is MIT. The church model, by Global Digital Heritage, is CC BY-NC 4.0, so the complete game is **non-commercial**. See [LICENCIAS.md](LICENCIAS.md) and [CREDITOS.md](CREDITOS.md), both in Spanish.
