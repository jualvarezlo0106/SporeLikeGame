---
title: Guía de Obsidian y Contexto para Agentes
tags:
  - obsidian
  - workflow
  - agentes
status: active
---

# Guía de Obsidian y Uso de Contexto para Agentes

> [!tip] ¿Por qué `docs/` es el Vault de Obsidian (y no la raíz del repositorio)?
> Al abrir `c:\Proyectos\SporeLikeGame\docs` como bóveda (*vault*) en Obsidian, la carpeta oculta `.obsidian/` con tus plugins, temas y estado de ventanas queda **aislada de la futura carpeta `game/` de Godot 4** y de `.agents/skills/`. Así evitas que Godot intente indexar configuraciones de Obsidian y mantienes el grafo visual limpio y enfocado solo en diseño, arte y referencias.

Volver al mapa principal: [[00_Inicio_MOC]]

---

## 1. Cómo Abrir el Proyecto en Obsidian

1. Abre **Obsidian**.
2. Selecciona **«Open folder as vault»** (Abrir carpeta como bóveda).
3. Elige la ruta:
   `c:\Proyectos\SporeLikeGame\docs`
4. Abre la nota **`00_Inicio_MOC.md`** como página inicial o abre **`Mapa_Proyecto.canvas`** para explorar todo de forma visual.

---

## 2. Convenciones para las Notas

Para que tanto tú como los agentes IA encuentren el contexto rápido y sin ambigüedad:

1. **Frontmatter YAML (propiedades):** Todo archivo `.md` en `docs/` lleva al inicio:
   ```yaml
   ---
   title: Título claro de la nota
   tags:
     - categoria
     - subtema
   status: active # draft | active | archived
   ---
   ```
2. **Wikilinks internos:** Usa `[[NombreDelArchivo]]` o `[[NombreDelArchivo|Texto Visible]]` para enlazar notas dentro de `docs/` (Obsidian actualiza los enlaces automáticamente si renombras un archivo).
3. **Enlaces Markdown externos:** Usa `[Texto](https://...)` únicamente para URLs web (como la documentación oficial de Godot 4).
4. **Callouts:** Usa bloques `> [!note]`, `> [!tip]`, `> [!important]`, `> [!warning]` o `> [!success]` para resaltar decisiones y advertencias clave.
5. **Tags recomendados:**
   - `#moc`, `#gdd`, `#tecnologia`, `#godot4`, `#referencia`, `#arte`, `#era1`, `#era2`, `#era3`, `#decision`.

---

## 3. Cómo Aprovechan los Agentes este Vault

- En la raíz del repositorio, `AGENTS.md` indica a cualquier agente que:
  1. **Godot 4** es el motor decidido.
  2. La skill **`sporelike-orchestrator`** en `.agents/skills/sporelike-orchestrator/SKILL.md` define qué skills cargar en cada tarea.
  3. **`docs/00_Inicio_MOC.md`** es la puerta de entrada al contexto del proyecto.
- Al añadir nuevas ideas en [[arte_ideas/README|arte_ideas/]] o decisiones de diseño en [[GDD_PROYECTO]], **usa notas breves bien enlazadas con `[[wikilinks]]`**: eso permite que los agentes lean solo las notas relevantes en vez de cargar todo el proyecto de golpe.

## 4. Plugins Opcionales Recomendados en Obsidian

- **Dataview** o **Bases** (nativo) — para listar tareas, referencias o ideas de arte por `status` o `tags`.
- **Excalidraw** (opcional) — si quieres hacer bocetos rápidos de UI, células o la Red Neuronal directamente dentro del vault.
- **Obsidian Git** (opcional) — si quieres respaldar cambios del vault automáticamente junto al repositorio principal.
