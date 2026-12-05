# Crafting Cards — Arquitectura

## Fase actual de desarrollo

Fase 4: sistema de fabricación integrado en la partida.

## Carpetas principales

- `scripts/core/`: estado de la partida y coordinación general.
- `scripts/data/`: definiciones reutilizables de materiales, recetas y cartas.
- `scripts/cards/`: instancias de cartas durante la partida y lógica relacionada.
- `scripts/players/`: estado de los jugadores y gestión de sus manos.
- `scripts/turns/`: flujo de turnos y temporizadores (pendiente de completar).
- `scripts/crafting/`: fabricación de objetos y consumo de materiales.
- `scripts/special_cards/`: encantamientos y cartas de oro (pendiente de implementar).
- `scripts/ai/`: toma de decisiones del oponente (pendiente de implementar).
- `scripts/interface/`: interfaz de la partida.
- `scenes/`: escenas de Godot.
- `assets/`: recursos visuales y de audio.

## Reglas reflejadas en el código

- El mazo compartido contiene 39 cartas.
- Cada jugador puede tener un máximo de 10 cartas en la mano.
- La mano inicial contiene 8 cartas por jugador.
- Hay seis materiales y nueve recetas.
- Cada receta solo puede fabricarse una vez durante toda la partida.
- Fabricar consume permanentemente los materiales requeridos.
- Los puntos del objeto se calculan sumando los valores internos de los materiales consumidos.
- Las puntuaciones se almacenan como enteros que representan medios puntos (`score_x2`).
- La partida termina cuando un jugador alcanza 35 puntos.
- La interfaz no revela los valores de los materiales ni la bonificación de los encantamientos.

## Sistemas pendientes

- Encantamientos y sacrificio del objeto encantado.
- Efectos de las monedas de oro.
- Temporizador inicial e inactividad.
- Completar y endurecer las reglas de final de partida y desempates.
- Multijugador local/en línea e inteligencia artificial.
- Pulido visual y recursos gráficos.
