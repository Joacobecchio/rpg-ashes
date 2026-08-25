---
id: ADR-004
titulo: Morir reaparece al jugador en la zona, sin castigo y sin borrar la partida
fecha: 2026-08-24
estado: aceptada
---

## Contexto

`scenes/entities/player/player.gd:131-133`:

    func _on_death() -> void:
        SaveSystem.delete_save()
        Transition.to_scene("res://scenes/ui/main_menu/main_menu.tscn")

Morir borra la partida guardada y expulsa al jugador al menú principal. Es permadeath
total, sin pantalla de muerte ni aviso. No estaba documentado en ningún lado, así que no
se sabía si era intencional o el estado más simple posible.

## Opciones consideradas

1. **Reaparecer en la zona, sin castigo** — vuelve al spawn de la escena actual con HP
   lleno, el save intacto y los flags de quest conservados. Elegida.
2. **Reaparecer en el último guardado** — conserva tensión, pero hoy solo se guarda al
   subir de nivel; exigiría diseñar autosave o puntos de guardado. Fuera de M1.
3. **Dejar el permadeath** — coherente con el tono oscuro, pero en una demo de 20-30
   minutos la mayoría de los jugadores no llegaría al final de la quest.

## Decisión

Al morir, el jugador **reaparece en el punto de spawn de la escena actual con HP
completo**. La partida guardada **no se borra** y los flags de quest se conservan.

## Por qué

ADR-002 fija que M1 es una demo narrativa y que el combate es "decente, no profundo".
Bajo ese marco la muerte es una **interrupción, no un castigo**: perder decisiones de
quest ya tomadas por un descuido en combate va en contra del objetivo de que la gente
llegue al final y viva los siete caminos.

Es además la opción más barata de implementar, y M1 premia terminar por sobre pulir.

**Lo que se sacrifica:** la tensión del combate. Se acepta: en M1 el combate no es la
fuente de tensión — las decisiones morales sí. Un sistema de muerte con peso se puede
diseñar después, cuando el combate sea el foco.

## Consecuencias

- `_on_death()` deja de llamar a `SaveSystem.delete_save()`.
- El jugador reaparece en la escena actual; no hay cambio de escena al morir.
- Hace falta feedback visual de la muerte (aunque sea un fade) para que no parezca un
  teletransporte inexplicable.
- **LOA-003 queda desbloqueado.**
