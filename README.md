# PUERTO ROJO

Juego de acción 3D en una ciudad nocturna, con coches, armas, bandas y policía.
Está hecho con **Godot 4.4** y todo su contenido es **100 % procedural**: la ciudad,
los vehículos, los personajes, las armas, los efectos, los sonidos y los shaders se
generan por código. No usa modelos, texturas ni audio externos.

> Inspirado en el estilo de los sandbox urbanos de mundo abierto, con identidad
> propia: Puerto Rojo, una ciudad portuaria bajo la lluvia y el neón.

**Versión 1.0.0** (ver el archivo [`VERSION`](VERSION))

---

## Para Windows

El repositorio incluye la versión compilada para Windows en `builds\`:
`PuertoRojo.exe` y `PuertoRojo.pck`. Basta con ejecutar **`jugar_windows.bat`**
en la raíz del repositorio; no hace falta instalar Godot.

---

## Requisitos

- **Godot 4.4.1 o superior** (versión estándar, *no* la de .NET).
  Descarga: <https://godotengine.org/download>
- Windows, Linux o macOS.
- GPU compatible con **Vulkan / Forward+** (recomendado). Con gráficas antiguas
  puede funcionar el renderizador de compatibilidad, pero se pierden algunos efectos.
- Unos 5 MB de disco.

No hace falta exportar el proyecto: se ejecuta directamente desde el código.

### Exportar el .exe de Windows (opcional)

El proyecto incluye `export_presets.cfg` con la preseta **Windows Desktop**.
Para generar el ejecutable:

1. Instala las plantillas de exportación de Godot 4.4.1 (descarga el `.tpz`
   de <https://github.com/godotengine/godot-builds/releases> y extráyelo en
   `~/.local/share/godot/export_templates/4.4.1.stable/`).
2. Ejecuta:

```bash
/tmp/opencode/Godot_v4.4.1-stable_linux.x86_64 --headless --path /home/hans/PuertoRojo --export-release "Windows Desktop" /home/hans/PuertoRojo/builds/PuertoRojo.exe
```

---

## Cómo ejecutar

### Linux / macOS

```bash
cd PuertoRojo
chmod +x jugar.sh
./jugar.sh
```

También puedes lanzarlo directamente si Godot está en el `PATH`:

```bash
godot --path PuertoRojo
```

Si tu binario está en otro sitio:

```bash
GODOT_BIN=/ruta/a/Godot_v4.4.1-stable_linux.x86_64 ./jugar.sh
```

### Windows

Doble clic en **`jugar.bat`**. Si Godot no está en el `PATH`, copia
`Godot_v4.4.1-stable_win64.exe` junto a `jugar.bat` o define la variable
`GODOT_BIN` con la ruta del ejecutable.

También puedes abrir el proyecto desde el gestor de proyectos de Godot
seleccionando `project.godot`, o con:

```bash
godot --path PuertoRojo --editor
```

### Si el juego se abre muy grande o muy pequeño

```bash
godot --path PuertoRojo --resolution 1280x720
```

### Primera ejecución con otra versión de Godot

El ZIP incluye la caché de importación para que el juego arranque directamente.
Si usas una versión distinta de Godot o la caché no es válida, importa los
recursos una vez y vuelve a ejecutar:

```bash
godot --headless --import --path PuertoRojo
godot --path PuertoRojo
```

---

## Controles

| Tecla / botón | Acción |
|---|---|
| `W A S D` / flechas | Moverse a pie y conducir |
| Ratón | Mirar y apuntar |
| Clic izquierdo | Disparar |
| Clic derecho | Apuntar con precisión (mira) |
| `Espacio` | Saltar a pie / freno de mano en el coche |
| `F` | Entrar o salir del vehículo |
| `R` | Recargar |
| `1` `2` `3` `4` | Pistola, subfusil, escopeta, lanzacohetes |
| `H` | Luces del coche |
| `Esc` | Pausa |
| `Enter` | Empezar / reiniciar |
| `Q` | Salir desde los menús |

---

## Objetivo

1. Elimina a los **tres tenientes** de la banda. Aparecen marcados en el minimapa
   y en el panel de objetivo.
2. Al caer el último, se desbloquea el **helipuerto** y la extracción en helicóptero.
3. Llega a la zona marcada, sube al helipuerto y escapa para completar la misión.

Si te matan, la partida termina y puedes reiniciar con `Enter`.

---

## Sistemas del juego

- **Ciudad procedural**: manzanas, calles, aceras, edificios con ventanas
  iluminadas, neones, farolas, lluvia, niebla volumetrica y relámpagos.
- **Conducción arcade**: coches con suspensión, tracción, freno de mano, derrapes,
  humo, daños y explosiones. Luces y faros con conos reales.
- **Cuatro armas** con cadencia, dispersión, retroceso, recarga y munición propias.
  El lanzacohetes dispara un proyectil con explosión radial.
- **Combate**: enemigos con IA de patrulla, alerta, persecución y disparo en ráfagas;
  los peatones entran en pánico con los tiroteos.
- **Sistema de búsqueda policial** de 5 estrellas: los delitos suben el nivel,
  aparecen agentes y coches patrulla, y el nivel baja si dejas de delinquir.
- **Recogibles** de salud, chaleco y munición repartidos por la ciudad.
- **HUD completo**: salud, chaleco, arma y munición, estrellas de búsqueda,
  minimapa, velocímetro, avisos, objetivo y pantallas de título, pausa y final.
- **Audio sintetizado**: disparos, motor, derrapes, lluvia, sirenas, helicóptero,
  explosiones y música, generados con `tools/gen_audio.py`.

---

## Consejos

- Usa las esquinas y los coches como cobertura: los tenientes disparan en ráfagas.
- La escopeta es devastadora a corta distancia; el subfusil, más preciso a media.
- El lanzacohetes tiene una sola bala por cargador y recarga lenta: úsalo contra
  grupos o para escapar de un cerco.
- Atropellar o disparar en público sube el nivel de búsqueda. Si te persiguen,
  corre, cambia de calle y espera a que baje.
- Los recogibles reaparecen con el tiempo. Los azules son chaleco, los verdes salud
  y los amarillos munición.

---

## Estructura del proyecto

```
PuertoRojo/
├── project.godot          Configuración del proyecto
├── main.tscn              Escena principal
├── jugar.sh / jugar.bat   Lanzadores
├── scripts/
│   ├── main.gd            Mundo, misión, policía, ambiente y flujo de juego
│   ├── player.gd          Jugador, cámara, armas y vehículos
│   ├── vehicle.gd         Física y presentación de los coches
│   ├── enemy.gd           IA de bandas, tenientes y policía
│   ├── ped.gd             Peatones
│   ├── pickup.gd          Recogibles
│   ├── projectile.gd      Cohete
│   ├── explosion.gd       Explosión y daño radial
│   ├── city_builder.gd    Generación de la ciudad
│   ├── lib.gd             Materiales, geometría y personajes procedurales
│   ├── hud.gd             Interfaz completa
│   ├── minimap.gd         Minimapa dibujado a mano
│   ├── crosshair.gd       Mira dinámica
│   └── sfx.gd             Carga y reproducción de audio
├── shaders/               Cielo, suelo, edificios, postproceso y daño
├── ui/                    Fuentes Rajdhani y Bebas Neue (+ licencia OFL)
├── audio/                 Efectos y música sintetizados (WAV)
└── tools/gen_audio.py     Generador de todo el audio
```

---

## Notas técnicas

- Renderizador **Forward+**, con glow, SSAO, SSR, niebla volumétrica, sombras
  suavizadas y un shader de postproceso (viñeta, aberración y grano).
- Física con capas separadas para mundo, jugador, personajes, vehículos,
  recogibles, proyectiles y efectos.
- Los controles se registran en tiempo de ejecución en `main.gd`, así que el
  proyecto funciona sin depender de un mapa de entrada preconfigurado.
- Todo el audio se genera con Python y se reproduce con `AudioStreamWAV`.
- Si necesitas más rendimiento, baja la resolución con `--resolution` o reduce
  `msaa_3d` en `project.godot`.

---

## Créditos

- Motor: **Godot Engine 4.4.1** (MIT).
- Tipografías: **Rajdhani** (Indian Type Foundry) y **Bebas Neue**
  (Ryoichi Tsunekawa), ambas bajo SIL Open Font License. El texto de la licencia
  está en `ui/OFL.txt`.
- Código, ciudad, modelos, efectos, shaders y audio: creados para este proyecto.

Puedes usar, modificar y ampliar el proyecto libremente.
