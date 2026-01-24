# Audio Assets for CODICE AZUL

Esta carpeta contiene todos los assets de audio del juego.

## Estructura

```
audio/
├── music/          # Música ambiental por bioma
└── sfx/            # Efectos de sonido
```

## Archivos Necesarios

### Music (music/)

Música ambiental que cambia según el bioma:

- `delta_hopeful.ogg` - Delta de los Primeros Pasos (esperanzador, piano suave)
- `waterfalls_silent.ogg` - Cataratas del Silencio (silencioso, drones)
- `swamp_regretful.ogg` - Pantano de las Cartas Sin Enviar (melancólico, strings)
- `debug_glitch.ogg` - Isla del Debug (glitch, electrónico)
- `dam_threatening.ogg` - Presa Protocolo 47 (amenazante, sintetizadores)

**Características**:
- Formato: OGG Vorbis
- Loop: Sí (seamless)
- Duración: 2-4 minutos cada track
- BPM: 60-80 (lento, contemplativo)

### SFX (sfx/)

#### UI Sounds
- `typing.wav` - Sonido de tecla individual (para efecto typewriter)
- `letter_open.wav` - Abrir carta
- `letter_close.wav` - Cerrar carta
- `button_click.wav` - Click de botón

#### Protocol47 Sounds
- `glitch.wav` - Efecto de glitch
- `deletion.wav` - Borrado de entidad (grave, impactante)
- `warning.wav` - Advertencia de borrado
- `override_success.wav` - Override exitoso (positivo)
- `override_fail.wav` - Override fallido (negativo)

#### World Sounds
- `footstep_grass.wav` - Paso en pasto
- `footstep_wood.wav` - Paso en madera (puentes)
- `water_ambient.wav` - Sonido ambiente de agua
- `bridge_cross.wav` - Cruzar puente (crujido)
- `door_open.wav` - Abrir puerta de casa

#### NPC Sounds
- `npc_appear.wav` - Aparición de NPC
- `npc_speak.wav` - NPC hablando (tono)

## Generación de Placeholders

### Opción 1: SFXR/JSFXR
Usar [JSFXR](https://sfxr.me/) para generar efectos de sonido retro:
- UI sounds: Preset "Blip/Select"
- Glitch: Preset "Random" con distorsión
- Footsteps: Preset "Hit/Hurt" suave

### Opción 2: Audacity + Generador de Tonos
1. Generar tonos simples
2. Añadir efectos (reverb, delay)
3. Exportar como WAV

### Opción 3: Música Procedural
Usar bibliotecas como:
- **LMMS** (Linux MultiMedia Studio)
- **Bosca Ceoil** (simple, retro)
- **Beepbox** (online, chiptune)

## Licencias

Asegúrate de que todos los assets sean:
- Creados por ti
- De dominio público
- Con licencia Creative Commons (CC0, CC-BY)

**Fuentes recomendadas**:
- Freesound.org
- OpenGameArt.org
- Incompetech (Kevin MacLeod)

## Estado Actual

⚠️ **Placeholder**: El juego actualmente funciona sin archivos de audio reales.
El AudioManager imprime mensajes de debug cuando se llama a funciones de audio.

Para añadir audio real:
1. Coloca los archivos en las carpetas correspondientes
2. Descomenta las líneas en `AudioManager.gd` que cargan streams
3. Los archivos se cargarán automáticamente

## Volumen y Balance

Los volúmenes se gestionan por buses en `default_bus_layout.tres`:
- **Master**: Volumen general
- **Music**: Música ambiental (70% por defecto)
- **SFX**: Efectos de sonido (80% por defecto)
- **UI**: Sonidos de interfaz (60% por defecto)
- **Ambient**: Sonidos ambientales (50% por defecto)
