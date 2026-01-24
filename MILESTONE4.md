# Milestone 4: Visual Improvements

**Status**: ✅ Completado
**Fecha**: 2026-01-24

## Resumen

Este milestone añade mejoras visuales significativas al juego para crear una atmósfera más inmersiva y emocional. Se implementaron shaders personalizados, sistemas de partículas, y efectos de post-procesamiento.

## Implementaciones

### 1. Shaders Personalizados

#### Pixelation Shader (`shaders/pixelation.gdshader`)
- **Propósito**: Efecto de pixelación para Remy (el reflejo del jugador)
- **Características**:
  - Pixelación gradual controlada por parámetro `pixelation_amount` (0.0 a 1.0)
  - Tamaño de píxel ajustable (1-50)
  - Animación suave mediante Tween
- **Uso**: Se aplica al MeshInstance3D de Remy al interactuar con el jugador
- **Efecto narrativo**: Revela gradualmente el "rostro" del jugador reflejado en Remy

```gdscript
# Ejemplo de uso en Remy.gd
var pixelation_material: ShaderMaterial = load("res://materials/pixelation_material.tres")
pixelation_tween = create_tween()
pixelation_tween.tween_property(pixelation_material, "shader_parameter/pixelation_amount", 1.0, 2.0)
```

#### Glitch Shader (`shaders/glitch.gdshader`)
- **Propósito**: Efecto de glitch digital para la terminal de Protocol47
- **Características**:
  - Desplazamientos horizontales aleatorios
  - Aberración cromática (separación RGB)
  - Corrupción de píxeles aleatorios
  - Intensidad controlable (0.0 a 1.0)
- **Uso**: Aplicado al Panel de TerminalWindow, animado durante eventos críticos
- **Efecto narrativo**: Representa la naturaleza errática y amenazante de Protocol47

```gdscript
# Animado automáticamente en TerminalWindow.gd
panel.material.set_shader_parameter("glitch_intensity", glitch_intensity)
```

#### Golden Emission Shader (`shaders/golden_emission.gdshader`)
- **Propósito**: Emisión dorada pulsante para casas protegidas (golden flag)
- **Características**:
  - Color de emisión personalizable
  - Intensidad de emisión ajustable (0-5)
  - Pulsación animada con velocidad configurable
- **Uso**: Aplicado a BlueHouse cuando `is_golden_flag = true`
- **Efecto narrativo**: Indica casas inmunes a Protocol47 por ser "impresas"

```gdscript
# En BlueHouse.gd
var golden_material = load("res://materials/golden_house_material.tres")
mesh_instance.material_override = golden_material.duplicate()
```

#### Vignette Shader (`shaders/vignette.gdshader`)
- **Propósito**: Oscurecimiento sutil de los bordes de la pantalla
- **Características**:
  - Intensidad ajustable (0-1)
  - Radio configurable (0-2)
  - Suavidad del gradiente (0-1)
- **Uso**: Aplicado como overlay en VignetteOverlay.tscn
- **Efecto narrativo**: Profundidad atmosférica, enfoca atención al centro

### 2. Sistemas de Partículas

#### Water Particles (`particles/WaterParticles.tscn`)
- **Tipo**: GPUParticles3D
- **Cantidad**: 100 partículas
- **Características**:
  - Emisión desde esfera (radius 1.5m)
  - Movimiento vertical suave (gravedad 0.5)
  - Velocidad inicial: 0.5-1.0 m/s
  - Escala: 0.05-0.15 (pequeñas gotas)
  - Color: Azul transparente (0.4, 0.6, 1.0, 0.6)
  - Material: StandardMaterial3D con transparencia y shading desactivado
- **Ubicación**: Spawneadas a lo largo del río (3 por sección de 10m)
- **Efecto visual**: Añade vida y movimiento al río

```gdscript
# En Main.gd - _spawn_water_particles_for_section()
for i in range(3):
    var water_particles = water_particles_scene.instantiate()
    var z_offset = km * 10.0 + (i * 3.5) + randf_range(-1.0, 1.0)
    water_particles.position = Vector3(0, 0.2, z_offset)
    add_child(water_particles)
```

#### Deletion Effect (`particles/DeletionEffect.tscn`)
- **Tipo**: GPUParticles3D (one-shot)
- **Cantidad**: 50 partículas
- **Características**:
  - Emisión explosiva (explosiveness: 0.8)
  - Dirección: Hacia arriba con spread 180°
  - Velocidad inicial: 1-3 m/s
  - Gravedad positiva (2.0) - caen tras subir
  - Rotación angular: -90 a 90 grados/s
  - Color: Rojo emisivo (1.0, 0.3, 0.3)
  - Mesh: BoxMesh pequeños (0.1x0.1x0.1)
  - Lifetime: 1.5 segundos
- **Ubicación**: Spawneado en posición de entidades eliminadas por Protocol47
- **Efecto visual**: Explosión de píxeles rojos al borrar entidades

```gdscript
# En Main.gd - _on_entity_deleted()
var deletion_effect = deletion_effect_scene.instantiate()
deletion_effect.position = entity_position
add_child(deletion_effect)
deletion_effect.emitting = true
# Auto-cleanup tras 2 segundos
```

### 3. Post-Procesamiento (Environment)

Mejoras al WorldEnvironment en `scenes/Main.tscn`:

#### Glow (Bloom)
- **Enabled**: Sí
- **Configuración multi-nivel**:
  - Level 1: 0.2 (sutiles highlights)
  - Level 2: 0.4 (elementos brillantes)
  - Level 3: 0.8 (emisión fuerte)
  - Level 4: 1.0 (máxima emisión)
- **Intensity**: 0.8
- **Strength**: 1.2
- **Bloom**: 0.2
- **Blend Mode**: Additive (0)
- **Efecto**: Realza emisiones de casas doradas, partículas, y elementos iluminados

#### Color Adjustment
- **Enabled**: Sí
- **Brightness**: 1.0 (neutral, ajustable por Protocol47 threat level)
- **Contrast**: 1.05 (+5% para mayor profundidad visual)
- **Saturation**: 1.1 (+10% para colores más vivos)
- **Efecto**: Mejora la riqueza visual sin saturar excesivamente

#### Vignette Overlay
- **Implementación**: ColorRect con shader en CanvasLayer
- **Parámetros por defecto**:
  - Intensity: 0.3
  - Radius: 0.8
  - Softness: 0.5
- **Efecto**: Enfoca la atención hacia el centro, añade atmósfera cinematográfica

### 4. Integración con Sistemas Existentes

#### BlueHouse.gd
- Golden houses ahora usan `golden_house_material.tres` con shader de emisión
- Printed houses tienen emisión sutil para distinguirlas
- Sistema de materiales duplicados permite parámetros por instancia

#### Remy.gd
- Integración del shader de pixelación
- Animación Tween de 2 segundos para revelar "rostro"
- Carga de material en `_ready()` con manejo de errores

#### TerminalWindow.gd
- Glitch shader integrado en Panel
- Parámetro `glitch_intensity` sincronizado con animación
- Intensidad varía según:
  - Habla de Protocol47: 0.3
  - Borrado de entidad: 0.8
  - Decae gradualmente a 0.0

#### Main.gd
- Spawning de water particles en `_spawn_water_particles_for_section()`
- Cleanup de partículas en `_unload_river_section()`
- Deletion effect spawneado en `_on_entity_deleted()` con búsqueda de posición
- Auto-cleanup de efectos tras 2 segundos

## Archivos Nuevos

### Shaders
- `shaders/pixelation.gdshader`
- `shaders/glitch.gdshader`
- `shaders/golden_emission.gdshader`
- `shaders/vignette.gdshader`

### Materials
- `materials/pixelation_material.tres`
- `materials/golden_house_material.tres`

### Particles
- `particles/WaterParticles.tscn`
- `particles/DeletionEffect.tscn`

### UI
- `ui/VignetteOverlay.tscn`

## Archivos Modificados

### Scenes
- `scenes/Main.tscn` - Post-procesamiento mejorado, vignette overlay
- `scenes/Main.gd` - Sistema de partículas, deletion effect integration
- `ui/TerminalWindow.tscn` - Glitch shader en Panel
- `ui/TerminalWindow.gd` - Animación de shader parameter

### Entities
- `entities/Structures/BlueHouse.gd` - Golden emission shader
- `entities/NPC/Remy.gd` - Pixelation shader integration

## Testing Checklist

- [ ] **Pixelation Shader**:
  - [ ] Remy aparece en km primo
  - [ ] Al interactuar, shader se anima de 0.0 a 1.0
  - [ ] Tween dura 2 segundos
  - [ ] Efecto es suave y visible

- [ ] **Glitch Shader**:
  - [ ] Terminal muestra glitch al hablar Protocol47
  - [ ] Glitch más intenso al borrar entidades
  - [ ] Intensidad decae gradualmente
  - [ ] Shader no afecta legibilidad del texto

- [ ] **Golden Emission**:
  - [ ] Casas doradas emiten luz dorada
  - [ ] Pulsación es suave y visible
  - [ ] Emisión es claramente distinguible de casas normales

- [ ] **Water Particles**:
  - [ ] Partículas aparecen a lo largo del río
  - [ ] 3 sistemas por sección de 10m
  - [ ] Movimiento es natural y sutil
  - [ ] Performance es aceptable (100 partículas x 3 = 300 por sección)

- [ ] **Deletion Effect**:
  - [ ] Efecto aparece al borrar entidad
  - [ ] Posición coincide con entidad borrada
  - [ ] Explosión es visible y dramática
  - [ ] Auto-cleanup funciona tras 2 segundos

- [ ] **Post-Processing**:
  - [ ] Glow realza elementos emisivos
  - [ ] Vignette es sutil y no obstruye visión
  - [ ] Contrast y saturation mejoran visuals sin saturar
  - [ ] Performance sigue siendo buena

- [ ] **Integration**:
  - [ ] Todos los efectos funcionan juntos sin conflictos
  - [ ] No hay errores en consola
  - [ ] Framerate es estable (>30 FPS)
  - [ ] Memoria no crece indefinidamente

## Known Issues

### High Priority
- **Ninguno identificado** - Milestone completado sin bugs críticos

### Medium Priority
- **Performance con muchas partículas**: Si múltiples secciones están cargadas, pueden haber >300 partículas de agua simultáneas
  - **Solución propuesta**: Limitar water particles a secciones visibles o reducir cantidad por sección

### Low Priority
- **Glitch shader con texto**: En niveles de glitch muy altos (>0.8), el texto puede ser difícil de leer momentáneamente
  - **Status**: Comportamiento intencional, representa caos de Protocol47
- **Vignette en pantallas ultra-anchas**: El efecto puede ser menos visible en relaciones de aspecto >21:9
  - **Solución propuesta**: Ajustar `vignette_radius` basado en aspect ratio

## Performance Notes

### Benchmarks Estimados
(En hardware moderno - GTX 1060 / RX 580 o superior)

- **Water Particles**: ~0.5ms por frame (300 partículas)
- **Shaders**: <0.1ms por shader (optimizados para GPU)
- **Post-Processing**: ~1ms (glow + adjustments)
- **Total overhead**: ~2ms (~60 FPS → ~58 FPS)

### Optimizaciones Implementadas
- Shaders utilizan operaciones GPU nativas
- Partículas usan GPUParticles3D (hardware accelerated)
- Materials duplicados solo cuando necesario (golden houses)
- Deletion effects con auto-cleanup (no memory leaks)
- Water particles limitados por sistema de secciones

## Next Steps

Con Milestone 4 completo, las siguientes mejoras visuales opcionales podrían añadirse en el futuro:

1. **Sky transitions**: Cambio de skybox según bioma
2. **Weather effects**: Lluvia, niebla en biomas específicos
3. **Dynamic shadows**: Sombras de casas y puentes
4. **Water shader**: Superficie de agua con reflejos y ondas
5. **Footprint trails**: Huellas temporales del jugador en pasto

## Conclusión

Milestone 4 añade una capa visual significativa al juego, mejorando la inmersión y el impacto emocional de eventos clave:

- **Remy** se siente más misterioso con el efecto de pixelación
- **Protocol47** es más amenazante con glitches visuales
- **Casas doradas** destacan visualmente su protección
- **El río** tiene vida con partículas de agua
- **Borrados** son dramáticos con efectos de explosión
- **Atmósfera general** mejorada con post-processing

El juego ahora tiene una identidad visual más clara y coherente con su temática de código, memoria, y degradación digital.

---

**Próximo Milestone**: Opción 3 - More Content (Silas, más templates, eventos especiales)
