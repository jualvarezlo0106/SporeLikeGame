# Reglas del Proyecto — SporeLikeGame

- **Motor gráfico decidido:** **Godot 4** (GDScript tipado estático, 2D nativo para Era Celular y 3D Forward+/Vulkan para Eras Macroscópicas).
- **Herramientas creativas del stack:** **Blender** (modelado low/mid-poly, rigging y exportación `.glb`/`.blend`), **Krita** (texturas pintadas con tinta/achurado y arte 2D), **Inkscape** (SVG para iconos, UI y células base).
- **Estructura del repositorio:**
  - `docs/` — **Vault de Obsidian** (documentación maestra, referencias, ideas de arte y mapas `.canvas`). Punto de entrada: `docs/00_Inicio_MOC.md`.
  - `.agents/skills/` — **Skills locales** del proyecto (Godot 4, Game Dev, Blender, Krita, Inkscape y la skill orquestadora `sporelike-orchestrator`).
  - `game/` — *(Futura)* carpeta del proyecto Godot 4 (`project.godot`).
- **Enrutamiento obligatorio de skills:** Antes de implementar sistemas, shaders, UI, físicas, assets 3D/2D o actualizar documentación, activa y sigue la skill local **`sporelike-orchestrator`** (`.agents/skills/sporelike-orchestrator/SKILL.md`) para elegir las skills y tecnologías adecuadas.
- **Sincronización con Obsidian:** Al crear o modificar documentación en `docs/`, usa **Obsidian Flavored Markdown** (frontmatter YAML con `title`, `tags`, `status` y `[[wikilinks]]` para enlaces internos del vault). Mantén `docs/00_Inicio_MOC.md` actualizado cuando se añadan notas o hitos importantes.
- **Referencia rápida de Godot 4:** Consulta `docs/referencias/godot4_documentacion.md` para arquitectura, convenciones de GDScript 2.0, nodos recomendados, pipeline Blender → Godot y enlaces oficiales estables.

## Control de Versiones (Git — Commits y Push)

- **Repositorio remoto (`origin`):** `https://github.com/jualvarezlo0106/SporeLikeGame.git` (rama principal: `main`).
- **Cuándo hacer `commit`:** Al completar una unidad de trabajo coherente y verificada (una mecánica/escena funcional, una actualización de documentación en Obsidian, un lote de assets/referencias validado, un `fix` probado o cambios en skills/configuración). Usa **Conventional Commits** en español (`feat(era1):`, `fix(...):`, `docs(obsidian):`, `art(...):`, `shader(...):`, `refactor(...):`, `chore(...):`). Nunca commitees código roto, cachés (`.godot/`), estado efímero de Obsidian (`workspace*.json`), temporales ni secretos.
- **Cuándo hacer `push`:** Al cerrar cada bloque de trabajo completo o hito verificado, después de revisar `git status`. Si existen cambios remotos, ejecuta primero `git pull --rebase origin main`. Nunca hagas `git push --force` sobre `main`.
- **Política completa y Git LFS:** Consulta `docs/FLUJO_GIT_Y_COMMITS.md`.
