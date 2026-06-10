# AUDITORÍA COMPLETA — CODICE AZUL
**Fecha**: Junio 2026 · **Motor**: Godot 4.2 · **Alcance**: 30 scripts GDScript (~7.200 líneas), 20 escenas, 4 shaders, 21 assets de audio

---

## 1. Diagnóstico general

El proyecto tenía una **base de diseño excelente** (concepto original, pilares claros, arquitectura de autoloads razonable) pero **nunca fue ejecutable**: 7 scripts no compilaban, la escena principal no cargaba, y la mecánica central (las cartas) crasheaba silenciosamente en runtime. La documentación afirmaba "100% completado, calidad 8.9/10" — la realidad era un proyecto que no arrancaba. La causa raíz: el código nunca se validó dentro del motor.

**Estado tras esta auditoría**: el juego compila sin errores, las 3 escenas (menú, juego, tests) corren limpias en Godot 4.2.2, y la suite de tests pasa 7/7.

---

## 2. Problemas críticos (resueltos ✅)

| # | Problema | Impacto | Fix |
|---|----------|---------|-----|
| 1 | `class_name` después de `signal` en LetterSystem/SpecialEvents | Error de parseo → Main.tscn no cargaba → **el juego no arrancaba** | Movido a la primera línea |
| 2 | Autoload llamado `Theme` (clase nativa de Godot) | La clase nativa tiene prioridad → todas las llamadas al singleton fallaban | Renombrado a `UITheme` |
| 3 | `Bridge.gd`: variable con el mismo nombre que la señal `player_on_bridge` | Error de parseo | Variable renombrada |
| 4 | `Silas.gd`: variable `age` inexistente | Error de parseo | `_age` (de BaseNPC) |
| 5 | `TestSuite.gd`: `"=" * 60` (sintaxis Python) | Error de parseo | `"=".repeat(60)` |
| 6 | **LetterSystem: `float % int`** en la selección de plantilla | **Todas las cartas crasheaban** — la mecánica central del juego estaba muerta | Conversión a `int` |
| 7 | **La semilla se regeneraba en cada arranque** (timestamp+salt) | El archivo de guardado tenía un nombre nuevo cada sesión → **las partidas nunca se podían cargar**; el río cambiaba cada arranque | Semilla persistida en `user://player_seed` |
| 8 | Silas: formateo `%` con 7 argumentos sobre plantillas con 0–2 placeholders | Crash al hablar con Silas (14 de 21 diálogos) | Cada plantilla formatea sus propios datos, con estado en vivo |
| 9 | `Silas.tscn`: Area3D llamada `ProximityArea` (BaseNPC busca `$Area3D`) | Silas nunca detectaba al jugador | Nodo renombrado |
| 10 | **WASD no estaba mapeado** (se usaban `ui_*`, solo flechas) | El control prometido en el README no funcionaba | Input map propio: WASD+flechas, `interact`, `print_house`, `import_house` |
| 11 | Asignación de `float` a variables `int` tipadas (Bridge, BlueHouse) | Error de runtime al inicializar entidades | Conversiones explícitas |
| 12 | Protocol47: RNG sembrado con `entity_id.hash()` | El "override" era determinista: si fallaba para una entidad, **fallaba siempre** — frustración garantizada | `rng.randomize()` |
| 13 | AudioManager: `pitch_scale` podía ser ≤ 0 | Errores del motor en cada clic del menú | Clamp de variación a [0, 0.5] |
| 14 | `load_game()` releía el disco en cada llamada | Pisaba stats en memoria no guardados (pérdida de progreso) | Devuelve el estado en memoria |

## 3. Problemas importantes (resueltos ✅)

- **Los diálogos de NPCs solo se imprimían en consola** — el jugador no veía nada del contenido narrativo. → Nuevo `DialogueUI` (subtítulos con máquina de escribir, integrado vía grupo `dialogue_ui`).
- **Rendimiento en `_process`**: carga/descarga de secciones del río 60×/s (ahora solo al cambiar de km); detección de casa cercana por frame (ahora 10 Hz); Protocol47 escaneaba el árbol entero cada frame con amenaza alta (ahora cada 5 s); `threat_level_changed` se emitía cada frame (ahora solo al cambiar) y reajustaba el Environment 60×/s.
- **Spam de logs**: Protocol47 escribía ~1.000 líneas por cada tramo del 10% de amenaza. → Log una vez por decil.
- **Fuga de memoria**: la caché de `RiverGenerator` crecía sin límite. → Tope de 64 secciones con expulsión por distancia.
- **Mara**: el filtro de "pausa larga" se aplicaba después de iniciar el diálogo (inútil) y `start_dialogue()` se llamaba dos veces. → Filtro primero, una sola llamada.
- **`days_since_first_launch` nunca se incrementaba** (siempre 0; Remy y la progresión por días no funcionaban). → Calculado desde la fecha de primer arranque persistida.
- **Tweens acumulables** en GameHUD (notificaciones parpadeantes) y LetterUI (cierre duplicado por ESC+botón). → Kill del tween anterior / guard de cierre.
- **Ajustes de Environment sin `adjustment_enabled`** → los efectos de amenaza no se veían.
- **km negativos** al caminar hacia atrás (generaba secciones inválidas). → Clamp a 0.
- **Repo sin `.gitignore`** (la caché `.godot/` se versionaba). → Añadido.

## 4. Problemas menores (resueltos ✅ / anotados 📝)

- ✅ Shader de pixelación muestreaba un sampler nunca asignado → `hint_default_white` + modulación por color base.
- ✅ `AchievementManager.get_achievement_progress` no contemplaba `special_kms_found` (logro siempre a 0%) + guard de división por cero.
- ✅ `houses_lost_to_47` se incrementaba también al borrar NPCs.
- ✅ Aviso "Pulsa P para imprimir" al acercarse a una casa (antes la mecánica era invisible).
- ✅ Efectos de partículas con `await` en callbacks → timers conectados (sin corrutinas colgadas de objetos muertos).
- 📝 `Silas.tscn` usa raíz `CharacterBody3D` mientras Remy/Mara usan `Node3D` (funciona, pero inconsistente).
- 📝 Los logros "night_owl"/"early_bird" solo se chequean al cambiar de km (si juegas a medianoche sin moverte, no saltan).
- 📝 `_speak_silas()` en Bridge duplica conceptualmente al NPC Silas — candidato a unificar.
- 📝 Los archivos de audio son placeholders silenciosos (0 bytes de contenido real).

---

## 5. Auditoría de diseño (game design)

**Lo que funciona** (no tocar):
- El bucle central es original: explorar → recibir cartas de tu yo pasado → decidir qué preservar bajo presión de Protocol47. La *volatilidad consciente* (lo no guardado se pierde) es una mecánica emocional única.
- Los números mágicos (primos→Remy, potencias de 2→Silas) dan textura al espacio sin coste de contenido.
- Protocol47 como antagonista sistémico (castiga la inactividad, no la habilidad) encaja con el tono contemplativo.

**Debilidades detectadas y recomendaciones**:
1. **No hay objetivo a corto plazo visible.** El jugador camina sin saber por qué. → *Quick win*: el HUD ya muestra el km; añadir "próximo km especial: 47 (primo)" usando `SpecialEvents.get_next_special_km()` (la función ya existe y no se usaba — código muerto ahora con propósito).
2. **La presión de Protocol47 es invisible hasta que es letal.** El threat sube en silencio; el primer borrado se siente arbitrario. → El terminal (F1) existe pero nada invita a abrirlo. Hacer que el primer aviso de borrado abra el terminal automáticamente.
3. **El cruce de puentes es automático** (entrar al Area3D lo cruza). El "límite de peso emocional" no implica ninguna decisión. → Convertir el cruce en interacción (E) con el análisis de peso de Silas como confirmación: convierte una mecánica decorativa en la decisión central del juego.
4. **Punto de abandono probable**: minutos 5–10, cuando el jugador ha visto 3 casas iguales y ninguna carta (ahora que las cartas funcionan, esto mejora drásticamente solo).
5. **Retención**: la semilla diaria (`get_today_seed`) ya existe — comunicarla: "El río de hoy es distinto. Vuelve mañana." en el menú.

## 6. Experiencia de usuario

- ✅ **Resuelto en esta auditoría**: WASD, diálogos visibles, aviso de interacción con casas, pitch de audio sano, modo alto contraste operativo (la colisión de `Theme` lo tenía roto).
- 📝 **Pendiente recomendado**: indicador visual del threat en el HUD (una barra fina, no solo el terminal); separar el tutorial de 10 pasos en hints contextuales (el paso 7 explica exportación que el jugador no verá en 20 minutos); gamepad (el input map nuevo lo deja a un evento de distancia).

## 7. Monetización y retención (consultoría)

Este juego **no debe tener monetización agresiva** — su valor es la confianza emocional. Modelo recomendado:
- **Premium barato (4,99 €)** o gratis con **"postal física"** como única compra: imprimir y enviar por correo real una carta/casa (servicio tipo Lob). Encaja 1:1 con la ficción de "persistencia física".
- **Viralidad orgánica**: los QR de casas ya son compartibles; añadir una imagen-postal bonita generada al exportar (el QR + el contenido poético) lista para redes sociales. Coste: bajo. Es el mejor canal de adquisición posible para este juego.
- **Retención**: río diario (ya existe) + carta semanal de resumen ("Esta semana cruzaste 23 puentes...") + los logros (ya implementados, 35).

---

## 8. Roadmap

### Quick wins (días)
- [x] Todo lo de las secciones 2–4 marcado ✅ (hecho en esta auditoría)
- [ ] Mostrar "próximo km especial" en el HUD
- [ ] Barra de threat en el HUD
- [ ] Postal-imagen al exportar casa

### Medio plazo (semanas)
- [ ] Cruce de puentes como decisión (peso emocional real)
- [ ] Audio real (los 21 archivos son placeholders silenciosos)
- [ ] Hints contextuales en lugar del tutorial monolítico
- [ ] Soporte de gamepad y remapeo en Settings (el input map ya lo permite)
- [ ] Arte: las casas son cubos; un kit modular low-poly transformaría el aspecto con ~10 meshes

### Visión 2.0
- **Cartas entre jugadores reales** (Mara ya tiene la API mock y el flujo preparado): backend mínimo anónimo, moderado, con las garantías de privacidad actuales.
- **El río como lugar persistente**: las casas impresas de otros jugadores aparecen (doradas) en tu río en el mismo km.
- **Modo "Archivo"**: releer todas tus cartas preservadas como un diario generado.
- **Final narrativo**: la Presa Protocolo 47 (km 470) como confrontación: desactivar Protocol47 para siempre… perdiendo la tensión que da significado a preservar. La decisión final del juego.

---

## 9. Cómo validar

```bash
# Importar y verificar (0 errores esperados)
godot4 --headless --import

# Tests (7/7 esperado)
godot4 --headless --path . tests/TestSuite.tscn --quit-after 300

# Jugar
godot4 --path . scenes/MainMenu.tscn
```
