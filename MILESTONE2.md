# MILESTONE 2 - Sistema de Cartas UI

**Estado**: ✅ Completado
**Fecha**: 2026-01-24
**Versión**: 0.2.0-alpha

---

## 🎯 Objetivos Cumplidos

Milestone 2 añade la capa de interfaz visual al juego, permitiendo a los jugadores:
- Ver las cartas generadas en tiempo real
- Monitorear el Protocol47 a través de una terminal
- Seguir su progreso con un HUD
- Interactuar con Mara para recibir cartas de otros jugadores (mock)

---

## 🆕 Nuevos Sistemas Implementados

### 1. **LetterUI** (`ui/LetterUI.tscn`)

Interfaz visual para mostrar cartas con efecto de máquina de escribir.

**Características**:
- ✅ Animación de escritura carácter por carácter
- ✅ Cola de cartas (múltiples cartas se muestran secuencialmente)
- ✅ Botón "Imprimir" para preservar cartas
- ✅ Botón "Cerrar" con animación de fade
- ✅ Muestra remitente, destinatario y timestamp
- ✅ Sonido de tecleo (placeholder)
- ✅ Atajos de teclado:
  - **ESC**: Cerrar carta
  - **SPACE**: Saltar animación de escritura

**Código destacado**:
```gdscript
func _process(delta):
    if is_showing and current_char_index < current_letter.get("content", "").length():
        typing_timer += delta
        if typing_timer >= typing_speed:
            current_char_index += 1
            _update_visible_text()
```

---

### 2. **TerminalWindow** (`ui/TerminalWindow.tscn`)

Terminal de Protocol47 siempre visible (esquina superior derecha).

**Características**:
- ✅ Muestra logs del Protocol47 en tiempo real
- ✅ Indicador de amenaza (THREAT: X%)
- ✅ Comandos interactivos:
  - `help`: Mostrar comandos disponibles
  - `status`: Ver estado del protocolo
  - `override [entity_id]`: Intentar salvar entidad
  - `disable`: Desactivar Protocol47
  - `enable`: Reactivar Protocol47
  - `stats`: Ver estadísticas de borrados/salvados
- ✅ Efecto de glitch visual al borrar entidades
- ✅ Minimizable (botón ▼/▲)
- ✅ Atajos de teclado:
  - **F1**: Toggle minimizar
  - **~** (tilde): Enfocar input de comando

**Código destacado**:
```gdscript
func _trigger_glitch(intensity: float):
    glitch_intensity = intensity
    glitch_timer.start(0.05)
    # Mueve el panel aleatoriamente para simular glitch
```

---

### 3. **GameHUD** (`ui/GameHUD.tscn`)

HUD principal que muestra información del jugador.

**Características**:
- ✅ Kilómetro actual (actualizado en tiempo real)
- ✅ Nombre del bioma actual
- ✅ Estadísticas: puentes cruzados, casas abiertas, tiempo jugado
- ✅ Sistema de hints temporales (notificaciones)
- ✅ Actualización automática al cambiar de bioma

**Visualización**:
```
km 94
Pantano de las Cartas Sin Enviar
Puentes: 23 | Casas: 47 | Tiempo: 02:14
```

---

### 4. **Mara NPC** (`entities/NPC/Mara.gd`)

NPC que aparece en pausas largas y entrega cartas de otros jugadores.

**Características**:
- ✅ Aparece cuando el jugador está inactivo >2 minutos
- ✅ Spawning en km múltiplos de 100
- ✅ Pool de 5 cartas mock de "otros jugadores"
- ✅ Sistema de entrega de cartas (presiona **E** para recibir)
- ✅ Cartas anonimizadas (sin datos del jugador original)
- ✅ Material visual púrpura con emisión
- ✅ Preparado para integración con servidor real

**Cartas Mock Incluidas**:
- "Crucé 47 puentes hoy. El último se rompió..."
- "Mi casa azul favorita está en el km 13..."
- "El Protocolo 47 borró a mi primer NPC..."
- "Hoy no jugué. Solo dejé el juego abierto..."
- "¿Alguien más habla con los puentes?..."

**Código destacado**:
```gdscript
func give_letter_to_player() -> Dictionary:
    var selected = letter_pool[rng.randi() % letter_pool.size()]
    var imported_letter = letter_system.import_letter_from_other_player(selected)
    # Carta aparece automáticamente en LetterUI
```

---

## 🔧 Mejoras a Sistemas Existentes

### **Main.gd** - Spawning de NPCs

Ahora genera NPCs dinámicamente:

```gdscript
func _spawn_npcs_for_section(km: int, section: Dictionary, section_data: Dictionary):
    # Remy en números primos
    if RiverGenerator._is_prime(km):
        var remy = remy_scene.instantiate()
        section_data["npcs"].append(remy)

    # Mara en pausas largas cada 100 km
    if km % 100 == 0 and PlayerDataManager.get_idle_time() > 120.0:
        var mara = mara_scene.instantiate()
        section_data["npcs"].append(mara)
```

### **Main.tscn** - UI Integration

Añadido `CanvasLayer` con todos los UI elements:
- GameHUD (bottom-left)
- TerminalWindow (top-right)
- LetterUI (center, modal)

---

## 📊 Estadísticas de Implementación

### Archivos Nuevos
- `ui/LetterUI.gd` + `.tscn` (280 líneas)
- `ui/TerminalWindow.gd` + `.tscn` (240 líneas)
- `ui/GameHUD.gd` + `.tscn` (80 líneas)
- `entities/NPC/Mara.gd` + `.tscn` (170 líneas)
- `MILESTONE2.md` (este archivo)

### Archivos Modificados
- `scenes/Main.gd` (+40 líneas)
- `scenes/Main.tscn` (integración UI)

### Total
- **~810 líneas de código nuevo**
- **8 archivos nuevos**
- **2 archivos modificados**

---

## 🎮 Experiencia de Juego Actualizada

### Flujo Típico

1. **Inicio del juego**
   - Aparece HUD mostrando "km 0" y "Delta de los Primeros Pasos"
   - Terminal de Protocol47 visible pero sin amenaza
   - Carta de bienvenida aparece automáticamente

2. **Explorando el río (km 0-10)**
   - Cruzar puente → Carta generada con animación de escritura
   - Abrir casa azul → Carta sobre el contenido
   - HUD actualiza estadísticas en tiempo real

3. **Primer número primo (km 2)**
   - Remy aparece
   - Diálogo: "Espero. Como tú..."

4. **Inactividad (>2 min)**
   - Protocol47: "Inactividad detectada. Threat level: 10%"
   - Terminal muestra advertencias
   - Threat level aumenta gradualmente

5. **Km 47 (número primo + cultural)**
   - Remy aparece con diálogo especial
   - Bioma cambia a "Cataratas del Silencio"
   - Iluminación se oscurece
   - HUD muestra hint: "Entraste a: Cataratas del Silencio"

6. **Km 100 (pausa larga)**
   - Mara aparece si has estado inactivo
   - Diálogo ofrece carta de otro jugador
   - Presionar E → Recibir carta anónima

7. **Protocol47 ataca (threat >70%)**
   - Terminal: "SCHEDULED_DELETE: house_94_2 - 10s remaining"
   - Glitch visual en terminal
   - Jugador puede intentar override con comando o acción

---

## 🔍 Debug & Testing

### Controles de Debug Añadidos

- **F1**: Toggle Terminal (minimizar/maximizar)
- **F2**: Generar carta manual
- **Enter**: Guardar juego
- **~**: Enfocar terminal para escribir comandos

### Comandos de Terminal Útiles

```
> status
Threat: 47% | Deleted: 3 | Saved: 8

> override house_94_2
Override result: SUCCESS

> disable
Protocol47 suspended. Entities are safe... for now.

> stats
Deleted: 3 | Saved: 8 | Success Rate: 72.7%
```

---

## 🐛 Bugs Conocidos & Limitaciones

### Bugs Menores
1. **LetterUI**: Sonido de tecleo es placeholder (sin audio real)
2. **Mara**: Solo aparece si estás en pausa larga ANTES de llegar al km 100
3. **Terminal**: Glitch puede hacer que el texto se salga del panel temporalmente

### Limitaciones
1. **Mock Data**: Cartas de Mara son estáticas (no servidor real)
2. **PDF Export**: Botón "Imprimir" solo hace print() (no genera PDF real)
3. **Silas**: Puentes hablantes solo muestran diálogo en consola (no UI)

---

## 🚀 Próximos Pasos (Milestone 3)

### Prioridades
- [ ] Sistema de audio completo
- [ ] Efectos de glitch visuales mejorados
- [ ] PDF export real con QR codes
- [ ] Silas dialogue UI
- [ ] Servidor mock para cartas inter-jugador
- [ ] Menu principal con lore

### Nice-to-Have
- [ ] Animaciones de NPCs
- [ ] Partículas de agua en el río
- [ ] Shader de pixelización para Remy
- [ ] Guardar configuración de UI (posición de terminal)

---

## 💡 Lecciones Aprendidas

### Lo que Funcionó Bien
✅ Sistema de señales de Godot facilita comunicación entre sistemas
✅ CanvasLayer permite UI independiente de la cámara 3D
✅ Mock data permite probar features sin backend
✅ Comandos de terminal añaden profundidad al juego

### Challenges
⚠️ Timing de spawning de NPCs requiere testing más profundo
⚠️ Gestión de cola de cartas necesita optimización para muchas cartas
⚠️ Glitch effect puede ser disruptivo en hardware lento

---

## 📝 Notas de Desarrollo

### Para el Futuro Desarrollador

Si estás continuando este proyecto:

1. **LetterUI**: La cola de cartas está en memoria. Si quieres persistencia, añade save/load.
2. **Terminal**: Los comandos están en `_process_command()`. Fácil de extender.
3. **Mara**: Para servidor real, reemplaza `_load_mock_letters()` con `HTTPRequest`.
4. **HUD**: Usa `show_notification()` para cualquier hint temporal.

### Deuda Técnica

- [ ] LetterUI: Añadir scroll para cartas muy largas
- [ ] Terminal: Limitar memoria de logs (actualmente 100, podría crecer)
- [ ] Mara: Implementar moderación de contenido si hay servidor real
- [ ] HUD: Optimizar `_process()` (actualmente actualiza cada frame)

---

**"Las cartas no guardadas se pierden. Pero las que se leen, se quedan."**

— Del sistema de cartas, v0.2.0
