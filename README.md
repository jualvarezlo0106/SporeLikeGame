# SporeLikeGame (Nombre Provisional)

> **Concepto central:** Un videojuego de evolución biológica y cognitiva que comienza en la **era microbiana en 2D** y evoluciona hacia un mundo **macroscópico en 3D**, combinando la personalización modular y progresión por dietas/ADN de ***Spore*** con la red neuronal, generaciones, sentidos, miedo/dopamina y aprendizaje por descubrimiento de ***Ancestors: The Humankind Odyssey***.

**Dirección de arte:** Estética *cartoon* / novela gráfica de **líneas marcadas** y **colores vívidos**, inspirada en el enfoque visual de ***Borderlands*** (tinta integrada + contornos marcados), adaptada para ser legible, atractiva y viable para desarrollo indie.

---

## Estado Actual del Proyecto

- **Fase:** `Fase 1 Completada — Era Celular 2D v1.7 (15 Mutaciones · Saturación por Comestibilidad · NPCs Procedurales)`
- **Repositorio oficial:** [github.com/jualvarezlo0106/SporeLikeGame](https://github.com/jualvarezlo0106/SporeLikeGame.git) (rama `main`)
- **Motor gráfico decidido:** **Godot 4.8-stable** (2D nativo + 3D Forward+/Vulkan, GDScript 2.0)
- **Stack creativo:** **Blender** · **Krita** · **Inkscape** · **Obsidian**
- **Estado jugable:** Era Celular 2D v1.7 completa en `game/` (`154 passed, 0 failed`, 20 scripts OK, 3 shaders OK, 3 buses de audio OK, sweep de 200 semillas OK). Ver [Devlog Fase 1](docs/devlog/Fase1_Era_Celular_2D.md).

---

## Estructura del Repositorio

```text
c:\Proyectos\SporeLikeGame\
├── AGENTS.md                        # Regla raíz siempre activa para agentes IA
├── README.md                        # Este resumen ejecutivo
├── skills-lock.json                 # Lockfile de skills instaladas con skills.sh
├── .agents/skills/                  # Skills locales (Godot 4, Game Dev, Blender, Krita, Inkscape + Orquestador)
├── docs/                            # Vault de Obsidian (abrir esta carpeta en Obsidian)
│   ├── 00_Inicio_MOC.md             # Página principal (Map of Content) del vault
│   ├── Mapa_Proyecto.canvas         # Mapa visual interactivo en Obsidian Canvas
│   ├── GDD_PROYECTO.md              # Documento maestro de diseño
│   ├── TECNOLOGIAS_Y_MOTOR.md       # Comparativa y decisión oficial: Godot 4
│   ├── GUIA_OBSIDIAN_Y_AGENTES.md   # Cómo usar Obsidian y el contexto para agentes
│   └── referencias/                 # Godot 4, Spore, Ancestors, Borderlands + arte_ideas/
└── game/                            # Proyecto Godot 4.8-stable (Era Celular 2D jugable + tests)
    ├── project.godot                # Configuración principal (escena: res://ui/main_menu.tscn)
    ├── assets/art_2d/               # Iconos y sprites vectoriales SVG (paleta Natural Taxonomy)
    ├── shaders/                     # Shaders 2D (primordial_soup, organic_pulse, cell_saturation)
    ├── default_bus_layout.tres      # Buses de audio: Master, SFX, Ambient
    ├── resources/cell_parts/        # 15 partes modulares (.tres)
    ├── src/core/                    # Autoloads PartCatalog, GameState y AudioManager
    ├── src/era_cell/                # Mundo infinito procedural, biomas, estratos, célula, IA, toxina
    ├── ui/                          # Tema Natural Taxonomy, menú, HUD y editor celular
    └── tests/                       # Pruebas headless (test_era1_core.gd, compile_shaders.gd)
```

---

## Cómo Probar el Juego (Era Celular 2D)

1. Abre **Godot 4.8** e importa `c:\Proyectos\SporeLikeGame\game\project.godot`.
2. Pulsa **Play (F5)**. Controles: `WASD` / `Flechas` (nadar), `Espacio` / `Shift` (impulso), `Q` / `Clic derecho` (Nube Tóxica si equipas `Glándula Tóxica`), `E` / `Tab` (abrir **Laboratorio Celular interactivo**: arrastra nodos para esculpir proporciones, coloca/mueve/rota piezas con simetría bilateral, usa rueda para escalar, clic derecho o `Supr` para quitar con reembolso 100% ADN y personaliza colores/patrones).
3. Pruebas automatizadas headless:
   ```powershell
   $GODOT = "C:\Users\juanj\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
   & $GODOT --headless --path "c:\Proyectos\SporeLikeGame\game" --script res://tests/test_era1_core.gd
   ```

---

## Índice de Documentación

### Obsidian Vault (`docs/`)
- [docs/00_Inicio_MOC.md](docs/00_Inicio_MOC.md) — **Inicio / Map of Content (MOC)** del Vault de Obsidian.
- [docs/Mapa_Proyecto.canvas](docs/Mapa_Proyecto.canvas) — **Mapa visual interactivo** con todas las áreas, referencias y skills.
- [docs/GDD_PROYECTO.md](docs/GDD_PROYECTO.md) — **Documento Maestro de Diseño (GDD):** visión, pilares, bucle de juego por eras, dirección de arte y hoja de ruta.
- [docs/TECNOLOGIAS_Y_MOTOR.md](docs/TECNOLOGIAS_Y_MOTOR.md) — **Decisión de Motor Gráfico (Godot 4):** comparativa técnica y stack complementario.
- [docs/GUIA_OBSIDIAN_Y_AGENTES.md](docs/GUIA_OBSIDIAN_Y_AGENTES.md) — **Guía de Obsidian:** cómo abrir `docs/` como bóveda y convenciones de notas para agentes.
- [docs/FLUJO_GIT_Y_COMMITS.md](docs/FLUJO_GIT_Y_COMMITS.md) — **Política Git:** cuándo hacer `commit` y `push`, formato Conventional Commits y Git LFS.

### Documentación Técnica y Referencias
- [docs/referencias/README.md](docs/referencias/README.md) — Índice de referencias.
- [docs/referencias/godot4_documentacion.md](docs/referencias/godot4_documentacion.md) — **Documentación de Godot 4 para agentes:** arquitectura, GDScript 2.0, nodos por era, shaders *Borderlands*, UI, pipeline Blender → Godot y enlaces oficiales estables.
- [docs/referencias/spore_mecanicas.md](docs/referencias/spore_mecanicas.md) — Mecánicas de *Spore*.
- [docs/referencias/ancestors_mecanicas.md](docs/referencias/ancestors_mecanicas.md) — Mecánicas de *Ancestors: The Humankind Odyssey*.
- [docs/referencias/arte_estilo_borderlands.md](docs/referencias/arte_estilo_borderlands.md) — Desglose artístico y técnico del estilo *Borderlands* + paleta oficial **Natural Taxonomy**.
- [docs/referencias/arte_ideas/README.md](docs/referencias/arte_ideas/README.md) — **30 referencias completas** en 4 galerías:
  - [Era Celular 2D (5)](docs/referencias/arte_ideas/era_celular_2d/era_celular_galeria.md)
  - [Criaturas 3D y Borderlands (15)](docs/referencias/arte_ideas/criaturas_3d/criaturas_galeria.md)
  - [Entornos Primordiales — Nano Banana (5)](docs/referencias/arte_ideas/entornos/entornos_galeria.md)
  - [UI y Paleta Oficial (5)](docs/referencias/arte_ideas/ui_y_paletas/ui_paletas_galeria.md)

### Agentes y Skills Locales
- [AGENTS.md](AGENTS.md) — Reglas base siempre activas del repositorio.
- [.agents/skills/sporelike-orchestrator/SKILL.md](.agents/skills/sporelike-orchestrator/SKILL.md) — **Skill Orquestadora:** matriz que indica qué skill y qué tecnología usar en cada tarea (Godot 4, Game Dev, Blender, Krita, Inkscape, Obsidian).
- Skills instaladas en `.agents/skills/` (30 en total, incluyendo el orquestador):
  - **Orquestador:** `sporelike-orchestrator`
  - **Godot 4 (12):** `godot-gdscript`, `godot-nodes-scenes`, `godot-2d-movement`, `godot-3d-essentials`, `godot-physics`, `godot-shaders`, `godot-ui-control`, `godot-animation`, `godot-resources`, `godot-signals-groups`, `godot-audio`, `godot-gdscript-headless-testing`
  - **Game Dev general (9):** `game-feel`, `game-ui-ux`, `physics-tuning`, `shader-programming`, `game-ai`, `camera-systems`, `save-systems`, `survival-crafting`, `procedural-gen`
  - **Blender + Export (6):** `blender-core`, `blender-stylized-npr`, `blender-character-rigging`, `blender-export-pipelines`, `blender-game-optimization`, `godot-export`
  - **Krita & Inkscape (2):** `krita`, `inkscape`

---

## Cómo Abrir en Obsidian

1. Abre **Obsidian** → **Open folder as vault**.
2. Selecciona `c:\Proyectos\SporeLikeGame\docs`.
3. Abre `00_Inicio_MOC.md` o `Mapa_Proyecto.canvas`.
