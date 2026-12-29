---
name: sporelike-orchestrator
description: >-
  Skill orquestadora principal de SporeLikeGame. Activar siempre antes de diseñar,
  programar, crear shaders, construir UI, modelar en Blender, texturizar en Krita,
  vectorizar en Inkscape, ajustar físicas o actualizar documentación del vault de
  Obsidian. Define qué skills locales usar, en qué momento y qué tecnología emplear
  para cada tarea del proyecto (Godot 4 + Blender + Krita + Inkscape + Obsidian).
---

# Orquestador de Skills y Tecnologías — SporeLikeGame

Esta es la **guía maestra de enrutamiento** para cualquier agente que trabaje en `SporeLikeGame` (evolución desde Era Celular 2D hasta Eras Macroscópicas 3D combinando *Spore* + *Ancestors* con estilo *cartoon* / *Borderlands*).

> [!important] Contexto base antes de empezar cualquier tarea
> 1. Lee `docs/00_Inicio_MOC.md` para ubicarte en el estado del diseño y enlaces del Vault de Obsidian.
> 2. Consulta `docs/referencias/godot4_documentacion.md` para convenciones de Godot 4, arquitectura y enlaces oficiales.
> 3. Si la tarea es visual o de UI, revisa `docs/referencias/arte_estilo_borderlands.md` y lo que haya en `docs/referencias/arte_ideas/`.

---

## 1. Stack Oficial del Proyecto

| Tecnología | Rol Principal | Cuándo usarla (y cuándo NO) |
| :--- | :--- | :--- |
| **Godot 4** (GDScript 2.0) | Motor del juego (Era 1 en 2D nativo; Eras 2–3 en 3D Forward+/Vulkan) | **Usar para:** escenas, nodos, lógica de juego, físicas 2D/3D, IA, UI/HUD, red neuronal, audio, shaders toon/outlines y pruebas automatizadas. **No usar para:** esculpir mallas complejas ni pintar texturas elaboradas desde cero. |
| **Blender** | Pipeline 3D | **Usar para:** modelado *low/mid-poly* de criaturas modulares (piezas con sockets), props/biomas, retopología, UVs, *rigging*, animaciones base y exportación **glTF 2.0 (`.glb`)** o `.blend` directo. |
| **Krita** | Arte 2D raster y texturas pintadas | **Usar para:** texturas *painterly* con líneas de tinta y achurado (*crosshatching*) para el estilo *Borderlands*, fondos acuáticos/celestes, arte conceptual e ilustraciones raster. |
| **Inkscape** | Arte vectorial (`.svg`) | **Usar para:** sprites vectoriales limpios de células base y orgánulos, iconos de dieta/sentidos, nodos/emblemas de la Red Neuronal, tipografías y marcos de UI escalables con trazos negros marcados. |
| **Obsidian** (`docs/`) | Base de conocimiento y contexto | **Usar para:** GDD, decisiones técnicas, referencias, bitácora de hitos, mapas `.canvas` y organización de ideas de arte. **Mantener `.obsidian/` dentro de `docs/`** para no mezclarlo con `game/`. |

---

## 2. Matriz de Enrutamiento de Skills Locales

Carga **solo las skills necesarias** para la tarea actual:

### A. Arquitectura y Código Base (Godot 4)
| Situación / Tarea | Skills a activar |
| :--- | :--- |
| Estructurar escenas, composición de nodos, jerarquías | `godot-nodes-scenes` |
| Escribir o refactorizar scripts en GDScript 2.0 | `godot-gdscript` |
| Comunicación desacoplada (*call down, signal up*), grupos | `godot-signals-groups` |
| Datos de partes celulares/criaturas, dietas, neuronas, mutaciones (`Resource`) | `godot-resources` |
| Guardar/cargar partidas, progreso generacional y evolutivo | `save-systems` |
| Pruebas automáticas sin interfaz gráfica (CI / verificación) | `godot-gdscript-headless-testing` |

### B. Era 1 — Microbiana / Celular (2D)
| Situación / Tarea | Skills a activar |
| :--- | :--- |
| Movimiento acuático 2D, inercia, rotación suave, flagelos | `godot-2d-movement` |
| Colisiones, capas/máscaras, detección de comida y depredadores | `godot-physics`, `physics-tuning` |
| Jugo (*game feel*): *hitstop*, *squash & stretch*, partículas, feedback al comer | `game-feel` |
| Generación procedural de sopa primordial / plancton / flora | `procedural-gen` |

### C. Eras 2 y 3 — Criatura 3D y Despertar de la Inteligencia
| Situación / Tarea | Skills a activar |
| :--- | :--- |
| Escenas 3D, iluminación, entorno, navegación y transformaciones | `godot-3d-essentials` |
| Cámara en tercera persona, seguimiento, colisión, transiciones | `camera-systems` |
| Animaciones esqueléticas, `AnimationTree`, transiciones e IK | `godot-animation` |
| Físicas 3D, pendientes, detección de terreno y áreas sensoriales | `godot-physics`, `physics-tuning` |
| IA de ecosistema, presas, depredadores y comportamiento de manada/clan | `game-ai` |
| Necesidades metabólicas (hambre/sed/sueño), recolección y herramientas por experimentación | `survival-crafting` |
| Biomas, distribución de flora/fauna o rasgos procedurales | `procedural-gen` |

### D. Estilo *Borderlands*, Shaders y Post-Proceso
| Situación / Tarea | Skills a activar |
| :--- | :--- |
| Shaders en Godot 4 (`canvas_item`, `spatial`, `hint_depth_texture`, `hint_normal_roughness_texture`) | `godot-shaders` |
| Principios matemáticos de outlines (Sobel, normales, profundidad), *cel-shading*, desaturación por Zona de Miedo | `shader-programming` |
| Preparar estética NPR / tinta en Blender antes de exportar | `blender-stylized-npr` |

### E. Interfaz (UI/HUD), Red Neuronal y Editores
| Situación / Tarea | Skills a activar |
| :--- | :--- |
| Nodos `Control`, contenedores responsivos, `Theme` y `StyleBoxFlat` estilo cómic | `godot-ui-control` |
| Ergonomía, legibilidad, UX del Editor Celular/Criaturas, árbol neuronal y HUD | `game-ui-ux` |

### F. Audio y Señales Sonoras (*Ancestors*)
| Situación / Tarea | Skills a activar |
| :--- | :--- |
| Buses de audio, efectos posicionales 2D/3D, señales sonoras de esquive/intimidación, latidos de miedo | `godot-audio` |

### G. Pipeline de Arte (Blender → Krita → Inkscape → Godot)
| Situación / Tarea | Skills a activar |
| :--- | :--- |
| Modelado, colección y flujo general en Blender | `blender-core` |
| Estilizado NPR, contornos e iluminación toon en Blender | `blender-stylized-npr` |
| Esqueletos, pesos, huesos de extremidades modulares y sockets | `blender-character-rigging` |
| Presupuesto de polígonos, LODs, atlases y limpieza para juego | `blender-game-optimization` |
| Exportación general desde Blender | `blender-export-pipelines` |
| Exportación específica **Blender → Godot 4** (`.glb`/`.gltf`, escalas, colisiones) | `godot-export` |
| Texturas pintadas a mano con tinta/achurado, capas, pinceles y export PNG en Krita | `krita` |
| Gráficos vectoriales SVG, iconos, diagramas, células limpias y UI en Inkscape | `inkscape` |

### H. Documentación y Contexto (Obsidian)
| Situación / Tarea | Skills a activar |
| :--- | :--- |
| Crear/editar notas `.md` del vault (`docs/`) con frontmatter YAML, wikilinks y callouts | `obsidian-markdown` *(plugin Obsidian)* |
| Crear/actualizar mapas visuales `.canvas` en `docs/` | `json-canvas` *(plugin Obsidian)* |

---

## 3. Reglas de Momento y Secuencia de Trabajo

1. **Prototipar primero, embellecer después:**
   - En mecánicas nuevas, usa formas simples con contorno negro grueso en Godot + `godot-gdscript` / `godot-2d-movement` / `game-feel`.
   - Solo pasa a Blender/Krita/Inkscape una vez validada la escala, velocidad y lectura jugable.
2. **Convención de exportación de assets:**
   - Vectores de Inkscape → exportar como `.svg` (limpios, trazos convertidos si usan efectos especiales) o `.png` de alta resolución para sprites/texturas UI.
   - Texturas de Krita → guardar fuente `.kra` en carpeta de trabajo artística y exportar `.png` (sRGB para albedo, Non-Color/lineal para máscaras) hacia `game/assets/`.
   - Modelos de Blender → guardar `.blend` y exportar **`.glb` (glTF 2.0)** con escala aplicada (`Ctrl+A`), orientación estándar Godot (**-Z adelante, +Y arriba**) y nombres de colisión con sufijo `-col` cuando aplique.
3. **Al cerrar un hito o decisión técnica:**
   - Actualiza las notas correspondientes en `docs/` con frontmatter YAML y enlaza desde `docs/00_Inicio_MOC.md`.
   - Si agregaste/quitaste skills locales, refleja el cambio en este archivo (`sporelike-orchestrator`).
4. **Cierre en Git (commits y push):**
   - Sigue `docs/FLUJO_GIT_Y_COMMITS.md`: revisa `git status`, haz un commit atómico con **Conventional Commits** en español solo cuando el trabajo esté verificado, y realiza `git push origin main` al completar el bloque/hito (sin subir secretos, cachés `.godot/` ni `workspace*.json` de Obsidian).
