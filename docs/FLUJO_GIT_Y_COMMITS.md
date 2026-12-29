---
title: Flujo de Git, Commits y Push
tags:
  - git
  - workflow
  - agentes
  - decision
status: active
aliases:
  - Política Git
  - Commits y Push
---

# Flujo de Git — Cuándo Hacer `commit` y `push`

> [!info] Repositorio Oficial del Proyecto
> - **URL remota (`origin`):** `https://github.com/jualvarezlo0106/SporeLikeGame.git`
> - **Rama principal:** `main`
> - **Regla raíz sincronizada:** `AGENTS.md` y `sporelike-orchestrator`
>
> Volver al mapa principal: [[00_Inicio_MOC]] · Guía de Obsidian: [[GUIA_OBSIDIAN_Y_AGENTES]]

---

## 1. Cuándo Hacer `commit`

Realiza un `commit` cuando cierres una **unidad de trabajo completa, coherente y verificada**:

- ✅ Una mecánica, escena o script funcional en Godot 4 (sin errores de parseo ni tests rotos).
- ✅ Un lote de documentación o actualización estructurada del Vault de Obsidian (`docs/`).
- ✅ Un conjunto de referencias visuales o assets exportados (`.glb`, `.png`, `.svg`) validados.
- ✅ Una corrección de bug (`fix`) ya comprobada.
- ✅ Cambios de configuración, `.gitignore`, `.gitattributes` o skills en `.agents/skills/`.

> [!warning] Qué NO commitear nunca
> - Código roto o cambios a medias sin probar.
> - Cachés regenerables de Godot (`.godot/`, `*.translation`).
> - Estado personal/efímero de ventanas de Obsidian (`docs/.obsidian/workspace*.json`, `cache`).
> - Archivos de respaldo o temporales (`*.blend1`, `*.blend2`, `*~`, `Thumbs.db`, `.DS_Store`).
> - Builds/exports compilados o secretos/tokens (`.env`).

---

## 2. Formato de Mensajes (Conventional Commits)

Usa mensajes claros en **español** con prefijo estándar:

| Prefijo | Cuándo usarlo | Ejemplo |
| :--- | :--- | :--- |
| `feat(era1):` / `feat(era2):` / `feat(era3):` | Nueva mecánica o sistema jugable | `feat(era1): añade movimiento celular 2D con flagelos y cámara` |
| `fix(...):` | Corrección de errores | `fix(era1): corrige máscara de colisión en comida herbívora` |
| `docs(obsidian):` | GDD, MOC, canvas, referencias | `docs(obsidian): agrega galerías de arte y paleta oficial` |
| `art(entornos\|criaturas\|ui\|celular):` | Imágenes, modelos, texturas, UI | `art(entornos): añade 5 conceptos generados con Nano Banana` |
| `shader(...):` | Shaders *Borderlands*, outlines, miedo | `shader(3d): implementa contorno por depth y normals` |
| `refactor(...):` | Limpieza sin cambiar comportamiento | `refactor(core): mueve datos de dietas a Resource` |
| `chore(...):` | Config, Git, skills, dependencias | `chore: configura gitignore, gitattributes LFS y reglas Git` |

---

## 3. Cuándo Hacer `push`

1. **Al finalizar cada bloque de trabajo o hito verificado** (después del `commit` y tras comprobar `git status`).
2. **Antes de cerrar una sesión o cambiar de máquina**, asegurando que el vault de Obsidian y el código estén respaldados en GitHub.
3. **Tras actualizar documentación crítica** (GDD, decisiones técnicas, políticas del repo o referencias).
4. **Antes de hacer `push` si hubo cambios remotos o trabajo colaborativo:** ejecuta `git pull --rebase origin main`.
5. **Seguridad:** revisa siempre `git status` y `git diff --staged` (si aplica) antes de subir para confirmar que no se incluyen credenciales ni binarios temporales. Nunca uses `git push --force` sobre `main`.

---

## 4. Política de Git LFS

En `.gitattributes` se rastrean con **Git LFS** los archivos binarios pesados de producción futura:
- Modelos y escenas 3D: `*.blend`, `*.glb`, `*.fbx`
- Fuentes de arte editables: `*.kra`, `*.psd`
- Audio y video: `*.wav`, `*.ogg`, `*.mp4`

Las imágenes de referencia y vista previa (`.jpg`, `.jpeg`, `.png`, `.webp`) permanecen en Git normal para que se previsualicen directamente tanto en **GitHub** como en **Obsidian**.
