---
title: Tecnologías y Decisión de Motor Gráfico
tags:
  - tecnologia
  - godot4
  - decision
status: active
aliases:
  - Stack Tecnológico
  - Motor Gráfico
---

# Tecnologías y Recomendación de Motor Gráfico

> [!success] Decisión tomada: **Godot 4**
> Se ha seleccionado **Godot 4** (2D nativo + 3D Forward+/Vulkan, GDScript 2.0) como motor oficial de *SporeLikeGame*, complementado con **Blender**, **Krita**, **Inkscape** y **Obsidian**.
>
> - Documentación técnica para agentes: [[godot4_documentacion]]
> - Enrutamiento de skills locales: `.agents/skills/sporelike-orchestrator/SKILL.md`
> - Volver al mapa del vault: [[00_Inicio_MOC]] · Diseño del juego: [[GDD_PROYECTO]]

Este documento evalúa si conviene **usar un motor gráfico preexistente** o **crear un motor propio**, compara las opciones principales para las necesidades concretas de *SporeLikeGame* y propone un stack complementario para arte, audio y control de versiones.

---

## 1. ¿Motor preexistente o motor gráfico propio?

### Veredicto corto: **Usar un motor preexistente**

Para un proyecto como *SporeLikeGame* —que combina **dos paradigmas visuales (2D y 3D)**, **shaders estilizados tipo cómic/Borderlands**, **editor modular de criaturas**, **animación/IK procedural**, **física**, **IA de ecosistema**, **interfaz de árbol neuronal** y **audio posicional**—, crear un motor gráfico propio desde cero sería **contraproducente**.

| Aspecto | Motor preexistente (Godot / Unity / UE5) | Motor propio (C++/Rust + SDL/Vulkan/wgpu) |
| :--- | :--- | :--- |
| **Tiempo hasta primer prototipo jugable** | Días o semanas | Meses o años |
| **Infraestructura incluida** | Render 2D/3D, física, audio, UI, animación, importación de modelos, exportaciones | Tienes que construir o integrar casi todo manualmente |
| **Shaders estilo *Borderlands*** | Disponibles de base o fáciles de escribir en Shader Graph / GLSL / HLSL | Requiere programar pipeline de render diferido/forward+, buffers de profundidad y normales |
| **Edición de niveles y biomas** | Editores visuales integrados | Hay que programar herramientas internas propias |
| **Riesgo de abandono por fatiga técnica** | Bajo / Moderado | Muy alto |

> **¿Cuándo sí tendría sentido un motor propio?**
> Únicamente si el **objetivo principal** del proyecto fuera aprender arquitectura de motores gráficos, Vulkan/DirectX/OpenGL o programación de bajo nivel por interés académico —y no terminar el videojuego en un tiempo razonable.

---

## 2. Comparativa de Motores Recomendados

| Criterio | **Godot 4** | **Unity** | **Unreal Engine 5** | **Motor Propio** |
| :--- | :--- | :--- | :--- | :--- |
| **Era Celular 2D** | **Excelente** (motor 2D nativo real) | **Muy bueno** (buen soporte 2D en URP) | **Limitado** (Paper2D es secundario y pesado) | Todo por construir |
| **Era Macroscópica 3D** | **Muy bueno** (Forward+/Vulkan suficiente para cartoon) | **Excelente** (URP muy optimizable) | **Sobresaliente** (motor usado en *Borderlands*) | Muy costoso |
| **Estilo *Borderlands* (outlines + toon)** | Fácil (shaders GLSL/visuales + post-proceso / inverted hull) | Muy fácil (URP Shader Graph + muchos assets/tutoriales) | Excelente (Post-Process Material con Scene Depth + World Normal) | Complejo |
| **Animación / IK para criaturas editables** | Bueno (Skeleton3D / TwoBoneIK3D / código) | **Excelente** (Animation Rigging, Final IK, ecosistema amplio) | Muy bueno (Control Rig muy potente) | Complejo |
| **Lenguaje principal** | GDScript (muy rápido) + C# / C++ (GDExtension) | C# (sólido y con gran ecosistema) | Blueprints + C++ (curva exigente) | C++ / Rust |
| **Peso e iteración** | Muy ligero (~100 MB), arranca en segundos | Medio (varios GB, compilación moderada) | Muy pesado (decenas de GB, hardware exigente) | Variable |
| **Licencia / Coste** | **MIT (100% gratis, 0% regalías)** | Gratis hasta límite de ingresos (con planes Pro) | 5% regalías tras \$1M USD de ingresos brutos | Gratis en licencias, altísimo en tiempo |

---

## 3. Análisis Detallado por Opción

### Opción A: **Godot 4** *(Recomendación #1 para equipo pequeño / desarrollo ágil)*
**Por qué encaja tan bien en este proyecto:**
- Ofrece un **motor 2D nativo real** (no es un plano 3D disfrazado), perfecto para crear una Era Celular 2D nítida, con físicas 2D, capas de paralaje y partículas ligeras.
- En 3D, **Forward+ / Vulkan** cubre sobradamente un estilo *cartoon* / *Borderlands* (no necesitas Lumen ni Nanite hiperrealistas).
- **GDScript** permite prototipar mecánicas rápidamente (editor celular, red neuronal, estados de miedo/dopamina), y si en algún momento una simulación ecológica o algoritmo de IK necesita más rendimiento, se puede usar **C#** o **GDExtension (C++/Rust)**.
- Es ultraligero, de código abierto (MIT) y excelente para trabajar con control de versiones **Git**, ya que sus escenas y recursos son archivos de texto legibles.

**Puntos a considerar:**
- Menos paquetes comerciales «listos para comprar» de IK procedural avanzado comparado con Unity; requerirá programar o adaptar soluciones propias (más control, algo más de trabajo inicial en la Era 2/3).

---

### Opción B: **Unity (URP)** *(Recomendación #1 alternativa / ecosistema más maduro)*
**Por qué encaja tan bien en este proyecto:**
- Funciona muy bien tanto en **2D** como en **3D** dentro del mismo proyecto usando **URP (Universal Render Pipeline)**, lo que facilita shaders personalizados de tinta, *cel-shading* y transiciones suaves (por ejemplo, desaturar el mundo en Zonas de Miedo).
- Cuenta con el mayor ecosistema de recursos, tutoriales y librerías para **animación procedural e Inverse Kinematics** (por ejemplo *Animation Rigging* oficial o paquetes como *Final IK*).
- **C#** es un lenguaje tipado, rápido y con herramientas de depuración muy maduras.

**Puntos a considerar:**
- Editor más pesado y tiempos de compilación más lentos que Godot 4.
- Conviene revisar las condiciones vigentes de licenciamiento y planes según el crecimiento del proyecto.

---

### Opción C: **Unreal Engine 5** *(Referencia AAA de Borderlands, pero sobredimensionado aquí)*
**Ventajas:**
- Es la familia de motor utilizada por la saga *Borderlands*; su sistema de **Post-Process Materials** para leer *Scene Depth* y *World Normal* y su **Control Rig** son de primer nivel.
- *Blueprints* permite prototipar lógica visual sin empezar directamente en C++.

**Por qué NO suele ser la primera opción para este caso:**
- **El soporte 2D está rezagado** frente a Godot y Unity, lo que complica la Era Celular 2D que es una parte clave del juego.
- Muy exigente en espacio en disco, GPU/RAM y tiempos de compilación, ralentizando la iteración en solitario o equipos pequeños.
- Su mayor fortaleza (hiperrealismo, Lumen, Nanite) no se aprovecha al máximo con gráficos *cartoon* de líneas marcadas.

---

### Opción D: **Frameworks intermedios (opcionales)**
Si alguien quisiera más cercanía al código sin hacer un motor desde cero (por ejemplo en Rust o C#), existen frameworks como **Bevy (Rust)**, **MonoGame/FNA** o **Raylib**. Sin embargo, carecen de editores visuales maduros para ensamblar mundos 3D, UI de árbol neuronal y shaders complejos, por lo que **tampoco son recomendables** frente a Godot 4 o Unity para un juego de esta escala.

---

## 4. Stack Complementario Recomendado

| Área | Herramienta Principal | Alternativas | Uso en el Proyecto |
| :--- | :--- | :--- | :--- |
| **Modelado, rigging y animación 3D** | **Blender** (gratuito, open source) | Maya / 3ds Max | Criaturas modulares, piezas anatómicas, props de entorno, pruebas con *Grease Pencil* / *Freestyle*. |
| **Arte 2D y texturas pintadas** | **Krita** (gratuito, open source) | Photoshop / Clip Studio Paint | Sprites de Era Celular, UI tipo cómic, texturas pintadas con tinta y achurado para 3D. |
| **Texturizado PBR/estilizado 3D** | **Krita + Blender Texture Paint** (opción \$0) | **Substance 3D Painter** | *Smart materials* de bordes de tinta y desgaste estilizado (muy útil para acelerar el estilo *Borderlands*). |
| **Arte vectorial (iconos, UI, células)** | **Inkscape** (gratuito, open source) | Affinity Designer / Illustrator | Líneas limpias escalables para células, nodos de red neuronal e iconos de dieta/sentidos. |
| **Audio y SFX** | **Audacity / Reaper** | **LMMS** / FMOD | Edición de señales sonoras (cruciales en combate/esquive estilo *Ancestors*, latidos de miedo y música adaptativa). |
| **Control de versiones** | **Git + Git LFS** | Plastic SCM (Unity) | Historial del código/documentación en Git y archivos binarios (`.blend`, `.png`, `.wav`) en Git LFS. |

---

## 5. Estado de Implementación y Siguientes Pasos

- [x] Motor elegido: **Godot 4** (ver guía completa y enlaces oficiales en [[godot4_documentacion]]).
- [x] Skills locales instaladas en `.agents/skills/` y coordinadas por `sporelike-orchestrator` (`godot-*`, `game-*`, `blender-*`, `krita`, `inkscape`, `godot-export`).
- [x] Documentación estructurada como Vault de Obsidian en `docs/` (ver [[GUIA_OBSIDIAN_Y_AGENTES]]).
- [ ] Arrancar el *Vertical Slice* de la **Era Celular 2D** dentro de `game/` con arte provisional *cartoon* de contorno negro antes de invertir en herramientas 3D o red neuronal.
