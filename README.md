<div align="center">

<img src="assets/screenshots/pr_03_city.jpg" alt="Puerto Rojo banner" width="100%"/>

# PUERTO ROJO

**Juego 3D de acción en mundo abierto (estilo sandbox urbano), hecho en Godot 4.4.**  
Conduce, pelea, completa misiones y sobrevive a la policía en una ciudad nocturna de neón.

<p>
  <img alt="Version" src="https://img.shields.io/badge/versión-1.2.0-ff3b4f?style=for-the-badge"/>
  <img alt="Godot" src="https://img.shields.io/badge/Godot-4.4-478cbf?style=for-the-badge&logo=godotengine&logoColor=white"/>
  <img alt="Plataformas" src="https://img.shields.io/badge/plataformas-Windows%20%7C%20Linux%20%7C%20Android-22c55e?style=for-the-badge"/>
  <img alt="Idioma" src="https://img.shields.io/badge/idioma-Español-f59e0b?style=for-the-badge"/>
</p>

<p>
  <a href="#-jugar-rápido"><b>Jugar rápido</b></a> ·
  <a href="#-modos-de-juego"><b>Modos</b></a> ·
  <a href="#-controles"><b>Controles</b></a> ·
  <a href="#-capturas"><b>Capturas</b></a> ·
  <a href="#-android-gama-mediaalta"><b>Android</b></a>
</p>

</div>

---

## 🎮 Qué es Puerto Rojo

**Puerto Rojo** es un juego de acción 3D en una ciudad nocturna generada por código:
- 🚗 Maneja autos
- 🔫 Usa armas (pistola, subfusil, escopeta, lanzacohetes)
- 🚓 Sube tu nivel de búsqueda y enfréntate a la policía
- 🎯 Completa misiones de historia o juega libre

> Todo el contenido visual principal es **procedural** (ciudad, vehículos, personajes, efectos y sonidos), sin assets externos pesados.

## ✨ Novedades (v1.2.0)

- ✅ Corregido bug donde podías morir en la pantalla de inicio si esperabas mucho.
- ✅ Nuevo **Modo Historia** con 5 misiones encadenadas.
- ✅ Nuevo **Modo Libre** para spawnear coches, armas y enemigos.
- ✅ Mejoras de jugabilidad y estabilidad.
- ✅ Capturas reales del juego y README más simple.
- ✅ Exportación multiplataforma (Windows/Linux/Android).

## 🕹️ Modos de juego

### 📖 Modo Historia (5 misiones)
1. **Contacto**: consigue un coche y recorre la ciudad.
2. **Primer golpe**: elimina al primer teniente.
3. **Armamento**: consigue el lanzacohetes.
4. **Guerra de bandas**: elimina a los tenientes restantes.
5. **Extracción**: llega al helipuerto y escapa.

### 🧨 Modo Libre
Haz lo que quieras en la ciudad:
- Spawnea vehículos y armas
- Genera enemigos o policía
- Limpia la búsqueda
- Cura vida/chaleco y recarga munición

## ⌨️ Controles

| Acción | Tecla |
|---|---|
| Moverse | `W A S D` |
| Correr | `Shift` |
| Saltar | `Espacio` |
| Apuntar / Disparar | Mouse derecho / izquierdo |
| Recargar | `R` |
| Cambiar arma | `1 2 3 4` |
| Entrar / salir del coche | `F` |
| Luces del coche | `H` |
| Pausa | `Esc` |

### Controles extra del Modo Libre
| Acción | Tecla |
|---|---|
| Spawnear coche | `C` |
| Spawnear arma/recogible | `V` |
| Spawnear enemigo | `B` |
| Spawnear policía | `N` |
| Limpiar búsqueda | `G` |
| Curar + munición | `T` |

## 🚀 Jugar rápido

### Windows (lo más fácil)
1. Descarga este repo (botón verde **Code > Download ZIP**).
2. Abre la carpeta `builds`.
3. Doble clic en `PuertoRojo.exe` (o usa `jugar_windows.bat`).

> No necesitas instalar Godot para jugar la versión de Windows.

### Linux
```bash
./Godot_v4.4.1-stable_linux.x86_64 --path .
```
O usa el script:
```bash
./jugar.sh
```

## 📱 Android (gama media/alta y también gama media/baja)

- ✅ APK listo: `builds/PuertoRojo.apk` (ARM64, firmado, Android 8+ / minSdk 24).
- **Controles táctiles reales (2 joysticks):** joystick izquierdo para moverte/manejar y joystick derecho para mirar/apuntar. Botones: disparar, apuntar, saltar/freno, entrar/salir del auto, recargar, correr, cambiar arma y pausa.
- **Optimizado para celular:** sin niebla volumétrica/SSAO/SSR en móvil, menos lluvia, menos NPCs/autos/luces, resolución interna reducida y 45 FPS máx para que corra más fluido.
- Al abrir el juego detecta si hay una versión nueva y muestra un aviso para descargar la actualización.

**Instalar / actualizar:** descarga el APK nuevo, ábrelo e instálalo encima de la anterior (activa “Instalar apps desconocidas” si te lo pide).

**Regenerar APK (en PC con Godot 4.4):**
```bash
./Godot_v4.4.1-stable_linux.x86_64 --headless --path . --export-release "Android" builds/PuertoRojo.apk
```

## 📸 Capturas

<div align="center">
  <img src="assets/screenshots/pr_01_title.jpg" alt="Menú" width="49%"/>
  <img src="assets/screenshots/pr_03_city.jpg" alt="Ciudad" width="49%"/>
  <img src="assets/screenshots/pr_06_car.jpg" alt="Conducción" width="49%"/>
  <img src="assets/screenshots/pr_08_aim_fire.jpg" alt="Combate" width="49%"/>
  <img src="assets/screenshots/pr_05_explosion.jpg" alt="Explosión" width="49%"/>
  <img src="assets/screenshots/pr_10_win.jpg" alt="Victoria" width="49%"/>
</div>

## 🛠️ Hecho con

- [Godot Engine 4.4](https://godotengine.org/) (GDScript)
- Modelos/ciudad/efectos/sonidos generados por código

## 📁 Estructura del proyecto

```text
PuertoRojo/
├── main.tscn / project.godot
├── scripts/        # lógica del juego (jugador, IA, ciudad, HUD, modos)
├── shaders/        # cielo, edificios, suelo, postproceso
├── assets/         # audio, fuentes y capturas
├── builds/         # ejecutables exportados
└── docs/           # notas técnicas
```

## ⚠️ Nota

Proyecto independiente creado para aprendizaje/demostración. No está afiliado a Rockstar Games ni a GTA.

---
<div align="center">
Hecho con ❤️ en Godot · <b>Puerto Rojo</b>
</div>
