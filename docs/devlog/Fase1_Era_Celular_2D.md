---
title: Devlog — Fase 1 Vertical Slice (Era Celular 2D)
tags:
  - devlog
  - era1
  - godot4
  - celular_2d
status: active
aliases:
  - Devlog Fase 1
  - Vertical Slice Era 1
---

# Devlog — Fase 1: *Vertical Slice* de la Era Celular 2D

> [!success] Estado: Jugable y verificado en **Godot 4.8-stable**
> - **Proyecto Godot:** `game/project.godot`
> - **Pruebas headless:** `28 passed, 0 failed` (`res://tests/test_era1_core.gd`)
> - **Compilación de scripts:** `14 scripts checked, 0 broken`
> - **Smoke runs:** `cell_world.tscn` y `main_menu.tscn` sin `SCRIPT ERROR` ni `ERROR:`
>
> Relacionados: [[00_Inicio_MOC]] · [[GDD_PROYECTO]] · [[godot4_documentacion]] · [[spore_mecanicas]] · [[era_celular_galeria]] · [[ui_paletas_galeria]]

---

## 1. Arquitectura Implementada

```mermaid
flowchart TD
    Menu["main_menu.tscn (Selector de Dieta)"] --> World["cell_world.tscn"]
    subgraph Autoloads["Autoloads Globales"]
        PC["PartCatalog (6 .tres)"]
        GS["GameState (ADN, Biomasa, Dieta, Rasgo)"]
    end
    PC --> GS
    GS <--> Player["PlayerCell (CharacterBody2D)"]
    GS <--> HUD["CellHUD (CanvasLayer)"]
    GS <--> Editor["CellEditor (Pausa + Reembolso 100%)"]
    Player --> Vis["CellVisual (Cartoon + Tinta #2B1E16)"]
    Player --> Cam["CellCamera (Trauma Shake + Zoom)"]
    World --> Food["FoodChunk (Planta / Carne)"]
    World --> AI["AICell (FSM: Wander / Flee / Chase)"]
    World --> BG["SoupBackground (Sopa Primordial)"]
```

### Archivos creados en `game/`
- **Configuración y tema:**
  - `project.godot` — Godot `4.8`, `Forward Plus`, stretch `canvas_items`/`expand`, tema global, nombres de capas físicas y mapa de entradas.
  - `icon.svg` — Icono vectorial estilo cómic con paleta oficial.
  - `ui/natural_taxonomy_theme.tres` — Tema global `StyleBoxFlat` con paleta **Natural Taxonomy** (`#E8D8B8`, `#2B1E16`, `#6B8E75`, `#B85D38`, `#4A707A`, `#FFC837`).
- **Núcleo y datos:**
  - `src/resources/cell_part_data.gd` — Clase `Resource` tipada (`CellPartData`).
  - `resources/cell_parts/*.tres` — 6 partes modulares.
  - `src/core/part_catalog.gd` — Autoload de catálogo (`preload`).
  - `src/core/game_state.gd` — Autoload de estado evolutivo, señales tipadas, dieta dinámica, reembolso 100% ADN y cálculo de rasgo de consecuencia (Verde/Azul/Rojo).
- **Era Celular 2D (`src/era_cell/`):**
  - `food_chunk.gd/.tscn`, `cell_visual.gd`, `cell_camera.gd`, `soup_background.gd`, `player_cell.gd/.tscn`, `ai_cell.gd/.tscn`, `cell_world.gd/.tscn`.
- **UI (`ui/`):**
  - `main_menu.gd/.tscn`, `cell_hud.gd/.tscn`, `cell_editor.gd/.tscn`.
- **Pruebas:**
  - `tests/test_era1_core.gd` — Suite automatizada `SceneTree` (catálogo, economía ADN/reembolso, trigger de evolución, movimiento/alimentación física, layout y foco UI en `1280x720` y `1152x648`).

---

## 2. Capas de Física 2D

| Bit | Nombre (`layer_names`) | Uso |
| :---: | :--- | :--- |
| 1 | `player` | `PlayerCell` (`CharacterBody2D`) |
| 2 | `plant_food` | `FoodChunk` vegetal (`Area2D`) |
| 3 | `meat_food` | `FoodChunk` cárnico (`Area2D`) |
| 4 | `ai_cell` | `AICell` herbívora y depredadora (`CharacterBody2D`) |
| 5 | `world_bounds` | Reservada para obstáculos/muros de arena |

---

## 3. Catálogo Inicial de Partes (`Resource .tres`)

| ID | Nombre | Categoría | Dieta | Coste ADN | Bonificaciones |
| :--- | :--- | :--- | :--- | :---: | :--- |
| `mouth_filter` | Boca de Filtro | Boca | Herbívoro | 10 | +5 Vel, +5 Salud |
| `mouth_jaw` | Mandíbula Primitiva | Boca | Carnívoro | 15 | +10 Ataque |
| `mouth_proboscis` | Probóscide Mixta | Boca | Omnívoro | 25 | +5 Salud, +5 Ataque |
| `flagellum` | Flagelo Impulsor | Propulsión | — | 10 | +55 Vel, +1.5 Giro |
| `spike` | Púas Quitinosas | Defensa / Ataque | — | 15 | +20 Salud, +14 Ataque |
| `eyespot` | Ocelo Sensorial | Sensor | — | 10 | +12% Visión (zoom) |

> [!tip] Regla fiel a *Spore*
> Combinar **Boca de Filtro** + **Mandíbula Primitiva** convierte automáticamente a la célula en **Omnívora**, y quitar cualquier parte (conservando al menos 1 boca) devuelve el **100% del ADN**.

---

## 4. Controles y Cómo Ejecutar

- **Controles:** `WASD` / `Flechas` (nadar) · `Espacio` / `Shift` (impulso) · `E` / `Tab` (abrir/cerrar Editor Celular).
- **Abrir en el editor:** Abre Godot 4.8 y carga `c:\Proyectos\SporeLikeGame\game\project.godot` (escena principal: `res://ui/main_menu.tscn`).
- **Ejecutar pruebas headless:**
  ```powershell
  $GODOT = "C:\Users\juanj\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
  & $GODOT --headless --path "c:\Proyectos\SporeLikeGame\game" --import
  & $GODOT --headless --path "c:\Proyectos\SporeLikeGame\game" --script res://tests/test_era1_core.gd
  ```

---

## 5. Próxima Iteración (Fase 1.2 → Fase 2)

- [ ] Reemplazar gráficos procedurales `_draw()` por sprites SVG/PNG entintados hechos en **Inkscape / Krita** usando [[era_celular_galeria]] como guía.
- [ ] Añadir **SFX procedurales/editados** con `godot-audio` (comer, impulso, golpe, mutación, evolución).
- [ ] Ampliar el catálogo con **Chorro Propulsor**, **Glándula Tóxica** y **Cilio Sensorial**.
- [ ] Añadir shader `canvas_item` de burbujas/caústicas suaves en la sopa primordial.
- [ ] Prototipar la **transición a la Era 2 (Criatura 3D)** con shader *Borderlands* (outlines por profundidad/normales).
