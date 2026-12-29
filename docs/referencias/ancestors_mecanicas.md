---
title: Referencia — Mecánicas de Ancestors
tags:
  - referencia
  - ancestors
  - mecanicas
  - era3
status: active
---

# Referencia: Mecánicas de *Ancestors: The Humankind Odyssey*

> Síntesis basada en la **Ancestors: The Humankind Odyssey Wiki (Fandom)**, Wikipedia y guías de mecánicas comunitarias. Enfocada en cómo integrar sus sistemas cognitivos y generacionales cuando la especie desarrolla inteligencia en *SporeLikeGame*.
>
> Relacionados: [[00_Inicio_MOC]] · [[GDD_PROYECTO]] · [[spore_mecanicas]] · [[arte_estilo_borderlands]] · [[godot4_documentacion]]

---

## 1. Bucle Principal de Progresión

El progreso en *Ancestors* no es una barra lineal de experiencia, sino un ciclo interconectado de cuatro piezas:

```mermaid
flowchart TD
    A["Explorar, usar sentidos y sobrevivir"] --> B["Ganar Energía Neuronal y revelar neuronas"]
    B --> C["Pasar de Generación (fijar neuronas con puntos de crías)"]
    C --> D["Las crías crecen y activan Mutaciones Genéticas"]
    D --> E["Ejecutar Salto Evolutivo (fijar mutaciones y avanzar era)"]
    E --> A
```

---

## 2. La Red Neuronal (Árbol de Capacidades)

Funciona como el «árbol de habilidades» del cerebro, dividido en grandes ramas:
- **Sentidos** (olfato, oído, inteligencia/vista).
- **Motricidad** (movimiento, equilibrio, uso de dos manos, bipedismo).
- **Inteligencia** (concentración, memoria, identificación de objetos).
- **Comunicación** (alertas, coordinación del clan, intimidación grupal).
- **Metabolismo** (digestión de distintos alimentos, resistencia a toxinas, sueño).

### Cómo funciona
- **Energía Neuronal (XP):** Pool central obtenido al descubrir hitos, usar sentidos, comer cosas nuevas, crear herramientas o vencer el miedo. **Llevar crías contigo multiplica la Energía Neuronal obtenida.**
- **Revelar y activar:** Realizar una acción en el mundo (ej. caminar erguido, olfatear, golpear piedras) revela neuronas ocultas (nodos grises/negros). Luego gastas Energía Neuronal para activarlas (nodos blancos).
- **Riesgo de pérdida:** Una neurona activada **NO es permanente** por sí sola. Si avanzas de generación sin «reforzarla», se reinicia y tendrás que volver a gastarla.

---

## 3. Generaciones y Puntos de Refuerzo

Al hacer crecer al clan y elegir **Pasar una Generación**:
- Los ancianos mueren, los adultos se vuelven ancianos y las crías se convierten en adultos.
- El jugador recibe **Puntos de Refuerzo iguales al número de crías vivas** en el clan (ciertos eventos/lugares extraordinarios, como meteoritos en el juego original, también pueden otorgar refuerzos extra).
- Antes del salto generacional, el jugador elige **qué neuronas activadas bloquear permanentemente** para su linaje en esa línea de tiempo.

---

## 4. Mutaciones Genéticas

- Ciertas ramas avanzadas del cerebro y el cuerpo están **bloqueadas tras Mutaciones Genéticas** (ej. mejor digestión de carne, capacidad craneal, cambios óseos).
- **Cómo aparecen:** Al nacer, las crías tienen probabilidad (~50% en el juego original) de traer una mutación genética latente.
- **Maduración:** Una cría no usa la mutación hasta crecer y convertirse en **Adulto** (y puede conservarla hasta ser **Anciano**).
- **Consolidación:** Las mutaciones **NO se fijan con puntos de refuerzo de generación**. Solo se vuelven permanentes para toda la especie al ejecutar un **Salto Evolutivo** mientras un adulto o anciano la porta.

---

## 5. Saltos Evolutivos (*Evolution*)

- Se activan desde el refugio/asentamiento.
- **Fijan permanentemente** todas las mutaciones genéticas activas en adultos y ancianos vivos.
- Evalúan las **hazañas evolutivas** completadas (descubrimientos, conquistas de territorio, supervivencia, crías nacidas, bajas evitadas) para avanzar el reloj evolutivo y cambiar de especie/era.
- Equilibrar cuándo *pasar de generación* (fijar neuronas normales y madurar mutaciones) y cuándo *evolucionar* (fijar mutaciones para siempre) es el núcleo estratégico del juego.

---

## 6. Sentidos, Zonas de Miedo y Dopamina

- **Sentidos activos (Olfato, Oído, Inteligencia):** Al mantener pulsado cada sentido, el jugador escanea el entorno en busca de comida, agua, depredadores, rastros de clan y objetos desconocidos.
- **Zonas de Miedo:** Al salir del territorio conocido, el mundo **se desatura** (pierde color) y entran sensaciones de peligro.
- **Medidor de Dopamina:** Representa calma, orientación y coraje. Quedarse quieto o asustado la drena. Usar los sentidos para **identificar elementos desconocidos** la rellena.
- **Vencer el Miedo:** Al reunir suficiente reconocimiento del entorno, aparece la acción de *Conquistar el miedo*, disipando la oscuridad del área y convirtiéndola en territorio seguro (ganando además Energía Neuronal).
- **Histeria:** Si la dopamina llega a cero, el personaje pierde el control por pánico y huye automáticamente hasta el refugio.

---

## 7. Clan, Fabricación por Experimentación y Metabolismo

- **Clan / Linaje:** Grupo formado por adultos, ancianos y crías. Proteger y llevar crías no solo da más energía, sino que asegura el futuro reproductivo y el pool de refuerzos/mutaciones.
- **Fabricación sin recetas:** El jugador aprende por ensayo y error. Requiere desbloquear primero capacidades motoras (ej. **usar dos manos**). Ejemplos clásicos: golpear una roca contra otra para hacer un *tajador/afilador*, y usarlo sobre una rama para crear una *lanza/palo afilado*.
- **Metabolismo:** Medidores de **hambre, sed, resistencia (estamina) y sueño**. Comer alimentos crudos o tóxicos causa estados negativos hasta que la especie adapta su metabolismo mediante neuronas y mutaciones.

---

## 8. Combate, Intimidación y Esquive

En lugar de combos complejos, el combate se basa en **tensión y ventanas rítmicas con señales sonoras**:
1. **Intimidación:** Ante un depredador cercano, rugir/gritar en grupo o portando herramientas puede ahuyentarlo sin pelear.
2. **Esquive:** Si ataca, el tiempo se ralentiza brevemente; el jugador mantiene dirección + acción y suelta al escuchar la **señal sonora («ping»)**.
3. **Contraataque:** Portando una herramienta/arma natural, se realiza el mismo timing en cámara lenta para golpear o espantar al depredador.

---

## 9. Qué Tomamos y Cómo Se Fusiona con *Spore* en *SporeLikeGame*

| Mecánica de *Ancestors* | Integración con *Spore* en la Era 3 |
| :--- | :--- |
| **Red Neuronal + Energía** | Se desbloquea cuando la criatura alcanza el umbral de inteligencia de *Spore*. Ahora evolucionas **cuerpo (ADN)** y **mente (Energía Neuronal)**. |
| **Crías = Refuerzos y Multiplicador** | El nido de *Spore* cobra sentido táctico real: tener crías protege tus neuronas aprendidas y genera nuevas mutaciones. |
| **Mutaciones Genéticas → Salto Evolutivo** | En vez de un menú abstracto, un Salto Evolutivo consolida las mutaciones mentales de *Ancestors* y habilita una gran revisión morfológica en el Editor de *Spore*. |
| **Sentidos + Zonas de Miedo / Dopamina** | Se conecta de forma espectacular con el **estilo visual *Borderlands***: en zonas seguras los colores son vívidos y tipo cómic; en zonas de miedo el mundo se lava a tinta gris/negra y solo recupera color al usar sentidos. |
| **Experimentación de herramientas** | Dependiente de la anatomía diseñada por el jugador (si evolucionaste manos, pinzas o tentáculos hábiles en *Spore*, manipulas objetos distinto). |
| **Metabolismo adaptable** | Enlazado a la dieta de la Era 1–2 (herbívoro, carnívoro, omnívoro) y ampliable mediante mutaciones. |
