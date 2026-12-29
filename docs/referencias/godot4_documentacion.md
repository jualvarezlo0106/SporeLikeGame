---
title: Documentación Técnica de Godot 4 para Agentes
tags:
  - referencia
  - godot4
  - tecnologia
  - arquitectura
status: active
aliases:
  - Godot 4 Docs
  - Referencia Godot 4
---

# Documentación de Referencia: Godot 4 (Stable)

> [!info] Propósito de esta nota
> Guía técnica condensada para que tanto desarrolladores como agentes IA tengan siempre presentes las convenciones correctas de **Godot 4** al diseñar escenas, escribir **GDScript 2.0**, crear shaders estilo *Borderlands*, configurar físicas/UI e importar assets desde **Blender**, **Krita** e **Inkscape**.
>
> Volver al mapa del vault: [[00_Inicio_MOC]] · Ver decisión de motor: [[TECNOLOGIAS_Y_MOTOR]] · Ver diseño del juego: [[GDD_PROYECTO]]

---

## 1. Principios Centrales de Godot 4

1. **Nodos y Escenas (composición sobre herencia):**
   - Cada entidad modular (célula, órgano/parte, criatura, planta, herramienta, nodo neuronal) se diseña como una **escena reutilizable (`.tscn`)** compuesta por nodos especializados.
   - Prefiere añadir nodos hijos de comportamiento (ej. `HealthComponent`, `DietComponent`, `SenseEmitter`) en lugar de crear jerarquías de clases rígidas.
2. **Comunicación (*Call down, Signal up*):**
   - Los nodos padre pueden llamar métodos directamente a sus hijos.
   - Los nodos hijo emiten **señales (`signal`)** hacia arriba sin conocer quién las escucha.
   - Para comunicación entre sistemas globales (ej. cambio de Era, estado de ADN, Energía Neuronal), usa **Autoloads** pequeños y bien definidos o un bus de señales.
3. **Recursos personalizados (`Resource`):**
   - Ideales en *SporeLikeGame* para definir **datos editables desde el Inspector** sin hardcodear:
     - `DietData.gd` (herbívoro, carnívoro, omnívoro, multiplicadores).
     - `CellPartData.gd` / `CreaturePartData.gd` (coste ADN, estadísticas, ruta de escena/modelo, socket permitido).
     - `NeuronData.gd` (rama, prerrequisitos, coste de Energía Neuronal, efecto).
     - `MutationData.gd` (condición de aparición, efecto al madurar, icono).
4. **Ciclo de vida:**
   - `_ready()`: inicialización cuando el nodo y sus hijos ya están en el árbol.
   - `_process(delta)`: lógica visual, UI, cámara y animaciones no físicas.
   - `_physics_process(delta)`: movimiento y colisiones (`CharacterBody2D/3D`, `move_and_slide()`). **En Godot 4 `move_and_slide()` no recibe parámetros**; usa directamente la propiedad `velocity`.

---

## 2. Convenciones de GDScript 2.0 (Godot 4)

- **Usar tipado estático siempre que sea posible** (evita errores en tiempo de ejecución y mejora rendimiento):
  ```gdscript
  class_name CellController
  extends CharacterBody2D

  signal dna_gained(amount: int)

  @export var move_speed: float = 220.0
  @export var diet_type: StringName = &"omnivore"

  @onready var sprite: Sprite2D = $Sprite2D

  func _physics_process(delta: float) -> void:
      var input_dir: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
      velocity = velocity.lerp(input_dir * move_speed, 1.0 - exp(-8.0 * delta))
      move_and_slide()
  ```
- **Anotaciones clave de Godot 4 (no usar sintaxis vieja de Godot 3):**
  - `@export` en lugar de `export`
  - `@onready` en lugar de `onready`
  - `await signal_name` en lugar de `yield(...)`
  - `super()` en lugar de `.metodo()`
  - Conexión de señales por Callable: `area.body_entered.connect(_on_body_entered)` (no strings).
- **Nomenclatura estándar:** archivos y variables en `snake_case`, clases/nodos en `PascalCase`, constantes y enums en `UPPER_SNAKE_CASE`.

---

## 3. Arquitectura Recomendada por Era

### Era 1: Microbiana / Celular (2D nativo)
- **Movimiento y cuerpo:** `CharacterBody2D` con `CollisionShape2D` circular/cápsula y rotación suave hacia la velocidad.
- **Detección de comida, peligros y corrientes:** `Area2D` con **Capas y Máscaras de Colisión (`collision_layer` / `collision_mask`)** bien separadas (ej. `1=Jugador`, `2=ComidaVegetal`, `3=ComidaCarne`, `4=CélulaIA`, `5=Obstáculo`, `6=Sensor`).
- **Profundidad acuática:** `Parallax2D` (o `ParallaxBackground` según versión 4.x) para capas de plancton, burbujas y fondo marino con contraste bajo para destacar a las células.
- **Cámara:** `Camera2D` con suavizado de posición y *zoom* dinámico conforme la célula crece.
- **Contornos cartoon 2D:** Sprites importados de **Inkscape/Krita** con tinta marcada o shader `canvas_item` para brillo/resalte al detectar comida o recibir daño.

### Eras 2 y 3: Criatura 3D y Despertar de la Inteligencia
- **Renderizador:** `Forward+` (Vulkan) para mejor calidad de buffers de profundidad/normales en shaders estilo *Borderlands*.
- **Cuerpo y movimiento:** `CharacterBody3D` con `move_and_slide()`, gravedad manual (`velocity.y`), y `SpringArm3D` + `Camera3D` para cámara en tercera persona sin atravesar terreno.
- **Sentidos (*Ancestors*):** `Area3D` amplia / consultas de física periódicas (`Timer`, no cada frame) para escaneo de **Olfato, Oído e Inteligencia**, activando *highlights* visuales sobre objetos interactuables y depredadores.
- **IA de ecosistema y clan:** `NavigationRegion3D` + `NavigationAgent3D` junto a una máquina de estados finitos (FSM) o *utility AI* (huir, forrajear, cazar, seguir al líder, descansar).
- **Criaturas modulares y animación:** `Skeleton3D` con `BoneAttachment3D` para acoplar partes/herramientas en sockets + `AnimationTree` (mezclas de locomoción) e IK (`SkeletonIK3D` / modificadores de esqueleto según versión 4.x).
- **Zonas de Miedo / Dopamina:** `WorldEnvironment` o shader de post-proceso en pantalla con parámetro uniforme `fear_amount` (`0.0` = vívido *Borderlands*, `1.0` = tinta desaturada blanco/negro).

---

## 4. Shaders Estilo *Borderlands* en Godot 4

Ver referencia artística completa en [[arte_estilo_borderlands]].

### Modos principales de `.gdshader`
- `shader_type canvas_item;` → Era Celular 2D, efectos de UI, bordes de selección.
- `shader_type spatial;` → Criaturas 3D, terreno, props, *cel-shading* y contornos.

### Dos enfoques prácticos para contornos 3D
1. **Post-proceso por Profundidad y Normales (el más fiel a *Borderlands*):**
   - Quad frente a la cámara (o `MeshInstance3D` en el viewport) con material `spatial` (`render_mode unshaded, fog_disabled;`).
   - Lee las texturas de pantalla en Godot 4 mediante:
     - `uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;`
     - `uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;`
     - `uniform sampler2D normal_roughness_texture : hint_normal_roughness_texture, filter_nearest;`
   - Aplica detección de bordes (Sobel o diferencia en cruz) para siluetas gruesas (*depth*) y pliegues internos (*normals*), multiplicando además el control de saturación por `fear_amount`.
2. **Inverted Hull (muy rápido para prototipos y criaturas):**
   - Usar **`Next Pass`** en el material de la criatura con un shader `cull_front, unshaded;` que infla ligeramente los vértices en dirección `NORMAL` y los pinta en color tinta oscura.

> [!tip] Rendimiento en shaders
> En Godot 4, `hint_normal_roughness_texture` está disponible en el renderizador **Forward+**. Para mantener buen rendimiento en equipos modestos, prueba primero con `Compatibility` + *Inverted Hull* en prototipos rápidos si hay problemas de GPU, y activa *Forward+* para el pase completo de post-proceso.

---

## 5. UI, Editores y Red Neuronal (`Control` Nodes)

- Usa siempre un `CanvasLayer` para el HUD y pantallas superpuestas.
- Organiza layouts responsivos con `MarginContainer`, `VBoxContainer`, `HBoxContainer` y `GridContainer` (evita posicionar paneles con coordenadas fijas).
- Crea un **`Theme` global** (`.tres`) con `StyleBoxFlat` de esquinas redondeadas, bordes negros gruesos (`border_width = 3–4px`) y sombras desplazadas para un look de **novela gráfica / cómic**.
- Para la **Red Neuronal** (Era 3), puedes usar un contenedor con zoom/pan propio o `GraphEdit` personalizado con nodos visuales en forma de neuronas y conexiones tipo `Line2D` / `draw_bezier()`.

---

## 6. Pipeline Blender → Godot 4

1. **Formato recomendado:** **glTF 2.0 (`.glb`)** o importación directa de `.blend` (Godot 4 invoca a Blender en segundo plano si está instalado). Para control total en equipo, `.glb` exportado desde Blender suele ser más predecible en Git.
2. **Escala y ejes:** 1 unidad de Blender = 1 metro en Godot. Aplica escala y rotación (`Ctrl+A → Apply All Transforms`) antes de exportar. En glTF el frente del modelo apunta hacia **-Z** (y arriba **+Y**).
3. **Sufijos automáticos útiles al importar en Godot 4:**
   - `-col`: genera colisión estática triangular automáticamente desde esa malla.
   - `-convcol`: genera colisión convexa automáticamente.
   - `-colonly` / `-convcolonly`: usa la malla solo para colisión (no se renderiza).
   - `-noimp`: ignora el objeto al importar.
4. **Texturas de Krita e Inkscape:** Importar `.png` (albedo pintado con tinta) o `.svg` (iconos/células escalables). Para UI 2D y sprites en Era 1, verifica la configuración de mipmaps/compresión sin pérdida en el panel *Import*.

---

## 7. Estructura Recomendada de `game/` (cuando se inicialice el proyecto)

```text
game/
├── project.godot
├── assets/
│   ├── art_2d/         # Exports PNG/SVG desde Inkscape y Krita
│   ├── models_3d/      # Exports .glb desde Blender + texturas
│   ├── audio/          # SFX y música
│   └── fonts/          # Tipografías estilo cómic/cartoon
├── shaders/            # .gdshader (toon, outlines, fear_desaturation, 2D)
├── ui/                 # Themes (.tres), HUD, editores, Red Neuronal
├── resources/          # Scripts Resource (.gd) y datos (.tres)
├── src/
│   ├── core/           # Autoloads, gestión de Eras, guardado
│   ├── era_cell/       # Escenas y scripts 2D
│   ├── era_creature/   # Escenas y scripts 3D (supervivencia + editor)
│   └── era_mind/       # Red neuronal, sentidos, miedo/dopamina, clan
└── tests/              # Pruebas headless con GDScript
```

---

## 8. Directorio de Enlaces Oficiales de Godot 4 (Stable)

### Núcleo y Fundamentos
- [Portal Oficial de Documentación Godot 4 (Stable)](https://docs.godotengine.org/en/stable/)
- [Introducción y Primeros Pasos (2D y 3D)](https://docs.godotengine.org/en/stable/getting_started/introduction/index.html)
- [Referencia de GDScript](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/index.html)
- [Guía de Estilo de GDScript](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html)
- [Mejores Prácticas y Arquitectura de Escenas](https://docs.godotengine.org/en/stable/tutorials/best_practices/index.html)
- [Referencia Completa de Clases (API)](https://docs.godotengine.org/en/stable/classes/index.html)

### Sistemas Clave para *SporeLikeGame*
- [Tutoriales 2D (Era Celular)](https://docs.godotengine.org/en/stable/tutorials/2d/index.html)
- [Tutoriales 3D (Eras Criatura e Inteligencia)](https://docs.godotengine.org/en/stable/tutorials/3d/index.html)
- [Físicas 2D y 3D](https://docs.godotengine.org/en/stable/tutorials/physics/index.html)
- [Shaders (Lenguaje, CanvasItem, Spatial y Post-proceso)](https://docs.godotengine.org/en/stable/tutorials/shaders/index.html)
- [Interfaz de Usuario (Control Nodes y Themes)](https://docs.godotengine.org/en/stable/tutorials/ui/index.html)
- [Pipeline de Importación 3D (Blender / glTF 2.0)](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/index.html)

---

## 9. Skills Locales Relacionadas

Las skills específicas instaladas en `.agents/skills/` para trabajar con Godot 4 se coordinan desde la skill orquestadora **`sporelike-orchestrator`**:
`godot-gdscript`, `godot-nodes-scenes`, `godot-2d-movement`, `godot-3d-essentials`, `godot-physics`, `godot-shaders`, `godot-ui-control`, `godot-animation`, `godot-resources`, `godot-signals-groups`, `godot-audio`, `godot-gdscript-headless-testing`.
