# AUDITORÍA VISUAL Y HOJA DE RUTA — CODICE AZUL
**Fecha**: Junio 2026 · **Motor**: Godot 4.2 (Forward+) · **Benchmark**: indies modernos (Valheim, Enshrouded, Grounded) como listón de acabado, no de estilo

---

## 1. Diagnóstico visual previo

| Elemento | Estado anterior | Veredicto |
|---|---|---|
| Renderer | Mobile (sin GI, sin niebla volumétrica, sin SSR/SSAO) | Prototipo |
| Suelo | `CSGBox3D` verde plano de 1 km, **sin colisión** | Prototipo (y bug: el jugador solo podía sostenerse sobre puentes) |
| Río | Caja translúcida estática | Prototipo |
| Casas | 2 cubos (uno rotado como "tejado") | Prototipo |
| Puentes | 1 tabla flotante orientada *a lo largo* del río (no lo cruzaba) | Prototipo |
| NPCs | Cápsulas | Prototipo |
| Clima | Generado por `RiverGenerator` pero **nunca renderizado** | Sistema muerto |
| Cielo | ProceduralSky por defecto | Prototipo |
| Postprocesado | Solo glow básico | Insuficiente |

## 2. Transformación realizada en esta pasada ✅

### Render y fotografía
- **Forward+** con fallback Mobile declarado; MSAA 2×, sombras direccionales 4096px con filtrado suave alto.
- **SDFGI** (iluminación global en tiempo real, el terreno contribuye como geometría estática), **SSAO**, **SSR** (reflejos del cielo y las casas sobre el agua), **niebla volumétrica** + niebla de profundidad aérea, **glow HDR** (softlight), **tonemap ACES**, autoexposición (adaptación del ojo).
- **Cielo físico** (`PhysicalSkyMaterial`) con disco solar y dispersión atmosférica.
- **Ciclo día/noche ligado a la hora real del jugador** (`EnvironmentDirector`): arco solar 7:00–20:00 con horas doradas; de noche, luna fría + ventanas cálidas + luciérnagas. *El río vive en tu hora.*
- **Gradación por bioma** con transición suave: sol, niebla volumétrica y niebla de profundidad por cada uno de los 5 biomas (el Delta luminoso, las Cataratas grises, el Pantano verdoso, la Isla del Debug cian, la Presa desaturada).

### Mundo
- **`TerrainSystem`**: valle procedural por chunks (180 m de ancho) con colinas laterales, lecho del río excavado, malla con normales analíticas, **colisión trimesh real** y shader de splat procedural (hierba/tierra/roca por pendiente/orilla húmeda) sin texturas externas.
- **Agua con shader propio**: olas vertex+normal por ruido fbm, color por profundidad analítica del lecho (compatible con SSR al ser opaca), espuma en orillas y crestas, flujo direccional del río.
- **Vegetación instanciada** (MultiMesh, ~500 instancias/chunk): pinos low-poly de 3 copas con tinte por instancia, rocas con escala no uniforme, matas de hierba y juncos en la línea del agua. Mallas compartidas generadas una vez (`MeshFactory`).
- **Clima renderizado por fin** (`WeatherSystem`): lluvia (900 partículas streak), niebla local (`FogVolume`), glitch de pantalla en la Isla del Debug, **luciérnagas nocturnas**. Todo sigue al jugador y transiciona con tweens.

### Entidades
- **Casas azules**: arquitectura modular (cimientos de piedra, muros tintados con el azul procedural, tejado a dos aguas, puerta de madera, 3 ventanas emisivas cálidas, chimenea), luz interior real en casas importantes/preservadas (con fade por distancia), **colisión sólida**, y la puerta siempre mira al río. Las doradas brillan en oro; las impresas emiten su propio azul.
- **Puentes**: ahora **cruzan el río de verdad** (eje X), arqueados con rampas transitables que empalman con las orillas, barandillas y postes; materiales por tipo (madera/piedra/cuerda/**memory** etéreo emisivo); cruzar es ahora un acto deliberado, no un roce accidental.
- **NPCs**: figuras encapuchadas flotantes con cabeza emisiva, aura de partículas y nombre flotante. Remy lleva un farolillo cálido (con luz real); Mara es violeta espectral; Silas es un guardián metálico con visor azul. Animación de flotación desincronizada en `BaseNPC`.
- **Jugador**: head-bob sutil al caminar (con retorno suave al parar).

### UI
- Menú principal con **fondo animado por shader** (corrientes de río abstractas + motas de luz), reemplazando el gradiente estático.
- `GlitchOverlay` compartido: amenaza de Protocol47 + clima glitch se suman en pantalla.

### Validación
- `--headless --import` limpio; `Main.tscn` 900 frames sin errores; `MainMenu.tscn` limpio; TestSuite **7/7**.
- Nota: en headless aparecen 2 avisos `mesh_get_surface_count` del renderer *dummy* (artefacto conocido con mallas primitivas creadas por código; no ocurre con GPU real).

## 3. Hoja de ruta visual priorizada

### P0 — Días (máximo impacto/coste)
- [ ] **Captura real en GPU**: ajustar exposición/glow tras la primera ejecución con pantalla (los valores están calibrados a ciegas en headless).
- [ ] Barra de amenaza fina en el HUD (la presión de Protocol47 sigue siendo invisible hasta el primer borrado).
- [ ] Preset de calidad en Settings (SDFGI/SSR/volumétrica on-off) para hardware modesto.

### P1 — Semanas
- [ ] **Kit modular de casas** (~10 mallas low-poly con trim sheet): la arquitectura procedural actual es digna, pero un kit artístico la haría memorable.
- [ ] Animación esqueletal simple para NPCs (idle de tela, giro de cabeza hacia el jugador).
- [ ] Sonido ambiente real por bioma + lluvia audible (los 21 audios siguen siendo placeholders silenciosos).
- [ ] Hierba con shader de viento (sway por vértice, ya hay base en MultiMesh).
- [ ] Decales de musgo/humedad en puentes de piedra; cuerdas combadas en puentes de cuerda.

### P2 — Visión 2.0
- [ ] Estaciones ligadas al calendario real (el valle nieva en diciembre).
- [ ] Reflejos planares dedicados para el río en "calidad alta".
- [ ] La Presa Protocolo 47 (km 470) como set-piece monumental con su propia iluminación.
- [ ] Cinemática de cámara al recibir cartas (dolly lento hacia la casa).

## 4. Reglas de oro adoptadas
1. **Nada de texturas externas sin licencia clara**: todo el detalle actual es procedural (ruido en shader, tinte por instancia). Cuando entren assets, que sea un kit coherente, no un collage.
2. **El glow es sal, no sopa**: umbral HDR 1.1 — solo emiten las ventanas, los NPCs, los puentes memory y las luciérnagas.
3. **Toda geometría nueva nace con colisión o se declara decorativa.**
4. **Los sistemas visuales se validan headless antes de commit** (`--headless --import` + escena 900 frames).
