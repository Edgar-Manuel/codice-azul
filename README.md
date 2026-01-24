# CODICE AZUL

**Un juego para enviarte cartas a ti mismo**

![Version](https://img.shields.io/badge/version-0.1.0--prealpha-blue)
![Engine](https://img.shields.io/badge/engine-Godot%204.2-478cbf)
![Status](https://img.shields.io/badge/status-Pre--Alpha-orange)

---

## 📖 Sobre el Juego

CODICE AZUL es un juego procedural emocional donde exploras un río infinito de casas azules, escribes cartas a tu yo del pasado, y enfrentas al Protocolo 47 - un sistema que intenta borrar tus recuerdos no guardados.

**Inspirado en**: La historia de un abuelo que escribió un programa en QBasic para encontrar a su hijo perdido.

### Pilares de Diseño

1. **Privacidad Primero**: Nunca almacena datos personales identificables (PII)
2. **Generación Procedural Emocional**: Cada río es único para cada jugador
3. **Volatilidad Consciente**: Las cartas no guardadas se pierden - es parte del juego
4. **Persistencia Física**: Puedes imprimir casas azules como PDFs para preservarlas

---

## 🎮 Estado del Desarrollo

**Versión Actual**: 0.5.0-alpha
**Progreso**: 5/8 Milestones Completados (62.5%)

### ✅ Implementado (Milestone 1 - Completado)

#### Sistemas Core
- ✅ **PlayerDataManager** - Gestión de semillas anónimas con SHA256
- ✅ **RiverGenerator** - Generación procedural de ríos (km 0-500+)
  - Biomas emocionales (Delta, Cataratas, Pantano, Debug, Presa)
  - Puentes con materiales dinámicos (madera, piedra, cuerda, memoria)
  - Casas azules con colores que cambian según hora del día
- ✅ **Protocol47** - Sistema de degradación emocional
  - Amenaza que aumenta con inactividad
  - Cola de borrado con advertencias
  - Sistema de "override" para salvar entidades
- ✅ **LetterSystem** - Generación de cartas poéticas
  - Plantillas basadas en acciones del jugador
  - Cache volátil (solo en RAM)
  - Exportación a JSON

#### Entidades
- ✅ **BlueHouse** (Casa Azul)
  - Detección de jugador con Area3D
  - Sistema de impresión (inmunidad al Protocolo)
  - Casas doradas (reimportadas desde QR)
- ✅ **Bridge** (Puente)
  - Límite de peso emocional
  - Estados: estable, ruina, colapsado
  - Puentes especiales que hablan (Silas)
- ✅ **Player** (Cartero Lambda)
  - Controlador FPS sin sprite visible
  - Solo cámara (el jugador es invisible)

#### NPCs
- ✅ **BaseNPC** - Clase base para NPCs
- ✅ **Remy** - El Reflejo (aparece en números primos)

#### Escenas
- ✅ **Main.tscn** - Escena principal con:
  - Generación dinámica del río
  - Renderizado por distancia (chunking)
  - Iluminación que cambia según bioma

### ✅ Implementado (Milestone 2 - Completado)

#### UI Systems
- ✅ **LetterUI** - Interfaz visual de cartas
  - Animación de máquina de escribir
  - Cola de cartas secuencial
  - Botones de imprimir y cerrar
  - Fade in/out animations
- ✅ **TerminalWindow** - Terminal de Protocol47
  - Logs en tiempo real
  - Indicador de amenaza (THREAT %)
  - Sistema de comandos interactivos (help, status, override, etc.)
  - Efecto de glitch visual
  - Minimizable (F1)
- ✅ **GameHUD** - HUD del jugador
  - Kilómetro actual
  - Nombre del bioma
  - Estadísticas (puentes, casas, tiempo)
  - Sistema de notificaciones temporales

#### NPCs Adicionales
- ✅ **Mara** - La Carta Anónima
  - Aparece en pausas largas (>2min) cada 100km
  - Entrega cartas de otros jugadores (mock)
  - Sistema de importación de cartas
  - Preparado para servidor real

#### Integration
- ✅ Spawning dinámico de NPCs en Main.gd
- ✅ CanvasLayer con todos los UI elements
- ✅ Conexión de señales entre sistemas
- ✅ 810+ líneas de código nuevo

📄 **Documentación detallada**: Ver `MILESTONE2.md`

### ✅ Implementado (Milestone 3 - Audio System - Completado)

#### AudioManager Autoload
- ✅ **Centralizado audio system**
  - 5 audio buses (Master, Music, SFX, UI, Ambient)
  - Sound pools (10 SFX + 5 UI players)
  - Music transition system con fade in/out
  - Volume control independiente por bus

#### Audio Integration
- ✅ **UI Sounds**
  - Typing sound en LetterUI (typewriter effect)
  - Letter open/close sounds
  - Button click feedback
- ✅ **Protocol47 Sounds**
  - Glitch effects en terminal
  - Warning/deletion sounds
  - Override success/fail feedback
- ✅ **World Sounds**
  - Footstep system en Player (grass/wood detection)
  - Bridge crossing sounds
  - Door opening sounds en BlueHouse
- ✅ **NPC Sounds**
  - NPC appear/speak sounds en BaseNPC
- ✅ **Music System**
  - Biome-based music changes
  - Automatic transitions en Main.gd

#### Placeholder System
- ✅ Audio infraestructura completa sin archivos reales
- ✅ Debug logging para desarrollo
- ✅ Documentación completa en `audio/README.md`

📄 **Documentación detallada**: Ver `MILESTONE3.md`

### ✅ Implementado (Milestone 4 - Visual Improvements - Completado)

#### Custom Shaders
- ✅ **Pixelation Shader** (`shaders/pixelation.gdshader`)
  - Gradual face reveal para Remy NPC
  - Smooth Tween animation (2 seconds)
  - Controllable intensity y pixel size
- ✅ **Glitch Shader** (`shaders/glitch.gdshader`)
  - Digital distortion para Protocol47 terminal
  - Chromatic aberration y line shifts
  - Random pixel corruption
  - Intensidad basada en threat level
- ✅ **Golden Emission Shader** (`shaders/golden_emission.gdshader`)
  - Pulsing golden glow para casas protegidas
  - Customizable emission color/intensity
  - Aplicado a printed/golden flag houses
- ✅ **Vignette Shader** (`shaders/vignette.gdshader`)
  - Subtle edge darkening para atmósfera
  - Screen overlay con parámetros configurables

#### Particle Systems
- ✅ **Water Particles** (`particles/WaterParticles.tscn`)
  - 100 GPUParticles3D para river ambience
  - Blue transparent spheres con movimiento sutil
  - 3 systems por 10m river section
  - Dynamic loading/unloading con sections
- ✅ **Deletion Effect** (`particles/DeletionEffect.tscn`)
  - One-shot explosion (50 red pixels)
  - Triggers en Protocol47 deletions
  - Explosive emission con gravity fallback
  - Auto-cleanup tras 2 segundos

#### Post-Processing
- ✅ **Environment Enhancements**
  - Multi-level glow system (levels 1-4)
  - Enhanced bloom y intensity
  - Color adjustments (+5% contrast, +10% saturation)
  - Vignette overlay para depth y focus

#### Visual Integration
- ✅ Remy con pixelation shader animation
- ✅ BlueHouse con golden emission para protected houses
- ✅ TerminalWindow con glitch shader animado
- ✅ Main scene con water particles system
- ✅ Deletion effects con entity position lookup

📄 **Documentación detallada**: Ver `MILESTONE4.md`

### ✅ Implementado (Milestone 5 - More Content - Completado)

#### Silas NPC - El Puente que Habla
- ✅ **Nuevo NPC con 21 diálogos únicos**
  - Filosofía sobre peso emocional
  - Spawns en potencias de 2 (2, 4, 8, 16, 32, 64, 128...)
  - Vinculado a puentes mediante señales
  - Sistema de análisis de peso emocional

#### Letter System Expansion
- ✅ **100+ templates de cartas** (era ~30)
  - 18 tipos de cartas (era 6) - **+200%**
  - Nuevos tipos: talk_to_silas, biome_change, achievements, etc.
  - Tipos expandidos con más variedad
- ✅ **Nuevos placeholders y destinatarios**
  - {dialogue_count}, {old_biome}, {new_biome}, {threat}
  - Destinatarios específicos para cada tipo

#### Special Events System
- ✅ **SpecialEvents autoload**
  - Detecta 6 tipos de kilómetros especiales
  - Números primos, Fibonacci, potencias de 2
  - Centenarios, cuadrados perfectos
  - Eventos de tiempo (medianoche, amanecer)
- ✅ **Generación automática de cartas**
  - Evento → Carta → Notificación
  - Tracking para evitar duplicados

#### Achievement System
- ✅ **AchievementManager autoload con 35 logros**
  - Exploración (4): Primeros Pasos, Maratón, Centenario, Medio Millar
  - Puentes (2): Aprendiz, Maestro
  - Casas (2): Casa Nueva, Vecindario
  - Cartas (3): Primera Carta, Corresponsal, Epistolar
  - Protocol47 (3): Resistencia, Rebelde, Líder
  - Tiempo (3): Hora, Maratónico, Dedicado
  - NPCs (3): Remy, Silas, Mara
  - Especiales (3): Búho Nocturno, Madrugador, Buscador de Patrones
  - Meta (2): Permanencia, Archivista
- ✅ **Sistema de progreso**
  - Cálculo de progreso (0.0-1.0)
  - Persistencia en save file
  - Notificaciones y cartas automáticas

#### Integration
- ✅ Main.gd actualizado con detección de eventos
- ✅ Chequeo automático de achievements
- ✅ Spawning de Silas en potencias de 2
- ✅ 1502+ líneas de código nuevo

📄 **Documentación detallada**: Ver `MILESTONE5.md`

---

## 🗺️ Roadmap

### ✅ Milestone 1 (Semana 1): Core Systems - COMPLETADO
- [x] PlayerDataManager con SHA256 hashing
- [x] RiverGenerator procedural
- [x] Protocol47 degradation system
- [x] LetterSystem con plantillas poéticas
- [x] Entidades básicas (Player, BlueHouse, Bridge, Remy)
- [x] Main scene con dynamic loading

### ✅ Milestone 2 (Semana 2): UI Systems - COMPLETADO
- [x] LetterUI con typewriter effect
- [x] TerminalWindow con comandos interactivos
- [x] GameHUD con estadísticas
- [x] Mara NPC para cartas inter-jugador (mock)
- [x] Sistema de notificaciones

### ✅ Milestone 3: Audio System - COMPLETADO
- [x] AudioManager autoload con buses
- [x] Sound pools para SFX y UI
- [x] Music transition system
- [x] Integration en todas las entidades
- [x] Footstep system en Player
- [x] Audio documentation completa

### ✅ Milestone 4: Visual Improvements - COMPLETADO
- [x] 4 custom shaders (pixelation, glitch, golden emission, vignette)
- [x] 2 particle systems (water, deletion effect)
- [x] Post-processing (glow, color adjustment)
- [x] Visual integration en todos los sistemas
- [x] Performance optimization

### ✅ Milestone 5: More Content - COMPLETADO
- [x] Silas NPC (puente hablante funcional)
- [x] 100+ plantillas de cartas (18 tipos)
- [x] Eventos especiales en km importantes (6 tipos)
- [x] Achievement/logros system (35 logros)
- [x] SpecialEvents autoload
- [x] Expansión de LetterSystem (+233%)

### 📋 Milestone 6: PDF Export & Persistence
- [ ] Sistema de impresión a PDF real
- [ ] Generación de QR codes
- [ ] Sistema de importación desde QR
- [ ] Golden houses con visual upgrade
- [ ] Pantalla de consentimiento

### 📋 Milestone 7: Main Menu & Polish
- [ ] Menú principal con lore
- [ ] Configuración de accesibilidad
- [ ] Tutorial/onboarding
- [ ] Credits screen

### 📋 Milestone 8: Testing & Deployment
- [ ] Bugfixing completo
- [ ] Performance optimization
- [ ] Auditoría de privacidad
- [ ] Builds para Windows/Linux/Mac
- [ ] Itch.io deployment

---

## 🏗️ Arquitectura Técnica

### Estructura de Directorios

```
res://
├── _autoload/                 # Singletons (sistemas globales)
│   ├── PlayerDataManager.gd   # Gestión de semillas anónimas
│   ├── RiverGenerator.gd      # Generación procedural
│   ├── Protocol47.gd          # Sistema de degradación
│   ├── AudioManager.tscn      # Sistema de audio centralizado
│   └── AchievementManager.gd  # Sistema de logros
├── core/
│   └── systems/
│       ├── LetterSystem.gd    # Sistema de cartas (100+ templates)
│       └── SpecialEvents.gd   # Sistema de eventos especiales
├── entities/
│   ├── Player/
│   │   ├── Player.gd
│   │   └── Player.tscn
│   ├── NPC/
│   │   ├── BaseNPC.gd
│   │   ├── Remy.gd
│   │   ├── Remy.tscn
│   │   ├── Mara.gd
│   │   ├── Mara.tscn
│   │   ├── Silas.gd           # El Puente que Habla
│   │   └── Silas.tscn
│   └── Structures/
│       ├── BlueHouse.gd
│       ├── BlueHouse.tscn
│       ├── Bridge.gd
│       └── Bridge.tscn
├── scenes/
│   ├── Main.gd
│   └── Main.tscn
├── ui/
│   ├── LetterUI.tscn          # Interfaz de cartas
│   ├── TerminalWindow.tscn    # Terminal de Protocol47
│   ├── GameHUD.tscn           # HUD del jugador
│   └── VignetteOverlay.tscn   # Post-processing overlay
├── shaders/
│   ├── pixelation.gdshader    # Shader de pixelación (Remy)
│   ├── glitch.gdshader        # Shader de glitch (Protocol47)
│   ├── golden_emission.gdshader # Shader de emisión dorada
│   └── vignette.gdshader      # Shader de viñeta
├── materials/
│   ├── pixelation_material.tres
│   └── golden_house_material.tres
├── particles/
│   ├── WaterParticles.tscn    # Partículas de agua
│   └── DeletionEffect.tscn    # Efecto de borrado
├── audio/
│   ├── music/                 # Música por bioma (placeholders)
│   ├── sfx/                   # Efectos de sonido (placeholders)
│   └── README.md              # Documentación de audio
├── project.godot
├── default_bus_layout.tres    # Configuración de audio buses
├── MILESTONE1.md
├── MILESTONE2.md
├── MILESTONE3.md
├── MILESTONE4.md
├── MILESTONE5.md
└── README.md
```

### Flujo de Datos (Privacy-First)

```
PlayerAction → Hash → Seed Diaria → RiverGenerator → Contenido Procedural
     ↓
LetterSystem (genera cartas) → Cache Volátil (RAM)
     ↓
Protocol47 (lee cache) → Decide borrar/mantener
     ↓
Export → PDF/JSON (sin metadatos del jugador)
```

**CRÍTICO**: Ningún dato personal se guarda en disco sin consentimiento explícito.

---

## 🎨 Sistemas Únicos

### 1. Generación Procedural Consciente

- **Números Mágicos**: Primos, potencias de 2, Fibonacci tienen significado especial
- **Biomas Emocionales**: 5 zonas con iluminación y música únicas
- **Casas Azules**: Color cambia con hora del día (se siente "vivo")

### 2. Protocol47 - El Antagonista

- No es un enemigo tradicional
- Borra NPCs y casas basándose en **inactividad del jugador**
- Cada borrado genera una **carta póstuma**
- Puede ser desactivado (pero eso tiene consecuencias narrativas)

### 3. Sistema de Cartas Poéticas

Ejemplo de carta generada:

```
Hoy crucé el puente 47 y pensé en ti.
¿Lo cruzaste tú también?
Te dejé la mitad del puente por si necesitas volver.

— Cartero Lambda [a3f9c1d8]
```

### 4. Persistencia Física

- Exporta casas azules como PDFs con QR codes
- Escanear el QR recrea la casa como **casa dorada** (inmune)
- Puedes compartir PDFs con otros jugadores

---

## 🔒 Privacidad y Ética

### Datos que SÍ guardamos (anonimizados)
- Hash SHA256 del hardware (irreversible)
- Tiempo de juego
- Patrones de pausa (duración promedio)
- Ratio de exploración
- Kilómetro actual

### Datos que NUNCA guardamos
- ❌ Nombre, email, IP
- ❌ Texto de cartas (solo viven en RAM)
- ❌ Datos identificables de ningún tipo

### Archivo de Guardado

```json
{
  "metadata": {
    "seed": "a3f9c1d8e7b2...",  // Hash SHA256
    "playtime_seconds": 12470,
    "protocol47_affinity": 0.43
  },
  "river_state": {
    "current_km": 94,
    "bridges_crossed": 23,
    "houses_unlocked": 47
  },
  "emotional_log": [
    {"day": 1, "avg_pause": 3.2, "exploration": 0.8}
  ]
}
```

**Ningún texto de cartas se guarda aquí.**

---

## 🚀 Cómo Ejecutar (Desarrolladores)

### Requisitos
- **Godot 4.2.1+** ([Descargar](https://godotengine.org/download))
- Git

### Pasos

```bash
# Clonar el repositorio
git clone https://github.com/Edgar-Manuel/C-digo-Azul-.git
cd C-digo-Azul-

# Abrir con Godot
godot4 --editor project.godot

# O ejecutar directamente
godot4 --path . scenes/Main.tscn
```

### Controles

#### Movimiento
- **WASD** - Moverse
- **Mouse** - Mirar alrededor
- **ESC** - Liberar/capturar cursor

#### Interacción
- **E** - Recibir carta de Mara (cuando está cerca)
- **SPACE** - Saltar animación de escritura (en cartas)

#### UI
- **F1** - Toggle Terminal de Protocol47
- **~** (tilde) - Enfocar input de terminal
- **ESC** - Cerrar carta actual

#### Debug
- **Enter** - Guardar juego
- **F2** - Generar carta manual
- **Backspace** - Ver logs en consola

---

## 🧪 Testing de Privacidad

### Auditoría Automática (Pendiente)

```python
# tools/audit_privacy.py
def audit_save_file(path):
    """Verifica que no haya PII en el save file"""
    forbidden_keys = ['name', 'email', 'ip', 'username']
    # ... verificación
```

Ejecutar antes de cada build:
```bash
python tools/audit_privacy.py user://codice_azul_*.save
```

---

## 🎯 Filosofía de Diseño

### "No todo puede salvarse. Elige bien."

Este juego explora:
- **Volatilidad emocional**: No todo necesita ser preservado
- **Consentimiento**: El jugador decide qué guardar
- **Conexión sin invasión**: Comparte sin revelar identidad
- **Memoria como override**: Recordar es más poderoso que guardar

### Inspiración

> "El día que alguien llore con tu juego, dejará de ser tuyo.
> Será de quien llore. Y eso es lo único que querías."
>
> — Del archivo `README.txt` oculto en el juego

---

## 🤝 Contribuir

### Áreas que necesitan ayuda
- [ ] Arte 2D/3D para casas y puentes
- [ ] Música generativa (assets de audio reales)
- [ ] Testing en diferentes plataformas
- [ ] Traducciones (EN, PT, FR)
- [ ] Optimización de shaders para hardware antiguo

### Guidelines
1. Respeta la privacidad del jugador (no añadas telemetría)
2. Mantén el tono poético pero técnico
3. Documenta todo cambio emocional (commit messages honestos)

---

## 📜 Licencia

**MIT License** (Pendiente)

El código es libre. Las emociones que genere, no.

---

## 💙 Créditos

- **Concepto Original**: Historia del abuelo Nicolás "Nico" Soler (1998)
- **Desarrollo**: Claude Code + Human Collaboration
- **Motor**: Godot Engine 4.2
- **Inspiración**: Todos los que escribieron cartas que nunca enviaron

---

## 📬 Contacto

- **Issues**: [GitHub Issues](https://github.com/Edgar-Manuel/C-digo-Azul-/issues)
- **Desarrollo**: [Branch actual](https://github.com/Edgar-Manuel/C-digo-Azul-/tree/claude/codice-azul-game-fN7HJ)

---

**"Debuggea tu culpa. Mergea tu esperanza. Deployea tu vida."**

— Protocol47, último mensaje antes de ser reprogramado
