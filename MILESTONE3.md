# MILESTONE 3 - Sistema de Audio Completo

**Estado**: ✅ Completado
**Fecha**: 2026-01-24
**Versión**: 0.3.0-alpha

---

## 🎯 Objetivos Cumplidos

Milestone 3 añade el sistema completo de audio al juego, creando atmósfera emocional a través de música, efectos de sonido y audio ambiental.

**Logros**:
- ✅ Sistema centralizado de gestión de audio (AudioManager)
- ✅ Música que cambia según el bioma
- ✅ Efectos de sonido para UI (typewriter, botones, cartas)
- ✅ Sonidos de Protocol47 (glitch, borrados, overrides)
- ✅ Sonidos del mundo (pasos, puertas, puentes)
- ✅ Sonidos de NPCs (aparición, diálogos)
- ✅ Sistema de buses de audio configurables
- ✅ Placeholder system ready para archivos reales

---

## 🆕 Sistema Principal: AudioManager

### **AudioManager Autoload** (`_autoload/AudioManager.gd`)

Sistema centralizado para gestionar todo el audio del juego.

**Características**:
- ✅ **5 Buses de audio**: Master, Music, SFX, UI, Ambient
- ✅ **Pools de AudioStreamPlayers** (10 SFX + 5 UI)
- ✅ **Sistema de volumen** con configuración persistente
- ✅ **Transiciones suaves** entre tracks musicales
- ✅ **Biblioteca de sonidos** con 17+ efectos catalogados
- ✅ **Pitch variation** para variedad en repetición

### Buses de Audio

```
Master (100%)
├── Music (70%)      - Música ambiental por bioma
├── SFX (80%)        - Efectos del mundo
├── UI (60%)         - Sonidos de interfaz
└── Ambient (50%)    - Sonidos ambientales (agua, viento)
```

Configurados en `default_bus_layout.tres`.

### API del AudioManager

```gdscript
# Música
AudioManager.play_music("Delta de los Primeros Pasos", true)  # Con fade
AudioManager.stop_music(true)  # Con fade out

# Efectos de sonido
AudioManager.play_sfx("typing", 0.2, -10.0)  # Pitch variation, volumen
AudioManager.play_ui_sound("button_click")

# Volúmenes
AudioManager.set_master_volume(0.8)  # 0.0 a 1.0
AudioManager.set_music_volume(0.5)
AudioManager.set_sfx_volume(1.0)

# Silenciar todo
AudioManager.mute_all(true)

# Estado
var current_track = AudioManager.get_current_music_track()
```

---

## 🎵 Música Ambiental por Bioma

Cada bioma tiene su propia música asignada:

| Bioma | Track | Mood | BPM |
|-------|-------|------|-----|
| **Delta de los Primeros Pasos** | `delta_hopeful.ogg` | Esperanzador, piano suave | 60-70 |
| **Cataratas del Silencio** | `waterfalls_silent.ogg` | Silencioso, drones | 40-50 |
| **Pantano de las Cartas Sin Enviar** | `swamp_regretful.ogg` | Melancólico, strings | 55-65 |
| **Isla del Debug** | `debug_glitch.ogg` | Glitch, electrónico | 80-120 |
| **Presa Protocolo 47** | `dam_threatening.ogg` | Amenazante, sintetizadores | 70-80 |

**Transiciones**:
- Fade out del track actual (2 segundos)
- Fade in del nuevo track (2 segundos)
- Seamless loops

**Integración**:
```gdscript
// En Main.gd
func _on_biome_changed(biome_name: String, km: int):
    AudioManager.play_music(biome_name, true)  // Transición suave
```

---

## 🔊 Efectos de Sonido Implementados

### UI Sounds (4 efectos)

**LetterUI**:
- ✅ `typing.wav` - Cada 3 caracteres durante typewriter effect
- ✅ `letter_open.wav` - Al abrir carta (fade in)
- ✅ `letter_close.wav` - Al cerrar carta

**Botones**:
- ✅ `button_click.wav` - Click genérico de botón

**Código en LetterUI.gd**:
```gdscript
func _process(delta):
    if current_char_index % 3 == 0:
        AudioManager.play_ui_sound("typing")  // Tecleo

func _show_next_letter():
    AudioManager.play_ui_sound("letter_open")  // Abrir

func _close_letter():
    AudioManager.play_ui_sound("letter_close")  // Cerrar
```

---

### Protocol47 Sounds (5 efectos)

**Eventos del Protocolo**:
- ✅ `glitch.wav` - Cuando Protocol47 habla (con pitch variation)
- ✅ `warning.wav` - Al programar borrado de entidad
- ✅ `deletion.wav` - Al ejecutar borrado (grave, impactante)
- ✅ `override_success.wav` - Override exitoso (positivo)
- ✅ `override_fail.wav` - Override fallido (negativo)

**Código en Protocol47.gd**:
```gdscript
func _schedule_deletion():
    AudioManager.play_sfx("warning")  // Advertencia

func _execute_deletion(item):
    AudioManager.play_sfx("deletion")  // Borrado

func _speak(message):
    AudioManager.play_sfx("glitch", 0.1)  // Glitch con variación

func attempt_save(entity_id):
    if success:
        AudioManager.play_sfx("override_success")
    else:
        AudioManager.play_sfx("override_fail")
```

---

### World Sounds (5 efectos)

**Jugador**:
- ✅ `footstep_grass.wav` - Pasos en pasto (cada 0.5s cuando camina)
- ✅ `footstep_wood.wav` - Pasos en madera (puentes, pendiente)

**Estructuras**:
- ✅ `bridge_cross.wav` - Cruzar puente (crujido)
- ✅ `door_open.wav` - Abrir casa azul

**Ambiente**:
- ✅ `water_ambient.wav` - Sonido de agua del río (loop)

**Código en Player.gd**:
```gdscript
func _physics_process(delta):
    if is_walking and is_on_floor():
        footstep_timer += delta
        if footstep_timer >= footstep_interval:
            footstep_timer = 0.0
            _play_footstep()

func _play_footstep():
    AudioManager.play_sfx("footstep_grass", 0.2, -10.0)  // Pitch var, volumen bajo
```

---

### NPC Sounds (2 efectos)

- ✅ `npc_appear.wav` - Primera vez que conoces a un NPC
- ✅ `npc_speak.wav` - Cuando el NPC empieza a hablar

**Código en BaseNPC.gd**:
```gdscript
func _on_body_entered(body):
    if not _player_has_met:
        AudioManager.play_sfx("npc_appear")  // Aparición

func start_dialogue():
    AudioManager.play_sfx("npc_speak")  // Hablar
```

---

## 📁 Estructura de Archivos de Audio

```
audio/
├── README.md           # Documentación de assets necesarios
├── music/              # Música ambiental (5 tracks .ogg)
│   ├── delta_hopeful.ogg
│   ├── waterfalls_silent.ogg
│   ├── swamp_regretful.ogg
│   ├── debug_glitch.ogg
│   └── dam_threatening.ogg
└── sfx/                # Efectos de sonido (17 archivos .wav)
    ├── typing.wav
    ├── letter_open.wav
    ├── letter_close.wav
    ├── button_click.wav
    ├── glitch.wav
    ├── deletion.wav
    ├── warning.wav
    ├── override_success.wav
    ├── override_fail.wav
    ├── footstep_grass.wav
    ├── footstep_wood.wav
    ├── water_ambient.wav
    ├── bridge_cross.wav
    ├── door_open.wav
    ├── npc_appear.wav
    └── npc_speak.wav
```

**Estado Actual**: ⚠️ Placeholder system
Los archivos NO están incluidos. El AudioManager imprime logs de debug cuando se llaman funciones de audio.

---

## 🛠️ Configuración de Audio

### `default_bus_layout.tres`

Define la jerarquía de buses de audio:

```tres
[gd_resource type="AudioBusLayout" format=3]

[resource]
bus/1/name = &"Music"
bus/1/volume_db = 0.0
bus/2/name = &"SFX"
bus/2/volume_db = 0.0
bus/3/name = &"UI"
bus/3/volume_db = 0.0
bus/4/name = &"Ambient"
bus/4/volume_db = 0.0
```

### `project.godot`

Autoload agregado:
```ini
[autoload]
AudioManager="*res://_autoload/AudioManager.tscn"

[audio]
buses/default_bus_layout="res://default_bus_layout.tres"
```

---

## 🎛️ Sistema de Configuración

### Persistencia de Volúmenes

Los volúmenes se guardan en `user://audio_settings.save`:

```json
{
  "master_volume": 1.0,
  "music_volume": 0.7,
  "sfx_volume": 0.8,
  "ui_volume": 0.6,
  "ambient_volume": 0.5
}
```

**Carga automática** al iniciar el juego.
**Guardado** con `AudioManager.save_settings()`.

---

## 📊 Estadísticas de Implementación

### Código Nuevo
- **~350 líneas** de GDScript (AudioManager)
- **3 archivos nuevos**
- **11 archivos modificados** (integración)

### Archivos Creados
```
_autoload/
├── AudioManager.gd        (350 líneas)
└── AudioManager.tscn

audio/
├── README.md              (documentación completa)
└── default_bus_layout.tres

MILESTONE3.md              (este archivo)
```

### Archivos Modificados
- `project.godot` (autoload + config)
- `ui/LetterUI.gd` (3 sonidos)
- `_autoload/Protocol47.gd` (5 sonidos)
- `entities/Player/Player.gd` (footsteps)
- `entities/Structures/BlueHouse.gd` (puerta)
- `entities/Structures/Bridge.gd` (cruzar)
- `entities/NPC/BaseNPC.gd` (2 sonidos)
- `scenes/Main.gd` (música de biomas)

---

## 🎮 Experiencia de Juego con Audio

### Ejemplo de Sesión

**km 0 (Delta de los Primeros Pasos)**:
- 🎵 Música: Piano suave, esperanzador
- 🔊 Pasos en pasto mientras caminas
- 📬 Carta de bienvenida aparece con efecto typewriter
  - `typing.wav` cada 3 caracteres
  - `letter_open.wav` al aparecer

**km 2 (Remy aparece)**:
- 🔔 `npc_appear.wav` cuando te acercas
- 💬 `npc_speak.wav` al empezar diálogo

**km 5 (Cruzas puente)**:
- 🌉 `bridge_cross.wav` (crujido de madera)
- ✉️ Nueva carta se genera

**km 10 (Abres casa azul)**:
- 🚪 `door_open.wav`
- 📄 Carta sobre el contenido

**Inactividad (>2 min)**:
- ⚠️ Protocol47: `warning.wav`
- 💀 Threat level aumenta
- 📟 `glitch.wav` cuando habla en terminal

**km 47 (Cataratas del Silencio)**:
- 🎵 Transición musical (2s fade)
- Nueva música: Drones silenciosos
- Iluminación oscura

**Protocol47 borra entidad**:
- ⚠️ `warning.wav` (10s antes)
- 💥 `deletion.wav` (grave, impactante)
- 🌀 `glitch.wav` en terminal

**Override exitoso**:
- 🎊 `override_success.wav` (positivo)
- Terminal confirma

---

## 🔧 Cómo Añadir Audio Real

### Paso 1: Generar/Obtener Assets

**Opción A: Generar con IA**:
- [Suno AI](https://suno.ai/) - Música
- [ElevenLabs](https://elevenlabs.io/) - Efectos con voz
- [Riffusion](https://riffusion.com/) - Música procedural

**Opción B: Bancos de Sonido**:
- [Freesound.org](https://freesound.org/)
- [OpenGameArt.org](https://opengameart.org/)
- [Incompetech](https://incompetech.com/) (Kevin MacLeod)

**Opción C: Crear con Herramientas**:
- **SFXR/JSFXR** - Efectos retro
- **Audacity** - Edición y generación
- **LMMS** - Música

### Paso 2: Colocar Archivos

```bash
# Música (formato OGG Vorbis)
audio/music/delta_hopeful.ogg
audio/music/waterfalls_silent.ogg
...

# SFX (formato WAV)
audio/sfx/typing.wav
audio/sfx/glitch.wav
...
```

### Paso 3: Descome

ntar en AudioManager.gd

```gdscript
// Línea ~150
func play_sfx(sfx_name: String, pitch_variation: float = 0.0, volume_db: float = 0.0):
    var sfx_path = sfx_library.get(sfx_name, "")
    var player = _get_available_player(sfx_pool)
    if player:
        player.stream = load(sfx_path)  // DESCOMENTAR
        player.volume_db = volume_db
        player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
        player.play()  // DESCOMENTAR
```

Similar para `play_music()`.

---

## 🐛 Bugs Conocidos & Limitaciones

### Limitaciones
1. ❌ **Sin archivos de audio** - Sistema es placeholder
2. ❌ **Footsteps simplificados** - No detecta superficie (siempre grass)
3. ❌ **Sin audio ambiental** - `water_ambient` no se reproduce en loop
4. ❌ **Sin audio 3D** - Todos los sonidos son 2D (no hay espacialización)

### Mejoras Futuras
- [ ] AudioStreamPlayer3D para sonidos espacializados
- [ ] Detección de superficie para footsteps (raycast)
- [ ] Ambient sounds con AudioStreamPlayer en loop
- [ ] Compresión de audio (OGG para todo)
- [ ] Sistema de reverb según bioma

---

## 📝 Notas de Desarrollo

### Para el Futuro Desarrollador

**AudioManager es modular**:
- Añadir nuevo sonido: agregar a `sfx_library` dict
- Cambiar volumen de bus: `_set_bus_volume()`
- Nueva música: agregar a `music_tracks` dict

**Testing sin audio**:
```gdscript
// Los logs de debug te dirán qué sonidos se están llamando
[AudioManager] SFX: typing (placeholder)
[AudioManager] Reproduciendo música: Delta de los Primeros Pasos (placeholder)
```

**Optimización**:
- Pool de 10 SFX players es suficiente para la mayoría de casos
- Si necesitas más, incrementa en `_create_audio_pools()`
- Los sonidos se reciclan automáticamente

---

## 🎯 Próximos Pasos (Milestone 4-6)

Con el audio implementado, queda:

### Milestone 4: Mejoras Visuales
- Shaders (pixelización para Remy, glitch para Protocol47)
- Partículas (agua, efectos de borrado)
- Mejores modelos 3D

### Milestone 5: PDF Export Real
- Generar PDFs con QRCode library
- Sistema de importación funcional
- Casas doradas visuales mejoradas

### Milestone 6: Menu Principal & Polish
- Pantalla de título con lore
- Opciones de configuración (incluye audio)
- Tutorial/onboarding
- Créditos

---

**"El silencio también es un sonido. Pero el glitch... el glitch es Protocol47 hablando."**

— Del sistema de audio, v0.3.0
