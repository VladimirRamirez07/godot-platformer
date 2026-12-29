# Pixel Leap

Juego plataformero 2D estilo Mario Bros desarrollado en Godot 4 (GDScript). Proyecto personal de portafolio, enfocado en lograr un game feel pulido: salto con gravedad variable, coyote time y buffer de entrada.

## Estado del proyecto

En desarrollo. Fase 0 (scaffold) completada.

## Tecnologias

- Godot Engine 4.8 (GDScript)
- Renderizador GL Compatibility (optimizado para 2D y exportacion a web)

## Estructura del proyecto

```
godot-platformer/
├── project.godot        Configuracion del proyecto (ventana, input, render)
├── icon.svg             Icono del proyecto
├── scenes/              Escenas (.tscn)
│   ├── main/            Escena principal
│   ├── player/          Escena del jugador
│   ├── levels/          Niveles
│   ├── enemies/         Enemigos
│   └── ui/              Interfaz de usuario
├── scripts/             Codigo GDScript
│   ├── player/
│   ├── enemies/
│   └── autoload/        Singletons globales
├── assets/              Recursos
│   ├── sprites/
│   ├── audio/
│   ├── fonts/
│   └── tilesets/
├── tests/               Pruebas automatizadas de jugabilidad
├── .github/workflows/   CI: validacion automatica de PRs
└── addons/              Plugins del editor
```

## Calidad y CI

Cada Pull Request se valida automaticamente con GitHub Actions:

- Importa el proyecto con Godot 4.8 en modo headless.
- Ejecuta la escena principal y falla si aparece cualquier error.
- Corre las pruebas de jugabilidad (`tests/`): que el jugador pueda pasar por debajo de las plataformas, subirse a ellas y reaparecer al caer.

Para correr las pruebas localmente:

```
godot --headless --path . --script res://tests/test_level_01.gd
```

## Como ejecutar

1. Instalar Godot 4.8 desde https://godotengine.org/download
2. Clonar este repositorio.
3. Abrir Godot, elegir "Importar" y seleccionar el archivo project.godot.
4. Presionar F5 o el boton Ejecutar.

## Controles

- Mover: flechas izquierda / derecha, o A / D
- Saltar: barra espaciadora, flecha arriba, o W

## Hoja de ruta

- Fase 0: Scaffold y estructura base (completada)
- Fase 1: Movimiento del jugador (correr y saltar con game feel)
- Fase 2: Colisiones, bloques y recoleccion de monedas
- Fase 3: Enemigos y maquina de estados
- Fase 4: Nivel jugable completo con meta
- Fase 5: Exportacion a web, sonido y pulido (README con badges y galeria de GIFs)

## Licencia

Este proyecto se distribuye bajo la licencia MIT. Ver el archivo LICENSE.

## Autor

Axel Vladimir Ramirez
