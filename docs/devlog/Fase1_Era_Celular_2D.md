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

> [!success] Estado: Fase 1 Completada (v1.7 — NPCs Resistentes, 15 Mutaciones y Saturación por Comestibilidad) y verificada en **Godot 4.8-stable**
> - **Proyecto Godot:** `game/project.godot`
> - **Pruebas headless:** `154 passed, 0 failed` (`res://tests/test_era1_core.gd`)
> - **Compilación de scripts:** `20 scripts checked, 0 broken`
> - **Buses de audio:** `Master, SFX, Ambient` (`unknown bus references: 0`)
> - **Shaders:** `Compiled 3 shaders` (0 `SHADER ERROR`)
> - **Smoke runs:** `cell_world.tscn`, `main_menu.tscn` y `cell_editor.tscn` sin `SCRIPT ERROR` ni `ERROR:`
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
  - `microbial_world_gen.gd` — Generador procedural infinito determinista por semilla (`FastNoiseLite` dual: temperatura + nutrientes) con 4 biomas y datos separados del render.
  - `procedural_cell_gen.gd` — Generador determinista de genomas NPC (`7` arquetipos de silueta, paletas HSV moduladas por rol/bioma, `5` patrones, cilios y mutaciones anatómicas escaladas estrictamente por estrato `1..6`).
  - `food_chunk.gd/.tscn`, `cell_visual.gd`, `cell_camera.gd`, `soup_background.gd` (props entintados por bioma + parallax con culling), `player_cell.gd/.tscn` (movimiento infinito + ceremonia de mutación), `ai_cell.gd/.tscn` (FSM + estratos), `toxin_cloud.gd/.tscn`, `cell_world.gd/.tscn` (streaming de chunks `3x3`/`5x5`).
- **UI (`ui/`):**
  - `main_menu.gd/.tscn`, `cell_hud.gd/.tscn`, `cell_editor_canvas.gd` (lienzo interactivo de placa de Petri con 5 nodos de esculpido, *ghost preview*, simetría y rotación), `cell_editor.gd/.tscn`.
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

## 3. Catálogo de Partes (`Resource .tres` — 15 partes)

| ID | Nombre | Categoría | Dieta | Coste ADN | Bonificaciones / Habilidades |
| :--- | :--- | :--- | :--- | :---: | :--- |
| `mouth_filter` | Boca de Filtro | Boca | Herbívoro | 10 | +5 Vel, +5 Salud |
| `mouth_jaw` | Mandíbula Primitiva | Boca | Carnívoro | 15 | +10 Ataque |
| `mouth_proboscis` | Probóscide Mixta | Boca | Omnívoro | 25 | +5 Salud, +5 Ataque |
| `flagellum` | Flagelo Impulsor | Propulsión | — | 10 | +55 Vel, +1.5 Giro |
| `cilia_band` | Banda de Cilios | Propulsión | — | 12 | +28 Vel, +2.5 Giro |
| `tail_fin` | Aleta Caudal | Propulsión | — | 18 | +42 Vel, +1.0 Giro, +60 Impulso |
| `jet_nozzle` | Chorro Propulsor | Propulsión | — | 20 | +35 Vel, +140 Impulso, -0.25s CD Impulso |
| `spike` | Púas Quitinosas | Defensa / Ataque | — | 15 | +20 Salud, +14 Ataque |
| `armor_plate` | Placa Quitinosa | Defensa / Ataque | — | 18 | +38 Salud |
| `toxin_gland` | Glándula Tóxica | Defensa / Ataque | — | 20 | +10 Salud, **Nube Tóxica (`Q` / Clic der.)** |
| `stinger` | Aguijón Perforante | Defensa / Ataque | — | 22 | +4 Salud, +22 Ataque |
| `electro_organ` | Órgano Eléctrico | Defensa / Ataque | — | 24 | +12 Salud, +12 Ataque |
| `eyespot` | Ocelo Sensorial | Sensor | — | 10 | +12% Visión (zoom) |
| `chemoreceptor` | Cilio Quimiorreceptor | Sensor | — | 15 | +8% Visión, **Guía hacia comida cercana** |
| `compound_eye` | Ojo Compuesto | Sensor | — | 20 | +18% Visión |

> [!tip] Regla fiel a *Spore*
> Combinar **Boca de Filtro** + **Mandíbula Primitiva** convierte automáticamente a la célula en **Omnívora**, y quitar cualquier parte (conservando al menos 1 boca) devuelve el **100% del ADN**.

---

## 4. Controles y Cómo Ejecutar

- **Controles:** `WASD` / `Flechas` (nadar) · `Espacio` / `Shift` (impulso) · `Q` / `Clic derecho` (Nube Tóxica si equipaste `Glándula Tóxica`) · `E` / `Tab` (abrir/cerrar Editor Celular).
- **Abrir en el editor:** Abre Godot 4.8 y carga `c:\Proyectos\SporeLikeGame\game\project.godot` (escena principal: `res://ui/main_menu.tscn`).
- **Ejecutar suite completa headless:**
  ```powershell
  $GODOT = "C:\Users\juanj\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
  & $GODOT --headless --path "c:\Proyectos\SporeLikeGame\game" --import
  & $GODOT --headless --path "c:\Proyectos\SporeLikeGame\game" --script "c:\Proyectos\SporeLikeGame\.agents\skills\godot-gdscript\assets\check_scripts_compile.gd"
  & $GODOT --headless --path "c:\Proyectos\SporeLikeGame\game" --script "c:\Proyectos\SporeLikeGame\.agents\skills\godot-audio\assets\check_audio_buses.gd"
  & $GODOT --headless --path "c:\Proyectos\SporeLikeGame\game" --script res://tests/compile_shaders.gd
  & $GODOT --headless --path "c:\Proyectos\SporeLikeGame\game" --script res://tests/test_era1_core.gd
  ```

---

## 5. Iteración 1.2 Completada

- [x] **Arte vectorial SVG** (`game/assets/art_2d/`): `food_plant.svg`, `food_meat.svg`, `toxin_cloud.svg`, `icon_dna.svg`, `icon_diet_herb.svg`, `icon_diet_carn.svg`, `icon_diet_omni.svg` con paleta oficial **Natural Taxonomy**.
- [x] **Sistema de audio procedural (`godot-audio`)**: `default_bus_layout.tres` (`Master`, `SFX`, `Ambient`), autoload `AudioManager` con 8 SFX (`eat`, `dash`, `hit`, `kill`, `toxin`, `mutate`, `refund`, `evolve_ready`) + ambiente submarino en bucle y botón `Audio: ON/OFF` en el HUD.
- [x] **Shaders 2D (`godot-shaders`)**: `primordial_soup.gdshader` (caústicas/corrientes animadas) y `organic_pulse.gdshader` (pulso luminoso en comida y toxina) + test `compile_shaders.gd`.
- [x] **3 nuevas partes celulares y habilidades**: `jet_nozzle`, `toxin_gland` (`toxin_cloud.gd/.tscn` que daña y ralentiza `AICell`) y `chemoreceptor` (guía visual hacia la comida compatible más cercana).
- [x] **Partículas de impulso**: `CPUParticles2D` (`DashParticles`) en `PlayerCell`.

## 6. Iteración 1.3 Completada — Mundo Infinito, Biomas, Escala y Estratos

- [x] **Océano microbiano infinito y determinista (`microbial_world_gen.gd` + `cell_world.gd`)**:
  - Eliminado el muro circular fijo (`arena_radius`).
  - Streaming dinámico por chunks (`base_chunk_size = 920 px`, ventana `3x3` / `5x5` en estratos altos y descarga automática al alejarse).
  - Barrido automatizado de **200 semillas**: `0` fallos de determinismo, alta diversidad y los 4 biomas verificados.
- [x] **4 Ambientes microbianos con transición cromática continua (`primordial_soup.gdshader` en coordenadas de mundo + `soup_background.gd`)**:

| Bioma | Paleta | Rasgos artísticos en el fondo | Perfil ecológico |
| :--- | :--- | :--- | :--- |
| **Arrecife de Algas Luminosas** | Turquesa / `#6B8E75` / verde lima | Anillos coralinos y frondas entintadas | Abundancia vegetal (78% flora) |
| **Fumarolas Minerales** | Volcánico / `#B85D38` / `#FFC837` | Chimeneas terracota con achurado y brillo ámbar | Más depredadores y carne (56%), ADN x1.20 |
| **Abismo Bioluminiscente** | Índigo / `#6E4B9E` / cian brillante | Redes orgánicas/miceliales con nodos brillantes | Comida rica en ADN (x1.35) |
| **Corrientes de Detritos** | `#4A707A` / `#E8D8B8` / tinta nogal | Microfósiles en espiral y líneas de corriente cómic | Ecosistema equilibrado |

- [x] **Crecimiento continuo y ceremonia de mutación (`game_state.gd` + `player_cell.gd`)**:
  - El organismo escala continuamente (`organism_scale`, `TIER_SCALE_STEP = 1.38`) al ganar biomasa y añadir mutaciones, y los costes de ADN de las partes aumentan gradualmente en estratos superiores (`1.0 + 0.28 * (tier - 1)`), manteniendo **reembolso exacto del 100%** del valor pagado.
  - Al confirmar mutaciones en el editor (**«¡Mutar y Emerger!»**), la célula **se sumerge y desaparece girando** (`mutation_submerged`), actualiza el ecosistema/cámara/morfología, y **reaparece más grande** con rebote elástico y burbujas.
- [x] **Ecología paulatina por estratos (Tiers 1 a 5)**:

| Diferencia (`entidad - jugador`) | Interacción y lectura visual |
| :---: | :--- |
| `<= -2` | Microfauna/comida irrelevante: semitransparente en el fondo, sin colisión ni ADN. |
| `-1` | Menor: aún comestible o cazable, pero rinde menos (**35% ADN / 25% biomasa**) y las células IA huyen. |
| `0` | Ecosistema par: recompensa y peligro al **100%**. |
| `+1` | Gigante recién desbloqueado: comida rechazada con rebote (`¡Muy grande!`), depredadores muy peligrosos. |
| `>= +2` | Silueta abisal profunda aún no interactuable. |

## 7. Iteración 1.4 Completada — Sopa Primordial Fiel a Referencias y Economía Pausada

- [x] **SVGs orgánicos y comida vesicular (`game/assets/art_2d/`)** basados en [[era_celular_galeria]]:
  - Comida actualizada: `food_plant.svg` (vesícula verde-esmeralda translúcida con halo y cloroplastos) y `food_meat.svg` (glóbulo protoplásmico coral-terracota con núcleo y brillo húmedo).
  - Nuevas formaciones de entorno: `env_reef_mound.svg` (arrecife poroso entintado con ampollas y pólipos), `env_glow_coral.svg` (ramificaciones en «Y» bioluminiscentes), `env_protoplasm_web.svg` (puentes de membrana conectando colonias) y `env_biofilm_lobe.svg` (lóbulo gelatinoso con mitocondrias y cilios).
- [x] **Shader FBM tipo acuarela/nebulosa (`primordial_soup.gdshader`) + fondo multicapa (`soup_background.gd`)**:
  - 3 planos de profundidad: *bokeh* y siluetas de colonias lejanas (`0.38x`), islas agrupadas de formaciones orgánicas (~75% agua abierta) y suspensión ambiental decorativa (burbujas con brillo, esporas pulsantes y bacilos pasivos no interactuables).
  - Uniform `nebula_color` interpolado continuamente entre los 4 biomas (`Arrecife Turquesa Luminoso`, `Fumarolas Minerales`, `Abismo Bioluminiscente` y `Corrientes de Biofilm`).
- [x] **Células detalladas (`cell_visual.gd`)**: doble membrana translúcida, cilios periféricos ondulantes, núcleo con cromatina, mitocondrias ovaladas con cresta en zig-zag y vacuolas con brillo especular.
- [x] **Reducción de densidad y economía pausada de ADN**:
  - Comida por chunk (`920x920`): de `8–10` → **`1–3` vesículas** (`avg <= 3.2`).
  - Organismos IA por chunk: de `3–4` → **`0–2` células** (`avg <= 1.6`).
  - Mantenimiento `SpawnTimer`: `4.5 s` con topes máximos de `5` comidas y `3` células IA en `1800 px * tier_scale`.
  - ADN reducido: flora **`1–3 ADN`** (`1` en Tiers 1–2), carne **`2–4 ADN`** (`2` en Tiers 1–2), caza **`2–3 ADN`** (+`1–2` gotas), y en estrato `-1` el micro-alimento de `1–2 ADN` cae a **`0 ADN`** (solo biomasa: `+Biomasa (Micro)`).

## 8. Iteración 1.5 Completada — Editor Celular Interactivo estilo *Spore*

- [x] **Estado de diseño celular completo y retrocompatible (`game_state.gd`)**:
  - Nueva señal `cell_design_changed(design: Dictionary)` y estructuras `body_proportions` (`length_scale`, `front_width`, `mid_width`, `rear_width`), `appearance` (`body_color`, `core_color`, `pattern_id`, `show_cilia`, `custom_colors`) y `placed_parts` (cada instancia con `uid`, `part_id`, `angle`, `rot_offset`, `part_scale`, `mirror`, `paid_cost`).
  - APIs interactivas (`buy_and_place_part`, `move_placed_part`, `transform_placed_part`, `set_placed_part_mirror`, `remove_placed_part_by_uid`, `set_body_proportions`, `set_cell_appearance`) manteniendo `equipped_parts` y `buy_and_equip_part` / `remove_and_refund_part` 100% sincronizados.
- [x] **Contorno esculpido, 5 patrones y piezas en ángulos arbitrarios (`cell_visual.gd` + `player_cell.gd`)**:
  - Perfil paramétrico suave en 3 zonas (`get_contour_point`, `get_contour_normal`, `closest_contour_angle`) y renderizado individual (`draw_part_instance`) para las 9 partes ancladas en cualquier punto de la membrana con simetría bilateral opcional.
  - **5 patrones celulares**: `Translúcido`, `Motas`, `Franjas`, `Manto` y `Retícula`, más interruptor de **Cilios Periféricos**.
  - **Fidelidad 1:1 en juego real:** `PlayerCell` actualiza colisiones físicas, zona de boca/estela de partículas y visual tanto en tiempo real como durante la ceremonia de mutación (`play_mutation_emergence`), mientras `AICell` conserva compatibilidad total.
- [x] **Laboratorio Celular interactivo (`cell_editor_canvas.gd` + `cell_editor.tscn/.gd`)**:
  - Lienzo central tipo placa de Petri entintada con **5 nodos arrastrables** para esculpir largo/anchos del cuerpo, **vista previa fantasma** al elegir una pieza del catálogo, **clic y arrastre** para recolocar piezas alrededor del contorno, **pomo de rotación**, **rueda del ratón** para escalar (`Shift + Rueda` para rotar), **clic derecho / Supr** para quitar con **reembolso 100% ADN**, e interruptor **Simetría: ON/OFF**.
  - Panel izquierdo de pestañas (**Piezas** con filtros por categoría y botón `+` de acceso rápido / **Forma y Pintura** con deslizadores sincronizados, paletas de 8 colores de membrana y 8 de núcleo, 5 patrones y cilios), barra inspectora de pieza seleccionada y lista individual de piezas equipadas.
  - Verificación de layout responsivo **sin recortes ni desbordes** en `1280x720` y `1152x648` con foco inicial garantizado.

## 9. Iteración 1.6 Completada — Organismos NPC Procedurales Escalados por Estrato

- [x] **Generador determinista de genomas (`procedural_cell_gen.gd`)**:
  - RNG dedicado por semilla de especie (`species_seed`), separado del `eco_rng` del chunk para no alterar las densidades del mundo.
  - **7 arquetipos morfológicos** (`proto_sphere`, `torpedo`, `teardrop`, `flask`, `shield`, `hourglass`, `ribbon`) con transición suave desde silueta embrionaria en Estrato 1 hasta morfología plena en Estratos 3+.
  - **Paletas procedurales HSV** con diferenciación clara de rol (cálidas/venenosas en depredadores, botánicas/minerales en herbívoros/omnívoros), matiz de bioma, `5` patrones (`0..4`) y cilios opcionales.
  - **Escalado progresivo de mutaciones por tamaño (`cell_tier` `1..6`):**

| Estrato | Mutaciones extra | Piezas totales | Partes desbloqueadas |
| :---: | :---: | :---: | :--- |
| **1** (micro) | `0–1` | `1–2` | Boca base + `flagellum`, `eyespot`, `spike` (depredador) |
| **2** (pequeño) | `1–2` | `2–3` | + `chemoreceptor`, `spike` defensiva (herbívoro) |
| **3** (mediano) | `2–4` | `3–5` | + `mouth_proboscis`, `jet_nozzle`, `toxin_gland`, bocas dobles |
| **4** (grande) | `4–5` | `5–6` | Morfología compleja sin solapamientos |
| **5** (muy grande) | `5–7` | `6–8` | Alta especialización + colisiones ajustadas |
| **6** (coloso) | `6–8` | `7–9` | Fauna abisal máxima |

- [x] **Integración física y de combate (`microbial_world_gen.gd`, `cell_world.gd`, `ai_cell.gd`, `player_cell.gd`)**:
  - `AICell` aplica `visual.apply_cell_design(genome["design"])`, duplica su propio `CircleShape2D` escalado a sus proporciones y recibe bonos reales de velocidad, salud, ataque y visión según sus mutaciones y silueta.
  - Los NPCs herbívoros grandes que desarrollan púas (`has_defensive_spikes`) infligen daño defensivo al contacto si el jugador los embiste.
- [x] **Verificación headless (`test_procedural_npc_cells_and_tier_mutations`)**:
  - Barrido de **200 semillas** con `0` fallos de determinismo, crecimiento estrictamente monótono de mutaciones (`Tier 1 < Tier 2 < Tier 3 < Tier 4 < Tier 5`), `7` arquetipos, `5` patrones, cilios ON/OFF y `>= 30` colores distintos confirmados.

## 10. Iteración 1.7 Completada — NPCs Más Resistentes, 6 Mutaciones Nuevas y Saturación por Comestibilidad

- [x] **Mayor resistencia de organismos NPC (`ai_cell.gd`)**:
  - Vida base reforzada de `22/34` → **`40/56`** (mínimo `26.0`, y multiplicador `1.6x` sobre los bonos de salud por mutación/silueta) para combates más tácticos y menos letales de un solo toque.
- [x] **6 nuevas mutaciones jugables y procedurales (`resources/cell_parts/*.tres`, `part_catalog.gd`, `cell_visual.gd`, `procedural_cell_gen.gd`)**:
  - `cilia_band` (**Banda de Cilios**), `tail_fin` (**Aleta Caudal**), `armor_plate` (**Placa Quitinosa**), `stinger` (**Aguijón Perforante**), `compound_eye` (**Ojo Compuesto**) y `electro_organ` (**Órgano Eléctrico**). Catálogo total: **15 partes** con geometría entintada propia y presencia confirmada en los genomas NPC.
- [x] **Saturación cromática por saltos de comestibilidad (`game_state.gd`, `cell_saturation.gdshader`, `organic_pulse.gdshader`, `cell_visual.gd`, `ai_cell.gd`, `food_chunk.gd`, `cell_world.gd`)**:
  - `GameState` expone `SATURATION_STEPS = 4`, `continuous_tier`, `growth_step_changed`, `get_growth_step()`, `is_tier_edible()` y `get_entity_saturation(entity_tier)`.
  - Al cambiar de escalón de crecimiento (`growth_step_changed`), `CellWorld` refresca el shader de todas las células IA y partículas de comida en vivo:

| Diferencia (`entidad - jugador`) | Saturación de color | Lectura visual |
| :---: | :---: | :--- |
| `<= -2` | **`0%`** (caída inmediata) | Totalmente desaturado; ya demasiado pequeño para comer |
| `-1` o `0` | **`100%`** | Colores vívidos; comestible / interactuable |
| `+1` | **`35% / 50% / 65% / 80%`** | Gana saturación en 4 saltos discretos al crecer |
| `+2` | **`12% / 17% / 22% / 27%`** | Apagado lejano con ligero avance |
| `>= +3` | **`6%`** | Silueta casi grisácea |

- [x] **Verificación headless (`test_npc_health_mutations_and_saturation`)**:
  - Comprueba vida reforzada (`>= 30` pacífico, `>= 45` depredador en Estrato 1), aparición de las 6 mutaciones nuevas en 300 genomas NPC, saltos discretos de saturación, caída inmediata a `0.0` en Estrato `-2` y actualización real de los uniforms `saturation` en `FoodChunk` y `AICell`.

## 11. Siguiente Hito — Fase 2 (Era Criatura 3D)

- [ ] Prototipar escena 3D en `game/src/era_creature/` usando el renderizador **Forward+**.
- [ ] Implementar shader *Borderlands* 3D (`hint_depth_texture` + `hint_normal_roughness_texture` o *Inverted Hull* con tinta `#2B1E16`).
- [ ] Conectar la evolución desde `EraCompleteModal` hacia la escena 3D pasando dieta y **Rasgo de Consecuencia**.
- [ ] Crear primer modelo de criatura modular en **Blender** y exportarlo en `.glb` hacia `game/assets/models_3d/`.
