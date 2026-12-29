---
title: Inicio — Mapa de Contenido (MOC)
tags:
  - moc
  - indice
  - sporelike
status: active
aliases:
  - Home
  - Inicio
---

# 🧬 SporeLikeGame — Mapa de Contenido (MOC)

> [!success] Estado del Proyecto
> - **Fase:** `Fase 1 Completada (v1.7 — NPCs Resistentes, 15 Mutaciones y Saturación por Comestibilidad) — lista para Fase 2 3D`
> - **Motor gráfico decidido:** **Godot 4.8-stable** (2D nativo + 3D Forward+/Vulkan)
> - **Stack creativo:** **Blender** · **Krita** · **Inkscape** · **Obsidian**
> - **Estilo visual:** *Cartoon* / novela gráfica con líneas marcadas y colores vívidos (inspirado en *Borderlands*)

---

## 🗺️ Mapa Visual

- **Canvas interactivo del proyecto:** [[Mapa_Proyecto.canvas]]

## 🛠️ Desarrollo / Devlog

- [[Fase1_Era_Celular_2D|Fase 1 — Era Celular 2D Completada (v1.7)]] — NPCs más resistentes, **15 partes celulares** (6 mutaciones nuevas en editor y fauna NPC), **saturación de color por saltos según comestibilidad**, NPCs procedurales, Editor Interactivo estilo *Spore* y suite completa (`154 passed, 0 failed`).

## 📋 Documentación Principal

- [[GDD_PROYECTO|Documento Maestro de Diseño (GDD)]] — Visión, pilares, progresión de Eras (Celular 2D → Criatura 3D → Despertar de la Inteligencia → Proto-tribu futura), paleta oficial y hoja de ruta.
- [[TECNOLOGIAS_Y_MOTOR|Tecnologías y Decisión de Motor (Godot 4)]] — Comparativa técnica, justificación de motor preexistente y stack complementario.
- [[GUIA_OBSIDIAN_Y_AGENTES|Guía de Obsidian y Contexto para Agentes]] — Cómo abrir este vault, convenciones de notas y flujo de trabajo con agentes IA.
- [[FLUJO_GIT_Y_COMMITS|Flujo de Git, Commits y Push]] — Repositorio oficial en GitHub, reglas de cuándo commitear y pushear, Conventional Commits y Git LFS.

## 📚 Referencias Técnicas y de Diseño

- [[godot4_documentacion|Documentación Técnica de Godot 4]] — Arquitectura, GDScript 2.0, nodos por era, shaders *Borderlands*, UI, pipeline Blender → Godot y enlaces oficiales.
- [[spore_mecanicas|Referencia: Mecánicas de Spore]] — Etapas, dietas, puntos de ADN, editor modular, animación procedural y rasgos de consecuencia.
- [[ancestors_mecanicas|Referencia: Mecánicas de Ancestors]] — Red neuronal, generaciones/refuerzos, mutaciones genéticas, saltos evolutivos, sentidos, miedo/dopamina y combate por señales.
- [[arte_estilo_borderlands|Referencia: Estilo Artístico Borderlands]] — Texturas pintadas con tinta/achurado, paleta oficial **Natural Taxonomy** y coherencia 2D ↔ 3D.
- [[referencias/README|Índice de Referencias]]

## 🎨 Concepto Artístico y Galerías (30 Referencias Completas)

- [[arte_ideas/README|Índice de Ideas de Arte]]
  - [[era_celular_galeria|Era Celular 2D]] (5 imágenes)
  - [[criaturas_galeria|Criaturas 3D y Borderlands]] (15 imágenes)
  - [[entornos_galeria|Entornos Primordiales — Nano Banana]] (5 imágenes)
  - [[ui_paletas_galeria|UI y Paleta Oficial Natural Taxonomy]] (5 imágenes)

## 🤖 Ecosistema Local de Skills (Fuera del Vault)

Las skills ejecutables y guías de los agentes viven en la raíz del repositorio:
- `AGENTS.md` — Regla raíz siempre activa (motor, Obsidian, skills y política Git).
- `.agents/skills/sporelike-orchestrator/SKILL.md` — **Skill orquestadora** que decide qué skill y herramienta usar en cada tarea (Godot 4, Game Dev, Blender, Krita, Inkscape, Obsidian).

---

## 🎯 Próximos Hitos

- [x] Documentación base (GDD, comparativa de motores, referencias de *Spore*, *Ancestors* y *Borderlands*).
- [x] Decisión de motor gráfico (**Godot 4**).
- [x] Instalación de skills locales (Godot 4, Game Dev, Blender, Krita, Inkscape) y skill orquestadora.
- [x] Estructuración de `docs/` como Vault de Obsidian + `Mapa_Proyecto.canvas`.
- [x] Recopilar y organizar las 30 referencias visuales + 5 entornos generados con Nano Banana en [[arte_ideas/README|arte_ideas/]].
- [x] Configurar repositorio Git en GitHub y política de commits/push ([[FLUJO_GIT_Y_COMMITS]]).
- [x] Inicializar `game/` con **Godot 4.8-stable** y completar el *Vertical Slice* jugable de la **Era Celular 2D** (ver [[Fase1_Era_Celular_2D]]).
- [x] Fase 1.2: arte SVG (`game/assets/art_2d/`), audio SFX + ambiente con buses (`AudioManager`), shaders 2D, partículas de impulso y 3 nuevas partes celulares (ver [[Fase1_Era_Celular_2D]]).
- [x] Fase 1.3: mundo infinito procedural por chunks, 4 ambientes microbianos con transición cromática, crecimiento continuo con ceremonia de mutación (desaparecer → emerger más grande) y ecología por 5 estratos de escala (ver [[Fase1_Era_Celular_2D]]).
- [x] Fase 1.4: estética fiel de sopa primordial (SVGs orgánicos multicapa, shader FBM nebuloso, células con orgánulos) y balance de densidad reducida + ADN pausado (ver [[Fase1_Era_Celular_2D]]).
- [x] Fase 1.5: Editor Celular Interactivo estilo *Spore* con esculpido de proporciones, colocación libre con simetría bilateral, rotación/escala individual, pintura/patrones y fidelidad 1:1 en juego (ver [[Fase1_Era_Celular_2D]]).
- [x] Fase 1.6: Organismos NPC procedurales con formas, colores, patrones y mutaciones escaladas progresivamente según su estrato/tamaño (ver [[Fase1_Era_Celular_2D]]).
- [x] Fase 1.7: NPCs más resistentes, 6 mutaciones nuevas (15 partes en total) y saturación de color por saltos discretos según comestibilidad con caída inmediata a 0% al quedar demasiado pequeños (ver [[Fase1_Era_Celular_2D]]).
- [ ] Fase 2: prototipar escena 3D de Criatura con shader estilo *Borderlands* y modelos de **Blender**.
