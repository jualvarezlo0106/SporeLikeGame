---
title: Referencia — Mecánicas de Spore
tags:
  - referencia
  - spore
  - mecanicas
  - era1
  - era2
status: active
---

# Referencia: Mecánicas de *Spore*

> Síntesis basada en la **Spore Wiki**, **StrategyWiki** y documentación pública del juego (Maxis / Will Wright). Enfocada especialmente en las mecánicas que alimentan las primeras eras de *SporeLikeGame*.
>
> Relacionados: [[00_Inicio_MOC]] · [[GDD_PROYECTO]] · [[ancestors_mecanicas]] · [[godot4_documentacion]]

---

## 1. Las 5 Etapas de *Spore*

*Spore* divide la evolución completa de una especie en cinco etapas secuenciales, cada una con un género y escala distintos:

1. **Etapa Celular (2D):** Simulador acuático *top-down* (similar a *flOw*). Controlas un microorganismo que come plantas, carne o células menores para crecer, obtener ADN, elegir dieta y evolucionar hasta desarrollar un cerebro y salir a tierra.
2. **Etapa de Criatura (3D):** Mundo abierto en tercera persona. Controlas un individuo de tu especie, exploras, socializas o cazas otras especies, recolectas ADN y modificas tu cuerpo hasta alcanzar la inteligencia (sapiencia).
3. **Etapa Tribal (RTS ligero):** Transición a sociedad. Ya no evolucionas biológicamente ni usas ADN; la moneda pasa a ser **Comida**. Controlas un poblado con herramientas (caza, pesca, música, guerra) para aliar o destruir tribus vecinas.
4. **Etapa de Civilización (Estrategia macro):** Naciones con vehículos que conquistan el planeta por vía militar, económica o religiosa.
5. **Etapa Espacial (Sandbox galáctico):** Pilotas una nave en una galaxia procedural: terraformación, diplomacia, comercio, exploración y guerra.

---

## 2. Dietas y Alimentación

La dieta se define desde el inicio de la **Etapa Celular** y tiene consecuencias directas en piezas, habilidades y rasgos posteriores:

| Dieta | Etapa Celular (2D) | Etapa de Criatura (3D) | Perfil de Comportamiento |
| :--- | :--- | :--- | :--- |
| **Carnívoro** | Come trozos de carne (de células muertas) usando **mandíbulas**. Puede atacar a otras células. | Caza y mata otras especies para alimentarse. | Rasgos agresivos / depredador (ej. habilidades de ataque y golpe). |
| **Herbívoro** | Come materia vegetal/algas usando bocas de **filtro** o **probóscide**. | Forrajea frutos de plantas y árboles. | Rasgos pacíficos / sociales (ej. canto, baile, postura). |
| **Omnívoro** | Se desbloquea comiendo tanto plantas como carne (y manteniéndolo en Criatura). | Puede consumir cualquier fuente alimenticia. | Máxima flexibilidad de supervivencia y adaptación. |

---

## 3. Puntos de ADN y Bucle de Progresión

### En la Etapa Celular (2D)
- Cada vez que comes existe la probabilidad (o ganancia directa) de obtener **1 punto de ADN** (icono verde flotante).
- Al crecer demasiado, el juego abre el **Editor Celular**, donde inviertes ADN en nuevas partes:
  - **Bocas** (definen la dieta).
  - **Propulsión** (flagelos, cilios, chorros).
  - **Defensa / Ataque** (púas, toxinas, descarga eléctrica).
  - **Sensores** (ojos primitivos).
- Al llenar la barra de progreso evolutivo, la célula desarrolla cerebro y patas para pasar a la Etapa de Criatura.

### En la Etapa de Criatura (3D)
- El ADN se gana **haciendo amigos** (canto, baile, pose, encanto), **extinguiendo/cazando especies rivales** o **completando mini-misiones de nido**.
- El ADN se acumula y se gasta al **llamar a una pareja** y entrar en el **Creador de Criaturas**.
- **Regla amigable para el jugador:** vender partes sobrantes reembolsa el **100% del ADN** invertido, fomentando la experimentación sin castigo.
- Al llenar el medidor de tamaño cerebral, el jugador puede disparar el botón de **Evolucionar** para pasar a la etapa social/tribal.

---

## 4. Creador de Criaturas y Animación Procedural

Uno de los pilares técnicos más conocidos de *Spore*:
- **Anatomía ligada a estadísticas:** Al deformar la columna/torso y añadir extremidades, bocas, manos, pies o armas, cada pieza modifica estadísticas reales: *Salud, Velocidad, Planeo, Mordida, Golpe, Escupitajo, Nivel Social, etc.*
- **Animación Procedural:** En lugar de animaciones prefabricadas para cada cuerpo posible, el motor calcula sobre la marcha:
  - Cinemática inversa (**IK**) de extremidades.
  - Distribución de peso y centro de gravedad.
  - Ciclos de marcha (*gait cycles*) según el número y colocación de patas (2 patas, 6 patas, sin patas/reptando o saltando).

---

## 5. Rasgos de Consecuencia (*Consequence Traits*)

El estilo de juego en cada etapa otorga un **Rasgo de Consecuencia** clasificado en tres colores que arrastran bonificaciones a las etapas siguientes:

- **Rojo (Carnívoro / Agresivo / Militar):** Bonificaciones de combate, intimidación, fuerza y armas.
- **Azul (Omnívoro / Adaptable / Económico):** Bonificaciones de velocidad, eficiencia, descuentos y energía.
- **Verde (Herbívoro / Social / Armonioso):** Bonificaciones de curación, diplomacia, felicidad y estabilidad ecológica.

En el *Spore* original, la combinación de estos 4 rasgos (Celular, Criatura, Tribal, Civilización) determina uno de los **10 arquetipos espaciales** (Guerrero, Diplomático, Científico, Comerciante, Chamán, Bardo, Ecologista, Zelote, Errante, Caballero).

---

## 6. Qué Tomamos y Qué Adaptamos para *SporeLikeGame*

| Mecánica de *Spore* | Decisión para *SporeLikeGame* | Motivo |
| :--- | :--- | :--- |
| **Etapa Celular 2D con ADN y partes** | **Adoptar como núcleo de la Era 1** | Es divertida, inmediata, muy visual y excelente para un primer prototipo jugable. |
| **Dietas (Herbívoro / Carnívoro / Omnívoro)** | **Adoptar y profundizar** | Se conecta de forma natural con el metabolismo evolutivo de *Ancestors* en la Era 3. |
| **Reembolso de ADN al experimentar** | **Adoptar** | Anima al jugador a probar morfologías distintas sin miedo a «arruinar» su partida. |
| **Rasgos de Consecuencia (Rojo / Azul / Verde)** | **Adoptar** | Da peso real a las decisiones tempranas cuando la especie gana inteligencia. |
| **Animación procedural 100% libre** | **Simplificar con inteligencia** | Usar cuerpos modulares con **sockets controlados e IK acotado** reduce enormemente el riesgo técnico frente a una deformación totalmente libre. |
| **Cierre abrupto del ADN al pasar a Tribu** | **Reemplazar / Fusionar con *Ancestors*** | En lugar de abandonar la evolución biológica al volverse inteligente, la combinamos con **mutaciones genéticas, red neuronal y saltos evolutivos**. |
