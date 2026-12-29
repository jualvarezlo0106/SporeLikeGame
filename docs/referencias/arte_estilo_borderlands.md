---
title: Referencia — Estilo Artístico Borderlands
tags:
  - referencia
  - arte
  - borderlands
  - shaders
status: active
---

# Referencia de Arte: Estilo *Borderlands* y Cartoon con Líneas Marcadas

> Esta guía explica qué hace tan distintivo al estilo visual de ***Borderlands*** (a menudo confundido con *cel-shading* simple) y cómo adaptarlo de forma **económica, legible y coherente** tanto para la **Era Celular 2D** como para las **Eras Macroscópicas 3D** de *SporeLikeGame*.
>
> Relacionados: [[00_Inicio_MOC]] · [[GDD_PROYECTO]] · [[godot4_documentacion]] · [[arte_ideas/README|Ideas de Arte]]

---

## 1. Aclaración Clave: *Cel-Shading* vs. Estilo *Borderlands*

- **Cel-shading tradicional** (ej. *The Wind Waker*, *Genshin Impact*): Usa luz escalonada por shader que corta los degradados suaves en 2–3 bandas planas de color, más un borde exterior sencillo.
- **Estilo *Borderlands* (Novela gráfica / Ilustrado):** Es un enfoque **híbrido** donde el verdadero protagonista no es solo el shader, sino la combinación de:
  1. **Texturas pintadas a mano con líneas de tinta y achurado integradas** en el mapa *Albedo / Diffuse* (grietas, músculos, bordes de escamas, pliegues, rayas de sombra tipo cómic).
  2. **Shader de contorno (*outline*) en post-proceso** que dibuja bordes negros nítidos en siluetas y aristas internas.
  3. **Iluminación estilizada controlada** que evita que los brillos especulares o sombras suaves «laven» las líneas de tinta pintadas.

---

## 2. Desglose Técnico de las 3 Capas (3D)

### Capa 1: Texturas *Painterly* + Tinta Integrada
- Se parte de colores base **vívidos y con buen contraste** (pensando en lectura de silueta).
- Los sombreados de volumen y detalles (poros, placas, vetas, manchas, desgaste) se pintan con trazos tipo cómic/gouache en lugar de depender de mapas PBR fotorrealistas.
- Se añade **micro-entintado** y **achurado (*crosshatching*)** directamente en la textura sobre hendiduras, uniones entre extremidades y zonas de oclusión.
- *Tip de producción:* En *Borderlands 3* se aceleró este paso usando *smart materials* personalizados en Substance Painter (y en indie se puede lograr de forma parecida con pinceles/máscaras de curvatura en Blender + Krita).

### Capa 2: Shader de Contorno en Post-Proceso (*Outlines*)
Un pase de post-proceso recorre la pantalla comparando píxeles vecinos usando **dos buffers**:
1. **Scene Depth Buffer (Profundidad):** Detecta saltos bruscos de distancia respecto a la cámara para dibujar **contornos exteriores gruesos** en la silueta de cada criatura, roca o árbol.
2. **World Normal Buffer (Normales):** Detecta cambios bruscos en la orientación de la superficie para dibujar **líneas internas finas** en pliegues, uniones, arrugas o crestas aunque no haya salto de profundidad.

*Alternativa ligera para hardware modesto o prototipos rápidos:* Técnica de **Inverted Hull** (duplicar la malla invertida ligeramente inflada en color tinta negra) para las criaturas + contornos por profundidad/normales solo donde sea necesario.

### Capa 3: Control de Iluminación y Especulares
- Limitar los reflejos metálicos/especulares exagerados y usar **rampas de sombreado** ligeramente escalonadas (*stepped* o *soft toon*) para conservar la vibración del color y la nitidez de la tinta.
- Usar **sombras coloreadas** (por ejemplo azul/violeta oscuro en exteriores soleados en vez de negro puro sucio) para mantener colores vívidos.

---

## 3. Ventajas para un Proyecto Indie

1. **Menor dependencia de geometría hiperdensa:** Al llevar gran parte del detalle en la textura entintada y el contorno, los modelos pueden mantenerse en **low/mid-poly** y verse con mucha personalidad.
2. **Alta legibilidad jugable:** En un juego con comida por dieta, peligros, rastros sensoriales y combate/esquive rápido, los contornos fuertes separan inmediatamente al jugador y los elementos interactuables del fondo.
3. **Tolerancia artística:** El trazo ilustrado perdona mucho mejor las pequeñas imperfecciones de texturizado, sombras simples o uniones modulares en el editor de criaturas.

---

## 4. Coherencia Visual entre 2D y 3D

| Elemento | Era Celular (2D) | Eras Macroscópicas (3D) |
| :--- | :--- | :--- |
| **Contornos** | Bordes de tinta negra de grosor expresivo (más grueso fuera, más fino en orgánulos internos). | Post-process outline (silueta más gruesa por *Depth*, detalles internos más finos por *Normals*). |
| **Paleta de color** | Fondos acuáticos en tonos fríos/profundos desaturados; células y comida en colores **vívidos y contrastados**. | Terrenos con saturación media y textura pictórica; criaturas, frutos, presas y peligros con acentos muy vivos. |
| **Lectura de Dietas** | Acentos visuales consistentes (ej. **verde** flora/herbívoro, **rojo/coral** carne/carnívoro, **ámbar/azul** omnívoro/energía). | Mismos códigos cromáticos trasladados a frutos, presas, habilidades y UI de rasgos de consecuencia. |
| **Zonas de Miedo / Dopamina (Era 3)** | N/A (o aplicado en aguas muy profundas/tóxicas como adelanto visual). | **Desaturación progresiva** hacia estilo tinta en blanco y negro/sepia oscuro; los objetos escaneados con **Olfato/Oído/Inteligencia** «recuperan» su color vívido y contorno brillante. |
| **Interfaz (UI)** | Paneles con marco entintado, tipografía con contorno y formas orgánicas. | Mismo lenguaje gráfico en la barra de ADN, medidor de dopamina y árbol neuronal. |

---

## 5. Paleta Oficial (*Natural Taxonomy*) y Mundo Confirmado

A partir de las **30 referencias** organizadas en [[arte_ideas/README|arte_ideas/]], la dirección visual definitiva queda establecida así:

| Color | Hex | Rol en el Juego |
| :--- | :--- | :--- |
| **Aged Parchment** | `#E8D8B8` | Fondos de UI/pergamino, playas/arenas, tonos base en Zonas de Miedo. |
| **Dusty Sage** | `#6B8E75` | Flora, biomas suaves, identidad herbívora/social. |
| **Terracotta** | `#B85D38` | Rocas, cañones, hongos moteados, identidad carnívora/cálida. |
| **Walnut Ink** | `#2B1E16` | **Tinta maestra** de contornos 2D/3D, achurado (*crosshatching*) y marcos de UI. |
| **Faded Teal** | `#4A707A` | Océanos, cielos, pozas de marea, tonos adaptables y ondas sensoriales. |
| **Amber Glow** | `#FFC837` | Frutos/recompensas interactuables, Energía Neuronal, selecciones y soles gemelos. |

**Rasgos icónicos del mundo:**
- **Planeta primordial exótico estilizado** con **soles gemelos** en cielo turquesa brillante.
- **Tinta orgánica `#2B1E16`** + achurado fino en rocas, troncos, criaturas y menús de pergamino.
- **Bioluminiscencia selectiva** en aguas profundas microbianas ([[era_celular_galeria]]) y cuevas/refugios ([[entornos_galeria]]).
- **Contraste sensorial en Zonas de Miedo:** entorno lavado a carbón/pergamino donde solo brillan los estímulos detectados por olfato, oído e inteligencia.

**Galerías completas:** [[era_celular_galeria|Era Celular 2D]] · [[criaturas_galeria|Criaturas 3D]] · [[entornos_galeria|Entornos]] · [[ui_paletas_galeria|UI y Paletas]]
