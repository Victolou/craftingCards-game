# Crafting Cards — Arquitectura

## Fase actual de desarrollo

Fase 1: arquitectura y estructura base del proyecto.

## Carpetas principales

- `scripts/core/`: estado de la partida y coordinación general.
- `scripts/data/`: definiciones reutilizables de materiales, recetas y cartas.
- `scripts/cards/`: instancias de cartas durante la partida y lógica relacionada.
- `scripts/players/`: estado de los jugadores y gestión de sus manos.
- `scripts/turns/`: flujo de turnos (pendiente de implementar).
- `scripts/crafting/`: validación de recetas y acciones de fabricación (pendiente de implementar).
- `scripts/special_cards/`: encantamientos y cartas de oro (pendiente de implementar).
- `scripts/ai/`: toma de decisiones del oponente (pendiente de implementar).
- `scripts/interface/`: escenas y scripts de la interfaz (pendiente de implementar).
- `scenes/`: escenas de Godot.
- `assets/`: recursos visuales y de audio.

## Reglas de diseño reflejadas en el código

- El mazo compartido contiene 39 cartas.
- Cada jugador puede tener un máximo de 10 cartas en la mano.
- Hay seis definiciones de materiales y nueve recetas.
- Las cartas de encantamiento están vinculadas al identificador de una receta/objeto.
- Las puntuaciones se almacenan como números enteros que representan medios puntos (`score_x2`) para evitar errores de redondeo.
- El estado inicial de la partida contiene dos jugadores y un mazo compartido barajado.

## Sistemas que todavía no están implementados

- Robar y descartar cartas.
- Temporizadores de turno y acciones automáticas.
- Fabricación de objetos y consumo permanente de materiales.
- Resolución de encantamientos y sacrificio de objetos.
- Efectos de las cartas de oro.
- Final de la partida y resolución de empates.
- Multijugador local/en línea e inteligencia artificial.

Estos sistemas se incorporarán en sus respectivas fases de desarrollo, una vez que se hayan concretado los detalles de las reglas que todavía están pendientes.
