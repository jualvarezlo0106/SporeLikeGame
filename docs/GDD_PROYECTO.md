---
title: Documento Maestro de Diseño (GDD)
tags:
  - gdd
  - diseno
  - sporelike
status: active
aliases:
  - GDD
  - Documento Principal
---

# Documento de Diseño del Proyecto (GDD)

> [!info] Navegación del Vault
> Volver al mapa principal: [[00_Inicio_MOC]] · Canvas visual: [[Mapa_Proyecto.canvas]]
>
> **Título provisional:** *SporeLikeGame*
> **Motor gráfico decidido:** **Godot 4** (2D nativo + 3D Forward+/Vulkan)
> **Género:** Simulación evolutiva / Supervivencia / Acción-Aventura con personalización modular
> **Perspectiva:** 2D top-down (Era Microbiana) → 3D en tercera persona (Eras Macroscópicas)
> **Inspiraciones principales:** *Spore* (Maxis), *Ancestors: The Humankind Odyssey* (Panache Digital Games)
> **Referencia visual:** Estilo *cartoon* / cómic con líneas de tinta marcadas y colores vívidos (inspirado en *Borderlands*)

---

## 1. Visión y Pilares de Diseño

### Visión
Crear un juego donde el jugador viva una **evolución orgánica y mental completa**: empezar como una célula diminuta en un océano primordial 2D eligiendo su dieta y mutando su cuerpo con puntos evolutivos, dar el salto a un mundo 3D al volverse un ser macroscópico, y —cuando su especie desarrolle suficiente cerebro e inteligencia— experimentar la transición hacia una mente consciente que explora usando sus sentidos, vence el miedo, descubre herramientas y transmite aprendizajes a través de generaciones.

### Pilares de Diseño
1. **Evolución tangible (Cuerpo + Mente):** Cada cambio morfológico (*Spore*) se refleja en lo que puedes hacer físicamente, y cada avance neuronal (*Ancestors*) cambia cómo percibes, aprendes e interactúas con el mundo.
2. **Transición progresiva de escala (2D → 3D):** El salto de microscópico a macroscópico no es solo un cambio de nivel, sino un cambio real de perspectiva, física y reglas de supervivencia.
3. **Identidad visual fuerte y viable:** Gráficos *cartoon* con contornos negros marcados y colores vibrantes que facilitan la lectura de mecánicas (peligros, dietas, estímulos sensoriales) y mantienen un coste de producción realista.
4. **Descubrimiento y consecuencia:** Las decisiones tempranas (dieta, agresividad, sociabilidad) dejan huella en el linaje a través de rasgos permanentes y adaptaciones metabólicas.

---

## 2. Bucle de Juego y Progresión por Eras

```mermaid
flowchart LR
    E1["Era 1: Microbiana / Celular (2D)"] --> E2["Era 2: Criatura Primitiva (3D)"]
    E2 --> E3["Era 3: Despertar de la Inteligencia (3D)"]
    E3 --> E4["Era 4 (Post-MVP): Proto-Tribu / Sociedad"]
```

### Era 1: Microbiana / Celular (2D)
*Inspiración directa: Etapa Celular de Spore.*

- **Perspectiva y mundo:** Océano primordial **2D infinito y procedural por chunks** con **4 ambientes diferenciados** que cambian al explorar (*Arrecife Turquesa Luminoso*, *Fumarolas Minerales*, *Abismo Bioluminiscente* y *Corrientes de Biofilm*), shader fluido FBM en coordenadas de mundo, capas orgánicas de profundidad (arrecifes porosos, corales bioluminiscentes, redes protoplásmicas, biofilm y suspensión microscópica) fieles a [[era_celular_galeria]] y la paleta oficial **Natural Taxonomy**.
- **Dieta y especialización temprana (baja densidad y ritmo pausado):**
  - Ecosistema microbiano despejado (~75% agua abierta, pocos alimentos y organismos simultáneos) para reforzar la sensación de exploración y supervivencia.
  - **Herbívoro:** Se alimenta de vesículas vegetales luminosas (bocas de filtro o probóscide). Mayor tendencia a rasgos pacíficos/defensivos.
  - **Carnívoro:** Caza otras células o consume glóbulos protoplásmicos animales (mandíbulas, púas, veneno). Mayor agresividad y daño.
  - **Omnívoro:** Consume ambos tipos de alimento; ofrece máxima adaptabilidad y flexibilidad.
  - *Variantes futuras opcionales:* Filtrador / carroñero / fotosintético para ampliar rutas evolutivas.
- **Sistema de puntos (Puntos de ADN) y escala paulatina (Estratos 1 a 5):**
  - Al comer se obtiene una cantidad pausada de **ADN** (`1` flora, `2` carne en Tiers 1–2; escala gradual en estratos superiores) y **biomasa**.
  - Conforme el organismo **crece y muta**, avanza paulatinamente entre **5 estratos de escala**: los organismos/alimentos más pequeños pierden valor (menos ADN) hasta volverse fondo irrelevante, mientras se desbloquea la interacción con criaturas y nutrientes más grandes y aumenta el coste en ADN de las siguientes mutaciones.
  - **Fauna NPC procedural:** cada organismo no jugador se genera de forma determinista con 7 arquetipos de silueta, paletas HSV moduladas por rol y bioma, 5 patrones celulares, cilios opcionales y **mutaciones que escalan con su estrato** (`0–1` mutaciones extra en Estrato 1 hasta `6–8` en Estrato 6), reflejando sus piezas en sus estadísticas y defensa (p. ej. púas defensivas, placas, aguijón y órgano eléctrico en herbívoros/depredadores grandes).
  - **Lectura cromática por comestibilidad:** la saturación de comida y NPCs refleja de un vistazo si el jugador puede comerlos (`100%` saturación cuando `delta` es `-1` o `0`). Los organismos/alimentos más grandes arrancan apagados (`6%` en `+3`, `12–27%` en `+2`, `35–80%` en `+1`) y ganan saturación en **4 saltos discretos** conforme crece el jugador; al quedar demasiado pequeños (`<= -2`), pierden toda la saturación de golpe (`0%`).
- **Reproducción y Editor Celular Interactivo estilo *Spore* (con ceremonia de mutación):**
  - Al abrir el **Laboratorio Celular** (`E` / `Tab`), el jugador dispone de un lienzo interactivo tipo placa de Petri donde puede **esculpir proporciones del cuerpo** (largo y anchos frontal/medio/trasero mediante 5 nodos arrastrables o deslizadores), **colocar y recolocar cualquiera de las 15 partes** (*bocas de filtro/mandíbula/probóscide, flagelos, banda de cilios, aleta caudal, chorro propulsor, púas, placa quitinosa, aguijón perforante, glándula tóxica `Q`, órgano eléctrico, ocelos, cilio quimiorreceptor y ojo compuesto*) en cualquier punto de la membrana con **Simetría Bilateral ON/OFF**, rotar/escalar cada pieza y quitarlas con reembolso exacto del 100% de ADN.
  - Incluye pestaña de **Forma y Pintura** con paletas de 8 colores de membrana y 8 de núcleo/patrón, **5 patrones celulares** (*Translúcido, Motas, Franjas, Manto, Retícula*) y activación/desactivación de cilios periféricos.
  - Al confirmar nuevas mutaciones, el organismo **desaparece sumergiéndose** y **vuelve a aparecer más grande** con su morfología y pintura exactas mientras la cámara y el ecosistema se reajustan a su nueva escala.
- **Condición de salto a Era 2:** Alcanzar un nivel crítico de complejidad, tamaño y desarrollar un **sistema nervioso / ganglio central primitivo**. Una secuencia de transición muestra la emergencia desde el agua hacia la costa en 3D.

---

### Era 2: Criatura Primitiva (Transición a 3D)
*Inspiración directa: Etapa de Criatura de Spore.*

- **Perspectiva y mundo:** Mundo abierto 3D estilizado en tercera persona con biomas vívidos (costas, bosques primordiales, llanuras y cuevas poco profundas).
- **Supervivencia y nicho ecológico:**
  - La dieta heredada de la Era 1 condiciona cómo recuperas energía (forrajeo de frutos/plantas, caza o dieta mixta).
  - Interacción con otras especies: **depredación/combate** o **interacción social** (llamados, posturas, imitación, cortejo) para formar lazos o competir por territorio.
- **Reproducción en nido y Editor de Criaturas 3D:**
  - Regresar al nido y llamar a una pareja permite abrir el editor morfológico: columna/torso, extremidades, cabezas/bocas, sensores, apéndices defensivos y patrones de color.
  - Las partes definen estadísticas reales (velocidad, salto, mordida, sigilo, defensa, capacidad social y tamaño cerebral).
  - En lugar de exigir un motor de animación tan complejo como el de *Spore* desde el primer día, el diseño prevé un **sistema modular con sockets e IK procedural acotado** (patas/columna con parámetros controlados) para mantener calidad visual y viabilidad técnica.
- **Rasgos de Consecuencia (Estilo Spore):**
  - El estilo de vida va cargando una afinidad de linaje:
    - **Rojo (Agresivo / Depredador):** Ventajas en combate, intimidación y salud.
    - **Azul (Adaptable / Oportunista):** Ventajas en velocidad, metabolismo flexible y eficiencia.
    - **Verde (Social / Armonioso):** Ventajas en cohesión de manada, comunicación y calma ante el peligro.
- **Condición de salto a Era 3:** Alcanzar el umbral de **capacidad cerebral / encefalización** que desbloquea la conciencia activa, la memoria espacial y el uso de los sentidos como mecánicas centrales.

---

### Era 3: Despertar de la Inteligencia (Fusión *Spore* + *Ancestors*)
*El corazón diferenciador del proyecto: mantener la evolución física de Spore mientras se incorporan las mecánicas cognitivas y generacionales de Ancestors.*

- **Red Neuronal (Árbol de capacidades):**
  - Dividida en ramas clave:
    1. **Sentidos** (olfato, oído, vista/inteligencia).
    2. **Motricidad** (equilibrio, agarre, bipedismo o locomoción avanzada según morfología).
    3. **Inteligencia** (concentración, memoria, reconocimiento de objetos y patrones).
    4. **Comunicación** (alertas, coordinación de grupo, imitación).
    5. **Metabolismo** (digestión de nuevos alimentos, resistencia a toxinas, sueño y recuperación).
  - **Energía Neuronal:** Se obtiene al explorar, usar los sentidos, superar el miedo, experimentar con objetos y sobrevivir. Llevar **crías** cerca o encima multiplica la ganancia de Energía Neuronal.
- **Sentidos activos y Miedo / Dopamina:**
  - El jugador puede activar pulsos de **Olfato, Oído e Inteligencia** para detectar comida, agua, depredadores, rastros de otras criaturas y objetos interactuables.
  - Entrar en zonas desconocidas genera un estado de **Miedo** (la paleta vibrante se desatura progresivamente y el borde de la pantalla se entinta en oscuro).
  - El medidor de **Dopamina** baja si el jugador se queda paralizado o huye sin orientarse; se recupera identificando elementos del entorno con los sentidos hasta poder **«Vencer el miedo»** y convertir la zona en territorio seguro.
  - Si la dopamina llega a cero, se activa el **Pánico/Histeria** y la criatura huye de vuelta al refugio/nido.
- **Generaciones, Refuerzos y Mutaciones Genéticas:**
  - **Pasar de generación:** Al avanzar una generación, las neuronas activadas con energía **se pierden a menos que se refuercen** con **Puntos de Refuerzo**, cuyo número depende de las **crías vivas del clan**.
  - **Mutaciones Genéticas (ADN + Ancestors):** Al nacer, las crías tienen probabilidad de heredar mutaciones aleatorias u orientadas por la dieta/entorno. Estas mutaciones **se activan cuando las crías llegan a adultas** y se fijan de forma permanente solo al ejecutar un **Salto Evolutivo**.
  - **Salto Evolutivo (Fusión):** Al disparar un Salto Evolutivo en el refugio, se consolidan tanto las **mutaciones genéticas y hazañas cognitivas** (*Ancestors*) como los **cambios morfológicos y gasto de ADN acumulado** (*Spore*), permitiendo un rediseño coherente de la especie al avanzar en el tiempo.
- **Clan / Manada y Supervivencia:**
  - Gestión de un pequeño grupo con adultos, ancianos y crías.
  - Necesidades metabólicas básicas: hambre, sed, energía y sueño/descanso.
  - **Experimentación y herramientas:** Descubrir usos de objetos sin recetas explícitas (piedras, ramas, conchas, huesos o fibras) mediante acción con una o dos extremidades manipuladoras (sujeto a haber evolucionado manos/tentáculos/agarre en el editor de *Spore*).
- **Combate, Intimidación y Esquive:**
  - Encuentros tensos con depredadores basados en lectura de señales visuales y sonoras: **intimidar** (mejor si hay grupo o herramientas), **esquivar** en ventana de reacción o **contraatacar** con partes naturales o herramientas improvisadas.

---

### Era 4: Proto-Tribu / Sociedad Temprana (Visión Futura / Post-MVP)
*Fuera del alcance inicial, pero contemplada en la arquitectura de datos.*

- Transición del individuo/clan nómada hacia asentamientos estables, roles sociales (recolectores, exploradores, defensores), transmisión cultural de herramientas y primeros refugios construidos.

---

## 3. Dirección de Arte (Confirmada)

- **Estilo:** *Cartoon* / novela gráfica híbrida inspirada en ***Borderlands*** con **líneas en tinta nogal (`#2B1E16`)**, **achurado fino (*crosshatching*)** y **colores vívidos pintados a mano**, ambientado en un **planeta primordial exótico bajo soles gemelos**.
- **Paleta oficial (*Natural Taxonomy*):** `#E8D8B8` (Aged Parchment), `#6B8E75` (Dusty Sage), `#B85D38` (Terracotta), `#2B1E16` (Walnut Ink), `#4A707A` (Faded Teal) y `#FFC837` (Amber Glow).
- **Era Celular 2D:** Células ilustradas con contornos de tinta definidos, orgánulos expresivos y fondos turquesa o bioluminiscentes de alto contraste (ver [[era_celular_galeria]]).
- **Eras 3D y Biomas:** Geometría *low/mid-poly* limpia, texturas pintadas a mano con tinta/achurado y *post-process outline shader* por profundidad y normales. Biomas base: costa primordial, selva de hongos gigantes, llanuras/cañones y cuevas bioluminiscentes (ver [[criaturas_galeria]] y [[entornos_galeria]]).
- **Interfaz y Retroalimentación Diegética:** UI orgánica estilo pergamino ilustrado y árbol evolutivo/neuronal entintado (ver [[ui_paletas_galeria]]). En la Era 3, las **Zonas de Miedo** lavan el mundo a carbón/pergamino y solo los estímulos detectados con los sentidos recuperan color vívido.

> Ver análisis técnico completo en [[arte_estilo_borderlands]] y las 30 referencias en [[arte_ideas/README|arte_ideas/]].

---

## 4. Resumen Tecnológico

El motor gráfico elegido para *SporeLikeGame* es **Godot 4** (GDScript 2.0, 2D nativo para la Era Celular y 3D Forward+/Vulkan para las Eras Macroscópicas), junto a **Blender** (3D), **Krita** (texturas pintadas/tinta), **Inkscape** (vectores SVG/UI), **Obsidian** (vault de documentación) y **Git + Git LFS** (control de versiones en GitHub).

> Ver comparativa completa en [[TECNOLOGIAS_Y_MOTOR]], guía técnica de Godot 4 en [[godot4_documentacion]] y política de commits/push en [[FLUJO_GIT_Y_COMMITS]].

---

## 5. Alcance y Hoja de Ruta (Fases)

| Fase | Nombre | Objetivo Principal | Entregable Verificable |
| :--- | :--- | :--- | :--- |
| **Fase 0** | Concepto y Documentación | Consolidar GDD, referencias de *Spore*/*Ancestors*, estilo visual, Obsidian, skills y elección de **Godot 4**. | Repositorio documentado + vault Obsidian + skills locales. |
| **Fase 1** | Prototipo Era Celular (2D) | Validar el núcleo divertido en 2D: movimiento, dieta, IA básica, puntos de ADN y editor celular simple. | *Vertical slice* jugable 2D (10–15 min). |
| **Fase 2** | Transición y Era Criatura (3D) | Prototipar el mundo 3D, shader estilo *Borderlands*, locomoción, dieta en tierra y editor modular 3D básico. | Escena 3D estilizada con criatura editable y prueba de supervivencia. |
| **Fase 3** | Despertar de la Inteligencia | Integrar red neuronal, sentidos activos, zona de miedo/dopamina, generaciones con crías y salto evolutivo. | Bucle completo de generación + mutación + evolución. |
| **Fase 4** | Herramientas, Clan y Pulido | Experimentación con objetos, IA de manada, combate/esquive con señales sonoras, audio y balanceo. | Alpha jugable de Eras 1 a 3. |
| **Fase 5** | Expansión (Post-MVP) | Evaluar Era 4 (Proto-tribu), más biomas, variantes de dietas y contenido narrativo/ambiental. | Hoja de ruta de lanzamiento. |

---

## 6. Decisiones Abiertas para Definir

- [ ] **Nombre definitivo** del proyecto.
- [x] **Motor gráfico final:** **Godot 4** (decidido — ver [[TECNOLOGIAS_Y_MOTOR]] y [[godot4_documentacion]]).
- [x] **Nivel de realismo biológico vs. fantasía alienígena:** **Planeta primordial exótico estilizado con soles gemelos** (confirmado en las 30 referencias artísticas de [[arte_ideas/README|arte_ideas/]]).
- [ ] **Alcance del editor 3D:** ¿partes fijas sobre sockets predefinidos (más manejable y compatible con el estilo cómic) o deformación libre de columna/torso?
- [ ] **Estrategia de multijugador/compartir:** ¿solo un jugador en el lanzamiento base? (Recomendado: **sí**, single-player primero).
