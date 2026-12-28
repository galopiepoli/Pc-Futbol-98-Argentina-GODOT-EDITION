# PC Fútbol 6: Apertura 98 en Godot

Recreación independiente y jugable del modo liga de **PC Fútbol 6 – Apertura 98/99**, edición argentina de Dinamic Multimedia. El proyecto recupera los planteles, los dibujos tácticos y parte de los gráficos del CD, y reconstruye en Godot la experiencia de dirigir un club en el Apertura 1998 y el Clausura 1999.

Es un proyecto de preservación y desarrollo en curso. El objetivo es acercarse al original allí donde se pueda verificar su comportamiento. Hoy se pueden completar los dos torneos de Primera A de la temporada 1998/99, pero el motor de partido y varios sistemas de gestión todavía no son equivalentes 1:1.

## Qué se puede jugar hoy

- **Temporada 1998/99:** elegí entre 20 clubes y 462 registros de jugadores importados del CD. Disputá 19 fechas del Apertura y, con el mismo plantel y presupuesto, las 19 del Clausura. Consultá las tablas de cada torneo, la anual y los promedios de descenso.
- **Plantel y tácticas:** armá el once, usá el dibujo original de tu club o elegí uno de los 14 esquemas de referencia. En la pizarra podés mover a cada jugador por separado en ataque y defensa. **Ver contrario** muestra el once previsto del próximo rival y permite superponer los dos dibujos.
- **Cinco modos de partido:** **Resultado**, **Resumen** y **Highlights** simulan el encuentro y muestran distintos niveles de detalle. En **Visionado** ves un partido 3D controlado por la computadora; en **Interactivo** manejás a tu equipo. Si disputás tu encuentro en 3D, los otros nueve cruces de la fecha se simulan.
- **Gestión del club:** fijá el precio de las entradas, revisá el saldo y los movimientos de caja, y comprá o vendé jugadores entre los clubes de Primera. Los traspasos actualizan los planteles y la caja.
- **Guardado automático:** continuá desde la portada. Los partidos en 3D se guardan cuando registrás el resultado al final del encuentro.

## Cómo se hizo

1. **Se revisó la edición argentina del CD.** El manual HTML de `INFOFUT/` sirvió para comprobar qué pantallas, reglas y modos existían. Por ejemplo, `MANCONFI.HTM` describe los cinco modos y el soporte Direct3D opcional. `INST_102.NFO` lista `SIMULDAT.PKF`, que incluye modelos, cámaras y texturas del simulador.
2. **Se creó un importador en Python.** Usa los lectores de [Houdini](https://github.com/nuvolacat/Houdini) para interpretar contenedores y datos de PC Fútbol, y Pillow para convertir gráficos usando las paletas correspondientes. Lee planteles y dibujos de club de `DBDAT/EQ003003.PKF`, y prepara localmente la portada, la pizarra, botones, iconos y texturas. También extrae un tramo de una trayectoria de cámara del CD. Houdini se necesita al preparar los datos, no al jugar.
3. **Se implementó la campaña en GDScript.** Las pantallas, la lógica de la liga, la gestión y el partido 3D se ejecutan en Godot. La simulación por resultado se puede reproducir desde una semilla y el historial de decisiones; los partidos jugados en cancha registran sus goles y sustituciones para reconstruir la campaña al cargarla.
4. **Se reconstruyó el fixture histórico.** Los cruces, las localías y el historial para calcular promedios se tomaron de la [temporada argentina 1998/99 documentada por RSSSF](https://www.rsssf.org/tablesa/arg99.html). Los partidos están agrupados por jornada, sin reproducir el día exacto de los aplazados. Los resultados de 1998/99 surgen de la campaña que juegues.

## En qué se parece al original y en qué se diferencia

| Aspecto | Qué se conserva o recrea | Qué difiere o falta |
| --- | --- | --- |
| **Clubes y competiciones** | Los 20 clubes y planteles de la edición, ambos torneos de Primera A y los promedios. | No hay temporadas posteriores ni otras divisiones jugables. Si hay empate en el corte de descenso, se señala el desempate pendiente. |
| **Presentación** | La portada y recursos del CD como la pizarra, botones, iconos y césped. | La interfaz general está reconstruida en Godot; no todas las pantallas reproducen la disposición original. |
| **Tácticas** | Separación entre defensa y ataque, selección de formaciones y comparación con el próximo rival. | La asignación a puestos y el comportamiento en cancha son propios de la recreación. **Ver contrario** está disponible sin contratar a un observador. |
| **Partidos** | Los cinco modos documentados, el juego interactivo, el visionado, el entretiempo, el cambio de cámara y hasta tres sustituciones por partido. | La física, la inteligencia de los equipos, las incidencias simuladas y las repeticiones se reconstruyeron. Los modelos, uniformes y animaciones del partido no reproducen todavía los del CD. |
| **Cámaras** | **F10** reproduce un tramo de una trayectoria del CD, adaptada a las coordenadas de Godot. | Las cámaras habituales del partido y su comportamiento se implementaron de nuevo. |
| **Economía y mercado** | Caja, precio de entradas, asistencia estimada y compra y venta de jugadores. Los aforos se importan. | Las fórmulas económicas son propias y se expresan en unidades de juego. No hay todavía cesiones, subastas ni renovación de contratos. |

El [documento técnico del proyecto](pcf6_godot/README.md) reúne los controles, los archivos del CD consultados y más detalles sobre la fidelidad.

## Instalación y primer partido

**Requisitos:** Godot **4.7.2** (renderizador Compatibility), Python 3, Pillow, una copia local de Houdini y acceso a tu copia del CD o ISO de la edición argentina. El entorno utilizado para el desarrollo y las pruebas fue macOS.

1. Descargá este repositorio y montá tu copia del CD o del ISO **PC Futbol 6.0 Argentina**. La ruta que vas a pasar al importador es la carpeta montada que contiene `DAT.PKF`, `DBDAT/` e `INFOFUT/`, no la ruta del archivo `.iso`.
2. Desde la raíz del repositorio, prepará el importador. En macOS o Linux:

   ```sh
   python3 -m venv ../pcf6-venv
   ../pcf6-venv/bin/python -m pip install Pillow
   git clone https://github.com/nuvolacat/Houdini.git ../Houdini
   ../pcf6-venv/bin/python pcf6_godot/tools/prepare_assets.py \
     --cd-root "/ruta/al/CD-montado" \
     --houdini "../Houdini"
   ```

   Si ya tenés Houdini, usá la ruta a la raíz de esa copia. En Windows, ejecutá el importador con el Python de tu entorno (por ejemplo, `..\pcf6-venv\Scripts\python.exe`) y pasá la letra de la unidad montada como `--cd-root`.

3. Abrí [`pcf6_godot/project.godot`](pcf6_godot/project.godot) en Godot, esperá la importación y pulsá **F5**. Si tenés el comando `godot` en el `PATH`, también podés usar:

   ```sh
   godot --headless --path pcf6_godot --editor --import --quit
   godot --path pcf6_godot
   ```

4. Elegí un club y pulsá **Empezar Apertura**. En **Plantel → Elegir formación** configurás el dibujo. Para jugar, entrá en **Comenzar partido… → Opciones de juego**, elegí el modo y pulsá **Sacar**. Tras la fecha 19, elegí **Comenzar Clausura 1999** en el centro de partidos.

**Controles rápidos:** flechas o **WASD** para moverte, **Mayús** para correr, **Z** para pasar o intentar robar, **X** para cargar y soltar el tiro, **C** para cambiar de jugador y **Esc** para pausar. Consultá el [listado completo de teclas](pcf6_godot/README.md#partido-3d).

## Estructura y pruebas

| Ruta | Contenido |
| --- | --- |
| [`pcf6_godot/main.gd`](pcf6_godot/main.gd) | Portada, pantallas de gestión y flujo de partido. |
| [`pcf6_godot/liga.gd`](pcf6_godot/liga.gd), [`fixture_98.gd`](pcf6_godot/fixture_98.gd) y [`gestion.gd`](pcf6_godot/gestion.gd) | Campaña, calendario histórico, guardado, caja y fichajes. |
| [`pcf6_godot/formaciones.gd`](pcf6_godot/formaciones.gd) y [`pizarra.gd`](pcf6_godot/pizarra.gd) | Dibujos tácticos, posiciones y edición en cancha. |
| [`pcf6_godot/partido_3d.gd`](pcf6_godot/partido_3d.gd) y [`parte_partido.gd`](pcf6_godot/parte_partido.gd) | Partido interactivo, visionado e informes de partido. |
| [`pcf6_godot/tools/prepare_assets.py`](pcf6_godot/tools/prepare_assets.py) | Importación de datos y gráficos desde la copia local del CD. |

Con los recursos ya preparados, la suite de pruebas se ejecuta desde la raíz:

```sh
godot --headless --path pcf6_godot --script res://tests/apertura_test.gd
```

La suite recorre los 380 partidos de la temporada y comprueba la transición al Clausura, la tabla anual, los promedios, la caja, los traspasos, las formaciones, los modos de partido y la compatibilidad de guardado.

## Cómo contribuir

Las comparaciones más útiles con el original indican la edición, la pantalla o el modo, los pasos para reproducir la diferencia y qué comportamiento se esperaba. Si el manual del CD lo describe, incluí el nombre del archivo y la sección. Las áreas donde más falta avanzar son los modelos y animaciones del simulador, la fidelidad de las pantallas y la gestión de temporadas y contratos.

## Créditos y archivos del CD

- **Dinamic Multimedia**, por el juego original, su manual y sus recursos.
- **[Houdini](https://github.com/nuvolacat/Houdini)**, por la documentación de formatos, los lectores utilizados por el importador y las formaciones de referencia de PC Fútbol 5/6.
- **Javier Roimiser y Pablo Ciullini**, por la recopilación de la [temporada argentina 1998/99 para RSSSF](https://www.rsssf.org/tablesa/arg99.html).

Proyecto independiente, sin afiliación oficial con Dinamic Multimedia. Para una publicación del proyecto, excluí el ISO, los ejecutables originales y los archivos generados en `pcf6_godot/local_assets/`. Cada persona prepara esos recursos desde su propia copia del CD.
