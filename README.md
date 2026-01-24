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

---

## 🗺️ Roadmap

### Milestone 2 (Semana 2): Sistema de Cartas
- [ ] UI para mostrar cartas (LetterUI.tscn)
- [ ] Integración completa con PlayerDataManager
- [ ] Animaciones de aparición de cartas
- [ ] Sonidos de escritura

### Milestone 3 (Semana 3): Protocolo 47 UI
- [ ] Terminal window que muestra logs
- [ ] Efectos visuales de glitch al borrar
- [ ] Sonidos de degradación
- [ ] Mecánica de "override" interactiva

### Milestone 4 (Semana 4): NPCs Avanzados
- [ ] Mara (sistema de cartas inter-jugador)
- [ ] Silas (puente hablante funcional)
- [ ] Pool de cartas de otros jugadores (mock data)

### Milestone 5 (Semana 5): Persistencia Ética
- [ ] Sistema de impresión a PDF
- [ ] Generación de QR codes
- [ ] Sistema de importación desde QR
- [ ] Pantalla de consentimiento

### Milestone 6 (Semana 6): Pulido
- [ ] Menú principal con lore
- [ ] Configuración de accesibilidad
- [ ] Auditoría de privacidad
- [ ] Builds para Windows/Linux/Mac

---

## 🏗️ Arquitectura Técnica

### Estructura de Directorios

```
res://
├── _autoload/                 # Singletons (sistemas globales)
│   ├── PlayerDataManager.gd   # Gestión de semillas anónimas
│   ├── RiverGenerator.gd      # Generación procedural
│   └── Protocol47.gd          # Sistema de degradación
├── core/
│   └── systems/
│       └── LetterSystem.gd    # Sistema de cartas
├── entities/
│   ├── Player/
│   │   ├── Player.gd
│   │   └── Player.tscn
│   ├── NPC/
│   │   ├── BaseNPC.gd
│   │   ├── Remy.gd
│   │   └── Remy.tscn
│   └── Structures/
│       ├── BlueHouse.gd
│       ├── BlueHouse.tscn
│       ├── Bridge.gd
│       └── Bridge.tscn
├── scenes/
│   ├── Main.gd
│   └── Main.tscn
├── ui/                        # (Pendiente)
├── project.godot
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

- **WASD** - Moverse
- **Mouse** - Mirar alrededor
- **ESC** - Liberar/capturar cursor
- **Enter** - Guardar juego (debug)
- **F2** - Generar carta manual (debug)
- **Backspace** - Ver logs de Protocol47 (debug)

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
- [ ] Música generativa
- [ ] Shaders para efectos de glitch
- [ ] Testing en diferentes plataformas
- [ ] Traducciones (EN, PT, FR)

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
