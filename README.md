<div align="center">

<img src="icon.png" alt="Pixel Leap" width="112">

# Pixel Leap

**Plataformas 2D en pixel art hecho con Godot 4.8 y GDScript.**
7 niveles en 5 mundos, cinemáticas, música original, dos idiomas y 82 pruebas automatizadas.

[![Validar proyecto](https://github.com/VladimirRamirez07/godot-platformer/actions/workflows/validate.yml/badge.svg)](https://github.com/VladimirRamirez07/godot-platformer/actions/workflows/validate.yml)
[![Publicar versión web](https://github.com/VladimirRamirez07/godot-platformer/actions/workflows/deploy-web.yml/badge.svg)](https://github.com/VladimirRamirez07/godot-platformer/actions/workflows/deploy-web.yml)
[![Release](https://img.shields.io/github/v/release/VladimirRamirez07/godot-platformer?label=release&color=f9b838)](https://github.com/VladimirRamirez07/godot-platformer/releases/latest)
[![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org)
[![GDScript](https://img.shields.io/badge/GDScript-tipado-355570)](https://docs.godotengine.org/es/stable/tutorials/scripting/gdscript/)
[![Pruebas](https://img.shields.io/badge/pruebas-82%20en%20verde-2ea44f)](#calidad-pruebas-automatizadas-y-ci)
[![Licencia MIT](https://img.shields.io/badge/licencia-MIT-blue)](LICENSE)

**Español** | [English](README.en.md)

<a href="https://vladimirramirez07.github.io/godot-platformer/"><img src="https://img.shields.io/badge/JUGAR%20EN%20EL%20NAVEGADOR-f9b838?style=for-the-badge&logo=googlechrome&logoColor=1c1628" alt="Jugar en el navegador"></a>
<a href="https://github.com/VladimirRamirez07/godot-platformer/releases/latest"><img src="https://img.shields.io/badge/DESCARGAR%20PARA%20WINDOWS-1c1628?style=for-the-badge&logo=windows&logoColor=white" alt="Descargar para Windows"></a>

<img src="docs/media/pradera.gif" alt="Partida en el Mundo 1" width="720">

</div>

---

## Tabla de contenidos

- [Sobre el juego](#sobre-el-juego)
- [Características](#características)
- [Galería](#galería)
- [Controles](#controles)
- [Mundos y niveles](#mundos-y-niveles)
- [Enemigos](#enemigos)
- [Cómo jugarlo o ejecutarlo](#cómo-jugarlo-o-ejecutarlo)
- [Arquitectura](#arquitectura)
- [Diseño de niveles justo y verificable](#diseño-de-niveles-justo-y-verificable)
- [Calidad: pruebas automatizadas y CI](#calidad-pruebas-automatizadas-y-ci)
- [Arte, audio e idiomas](#arte-audio-e-idiomas)
- [Estructura del proyecto](#estructura-del-proyecto)
- [Historial de versiones](#historial-de-versiones)
- [Licencia y créditos](#licencia-y-créditos)
- [Autor](#autor)

## Sobre el juego

En lo alto de la Cumbre, un faro guiaba a los viajeros del valle hasta que una tormenta lo apagó. **Pip**, un pequeño zorro, sale a encenderlo otra vez: cruza praderas, una caverna de lava, un reino de nubes y un lago, hasta llegar a la cima.

Pixel Leap es un proyecto de portafolio construido de punta a punta en 13 fases, cada una en su propia rama con su Pull Request y validación automática. El foco está en el **game feel**, en un **diseño de niveles que se verifica con pruebas** y en un código ordenado y documentado.

## Características

| Área | Detalle |
|---|---|
| **Movimiento** | Gravedad variable, salto de altura variable, coyote time, jump buffer, squash and stretch y partículas de polvo |
| **Nado** | Caída lenta, brazadas con el salto, salto fuerte para salir del agua, burbujas y salpicaduras |
| **Mundos** | Pradera, caverna de lava (lava animada y bolas de fuego), cielo, lago y cumbre, cada uno con paleta, fondo y música propios |
| **Enemigos** | 5 tipos con comportamientos distintos sobre una clase base común, más bolas de fuego |
| **Progresión** | Selector por mundo, niveles que se desbloquean, récords guardados, tiempo límite y bonus por altura en la bandera |
| **Cinemáticas** | Intro y final con franjas de cine, subtítulos letra por letra, cambios de luz, lluvia y créditos |
| **Audio** | Música chiptune original por mundo y 15 efectos, compuestos por código; volumen general, de música y de efectos |
| **Idiomas** | Español e inglés, con cambio al instante desde Opciones |
| **Estilos** | Dos estilos visuales intercambiables en vivo: ForgeGUI y Kenney (CC0) |
| **Plataformas** | Navegador (GitHub Pages) y Windows |

## Galería

<table>
  <tr>
    <td align="center"><img src="docs/media/menu.gif" alt="Menú y cambio de idioma" width="400"><br><sub>Menú principal y cambio de idioma en vivo</sub></td>
    <td align="center"><img src="docs/media/intro.gif" alt="Cinemática de la intro" width="400"><br><sub>Intro: la tormenta apaga el faro</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/media/lava.gif" alt="Caverna de lava" width="400"><br><sub>2-1 Caverna de lava</sub></td>
    <td align="center"><img src="docs/media/swim.gif" alt="Nado en el lago" width="400"><br><sub>2-3 Lago: nado entre peces</sub></td>
  </tr>
  <tr>
    <td align="center" colspan="2"><img src="docs/media/beacon.gif" alt="El faro de La Cumbre" width="400"><br><sub>2-4 La Cumbre: el faro es la meta final</sub></td>
  </tr>
</table>

## Controles

| Acción | Teclado |
|---|---|
| Moverse | Flechas o A / D |
| Saltar (y nadar) | Espacio, flecha arriba o W |
| Pausa | Esc o P |
| Menús | Flechas, Enter o Espacio para elegir, Esc para volver |
| Saltar cinemática | Esc o Enter |

## Mundos y niveles

| Nivel | Nombre | Lo que lo hace distinto |
|---|---|---|
| 1-1 | Pradera | Escalera de plataformas y primer hueco ancho con plataforma móvil |
| 1-2 | Colinas | Pirámides de bloques, torre que se sube con una plataforma vertical y puente que se desmorona |
| 1-3 | Risco | Precipicios largos de plataforma en plataforma y murciélagos en las alturas |
| 2-1 | Caverna de lava | Lava animada, bolas de fuego que saltan, erizos y saltarines |
| 2-2 | Reino de las nubes | Islas de nubes sobre el vacío, puentes que caen y bandadas de murciélagos |
| 2-3 | Lago | Pozas profundas donde se nada, peces espinosos y monedas en el fondo |
| 2-4 | La Cumbre | Nivel final que mezcla todo; la meta es el faro |

## Enemigos

| Enemigo | Comportamiento | Cómo se vence |
|---|---|---|
| Escarabajo | Camina y gira en paredes, bordes y al final de su ruta | Cayéndole encima |
| Saltarín | Se agacha y salta; persigue si estás cerca, sin tirarse nunca al vacío | Cayéndole encima |
| Erizo | Camina con púas en la espalda | No se pisa: hay que saltarlo |
| Murciélago | Vuela de lado a lado subiendo y bajando | Cayéndole encima |
| Pez espinoso | Nada dentro de su poza | No se pisa: hay que esquivarlo |
| Bola de fuego | Salta desde la lava cada pocos segundos | Hay que esperar el momento |

## Cómo jugarlo o ejecutarlo

**En el navegador:** [vladimirramirez07.github.io/godot-platformer](https://vladimirramirez07.github.io/godot-platformer/). Se publica automáticamente con cada cambio en `main`.

**En Windows:** descarga `PixelLeap-<version>-windows.zip` desde [Releases](https://github.com/VladimirRamirez07/godot-platformer/releases/latest), descomprime y abre `PixelLeap.exe`.

**Desde el código:**

```bash
git clone https://github.com/VladimirRamirez07/godot-platformer.git
```

1. Abre el proyecto con [Godot 4.8](https://godotengine.org/download) (carpeta `godot-platformer`, archivo `project.godot`).
2. Presiona **F5** para jugar, o **F6** sobre cualquier escena de `scenes/levels/` para probar ese nivel.

**Correr las pruebas** (igual que en CI):

```bash
godot --headless --path . --import
for t in tests/test_*.gd; do godot --headless --path . --script "res://$t"; done
```

## Arquitectura

El juego se organiza en **autoloads** con una sola responsabilidad cada uno, y escenas que solo hablan con ellos mediante señales y métodos públicos.

```mermaid
flowchart LR
    subgraph Autoloads
        GS[GameState<br/>vidas, monedas, puntaje]
        PR[Progress<br/>niveles y récords]
        SE[Settings<br/>idioma, volumen, estilo]
        SK[SkinManager<br/>estilos y mundos]
        SR[SceneRouter<br/>transiciones]
        AU[Audio<br/>música y efectos]
    end
    MM[Menú principal] --> LS[Selector de niveles]
    LS -->|primera vez| IN[Intro]
    IN --> LV
    LS --> LV[Nivel]
    LV -->|meta| LC[Nivel completado]
    LC -->|siguiente| LV
    LC -->|último nivel| EN[Final y créditos]
    EN --> MM
    LV -->|sin vidas| GO[Game over]
    GO -->|reintentar| LV
```

| Pieza | Responsabilidad |
|---|---|
| `scripts/levels/level.gd` | Construye el nivel a partir de **datos exportados** (huecos, plataformas, bloques, pozas, monedas y meta), aplica el mundo temático y maneja vidas, tiempo y meta |
| `scripts/player/player.gd` | Física del jugador, nado, daño con retroceso e invulnerabilidad, animaciones |
| `scripts/enemies/enemy.gd` | Clase base: pisotón, daño y aplastado. Cada enemigo solo define cómo se mueve |
| `scripts/cinematics/` | `Cutscene` (franjas, subtítulos, saltar) y `CinematicStage` (cielo, luz, lluvia, faro) |
| `scripts/autoload/` | Estado global, progreso y ajustes guardados, estilos, transiciones y audio |

Cada nivel es una escena con su `level.gd` y datos editables desde el inspector de Godot: agregar un nivel nuevo es completar esos datos y registrarlo en `Progress.LEVELS`.

## Diseño de niveles justo y verificable

Una regla del proyecto es que **todo nivel tiene que poder completarse**. Para no depender solo de probarlo a mano, `tests/test_levels.gd` revisa los 7 niveles en cada Pull Request:

1. Arma un **grafo de superficies** (suelo, plataformas, bloques, plataformas móviles y que se desmoronan, superficie del agua).
2. Une dos superficies si el **salto real del jugador** llega de una a otra: usa su velocidad, fuerza de salto y gravedad, con un margen de seguridad, y descarta saltos que atraviesen bloques sólidos. Desde el agua usa un salto más débil.
3. Comprueba que desde el inicio se alcanzan **la meta y todas las monedas**.
4. Verifica reglas de ubicación justa: suelo para impulso y aterrizaje alrededor de los pinchos, enemigos lejos del inicio y de los bordes de los huecos, bolas de fuego solo desde la lava, paredes en los bordes del nivel y una meta que no se puede saltar por encima.

Para confirmar que la prueba detecta niveles rotos, se le quitó a propósito al 1-2 la plataforma que sube a la torre: la prueba falló como debía.

## Calidad: pruebas automatizadas y CI

**82 pruebas en 13 suites**, todas ejecutadas sin pantalla en GitHub Actions en cada Pull Request. Las que dependen del tiempo se verificaron a 60, 30 y 20 cuadros por segundo.

| Suite | Qué comprueba |
|---|---|
| `test_level_01` | Movimiento, plataformas de un solo sentido y reaparición |
| `test_collectibles` | Monedas, vidas y game over |
| `test_hazards` | Pinchos, plataformas móviles y que se desmoronan |
| `test_enemies` / `test_enemy_types` | Patrulla, pisotón, daño lateral y cada tipo de enemigo; mundos de lava y cielo |
| `test_water` | Nado, salida a la orilla, peces y faro final |
| `test_levels` | Alcanzabilidad y reglas de diseño de los 7 niveles |
| `test_skins` | Los dos estilos visuales y el cambio en vivo |
| `test_menus` | Menú, opciones, selector, pausa y transiciones |
| `test_progress` | Meta, tiempo, récords, desbloqueo y borrado de progreso |
| `test_cinematics` | Intro, tarjeta de nivel, final y créditos |
| `test_audio` | Buses, tema por mundo, efectos en cada acción y volúmenes |
| `test_i18n` | Tabla de traducciones completa y cambio de idioma |

| Workflow | Cuándo corre | Qué hace |
|---|---|---|
| [`validate.yml`](.github/workflows/validate.yml) | Cada PR y cada push a `main` | Importa el proyecto, lo ejecuta, busca errores y corre todas las pruebas |
| [`deploy-web.yml`](.github/workflows/deploy-web.yml) | Cada push a `main` | Exporta a Web y publica en GitHub Pages |
| [`release-builds.yml`](.github/workflows/release-builds.yml) | Al publicar un Release | Exporta Windows y Web y los adjunta al Release |

Las plantillas de exportación de Godot pesan 1.3 GB; `tools/fetch_templates.py` lee el índice del archivo remoto y descarga solo las plantillas necesarias (unos 110 MB).

## Arte, audio e idiomas

- **Arte:** el protagonista, el escarabajo, las monedas y los tiles del estilo principal se generaron con **ForgeGUI** y se redujeron a pixel art (`tools/build_skins.py`). El estilo alternativo usa **Kenney - Pixel Platformer (CC0)**. Los enemigos nuevos, la lava, el agua, la bandera y el faro son **diseños propios** dibujados por script (`tools/build_enemies.py`, `tools/build_props.py`), y los mundos se recolorean con paletas propias (`tools/build_themes.py`).
- **Audio:** toda la música y los efectos son **originales**, compuestos por código en estilo chiptune (`tools/build_audio.py`): ondas cuadradas, triangulares y ruido, sin muestras externas. Cada tema es un bucle de 16 compases con melodía, bajo, arpegio y batería.
- **Idiomas:** todos los textos viven en `translations/strings.csv` (español e inglés) y se usan como claves de traducción de Godot. La primera vez el juego toma el idioma del sistema.

## Estructura del proyecto

```
godot-platformer/
├── assets/            Arte (estilos, mundos, enemigos, objetos), audio e interfaz
├── scenes/            Escenas: niveles, jugador, enemigos, peligros, interfaz y cinemáticas
├── scripts/
│   ├── autoload/      GameState, Progress, Settings, SkinManager, SceneRouter, Audio
│   ├── cinematics/    Cutscene, CinematicStage, intro y final
│   ├── enemies/       Enemy (base) y cada tipo de enemigo
│   ├── hazards/       Pinchos, plataformas, bolas de fuego y agua
│   ├── levels/        Nivel genérico por datos
│   ├── player/        Jugador
│   ├── props/         Meta (bandera y faro)
│   └── ui/            HUD, menús, pausa, opciones, selector y pantallas de resultado
├── tests/             13 suites de pruebas automatizadas
├── tools/             Generadores de arte y audio, y descarga de plantillas
├── translations/      Textos en español e inglés
├── docs/media/        GIFs de este README
└── .github/workflows/ Validación, publicación web y descargas de los Releases
```

## Historial de versiones

Cada fase se integró con su propio Pull Request y tiene su [Release](https://github.com/VladimirRamirez07/godot-platformer/releases).

| Versión | Fase |
|---|---|
| v0.1.0 | Movimiento con game feel |
| v0.2.0 | Nivel con tiles y cámara |
| v0.3.0 | Monedas, vidas y HUD |
| v0.4.0 | Obstáculos y plataformas especiales |
| v0.5.0 | Enemigos y puntaje |
| v0.6.0 | Arte, animaciones y dos estilos visuales |
| v0.7.0 | Menú principal, pausa, opciones y transiciones |
| v0.8.0 | Meta, 3 niveles, selector y progreso guardado |
| v0.9.0 | Cinemáticas de intro y final |
| v0.10.0 | Mundos de lava y cielo, nuevos enemigos |
| v0.11.0 | Lago con nado y nivel final La Cumbre |
| v0.12.0 | Música y efectos originales |
| **v1.0.0** | Español e inglés, versión web y para Windows |

## Licencia y créditos

- Código bajo licencia [MIT](LICENSE).
- Arte alternativo y fondos: [Kenney - Pixel Platformer](https://kenney.nl/assets/pixel-platformer), licencia CC0 (`assets/skins/kenney/LICENSE_Kenney.txt`).
- Arte del estilo principal generado con [ForgeGUI](https://forgegui.com).
- Motor: [Godot Engine](https://godotengine.org) (MIT).

## Autor

**Axel Vladimir Ramirez** - Ingeniería del Software, Universidad Técnica Nacional (Costa Rica)

[![GitHub](https://img.shields.io/badge/GitHub-VladimirRamirez07-181717?logo=github)](https://github.com/VladimirRamirez07)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-Vladimir%20Ramirez-0A66C2?logo=linkedin&logoColor=white)](https://www.linkedin.com/in/vladimir-ramírez-303a433ba)
