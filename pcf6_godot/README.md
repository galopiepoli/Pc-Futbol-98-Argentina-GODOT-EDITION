# PC Fútbol 6 · Apertura 98 en Godot

Modo liga jugable de la edición argentina. La portada usa la imagen del CD con su paleta original. Los 20 clubes y los 462 registros de jugadores salen de `DBDAT/EQ003003.PKF`. La selección de participantes del Apertura está declarada en el importador.

## Abrir el juego

Con Godot 4.7.2, abrí `project.godot` y pulsá **F6** desde `main.tscn` o **F5** desde cualquier escena. También podés ejecutar desde el directorio que contiene `pcf6_godot`:

```sh
godot --path pcf6_godot
```

Elegí un club y armá el once en **Plantel**. En **Comenzar partido… → Opciones de juego** elegís la táctica y uno de los cinco modos del manual: **Resultado**, **Resumen**, **Highlights**, **Visionado** o **Interactivo**. Pulsá **Sacar** para empezar. **Calendario** muestra todos los cruces, y **Posiciones** y **Goleadores** se actualizan al cerrar la fecha. Las partidas se guardan automáticamente y se reanudan desde la portada.

### Temporada 1998/99

- Después de las 19 fechas del Apertura, usá **Comenzar Clausura 1999**. La tabla del nuevo torneo arranca en cero; el plantel, la caja y el dibujo táctico siguen en la misma campaña. El mercado vuelve a abrir.
- En **Posiciones** podés ver cada torneo, la tabla anual y los **Promedios de descenso**. Estos suman puntos y partidos de las temporadas previas de cada club en Primera y los de la campaña actual. Los recién ascendidos sin historial incorporan su promedio al jugar. Si hay igualdad justo en el corte, la interfaz indica que queda un desempate pendiente.
- El **Resumen de temporada** muestra los campeones de cada torneo y el corte de descenso. Las partidas antiguas del Apertura pueden continuarse al Clausura.

### Formación y próximo rival

- En **Plantel → Elegir formación** o **Tácticas**, seleccioná el dibujo por defecto de tu club o una de las 14 variantes de referencia, entre ellas 4-4-2, 4-3-3 y 3-5-2. La formación por defecto de los 20 clubes se leyó del CD; las predefinidas se importan de los datos de referencia de PCF 5/6 en Houdini.
- En la pizarra, elegí **Posiciones defensivas** u **ofensivas** y arrastrá un dorsal. Al seleccionar un jugador se muestra su zona; **Defensa y ataque** muestra las dos posiciones. El once no cambia por elegir otra formación. El dibujo se guarda y afecta el posicionamiento en el partido 3D.
- **Ver contrario** muestra el once previsto del próximo rival y permite superponer ambos dibujos. Esta vista aún no depende de contratar un observador, como en el original.

**Resultado** muestra el marcador, los goles y las tarjetas simuladas; **Resumen** añade faltas y repeticiones reconstruidas de los goles; **Highlights** se centra en tiros destacados y goles. **Visionado** muestra el encuentro completo con ambos equipos a cargo de la computadora; **Interactivo** te deja controlar a tu club. Los otros nueve partidos de la jornada se simulan.

### Partido 3D

| Tecla | Acción |
| --- | --- |
| Flechas / WASD | Mover al jugador marcado en amarillo |
| Mayús | Correr |
| Z | Pasar con la pelota; intentar robarla sin ella |
| X | Cargar y soltar el tiro en la orientación del jugador; pulsar Z durante la carga lo eleva |
| C | Cambiar de jugador cuando no tenés la pelota |
| F1 | Pedir una sustitución para el próximo corte de juego |
| Esc / F4 | Abrir el panel de pausa y estadísticas |
| F5 / F6, F7, F8 | Recorrer cámaras fijas, alternar laterales o pasar a vista libre |
| F9, Insert / Supr | Alternar zoom automático y acercar o alejar la cámara |
| F10 | Alternar entre la cámara del partido y un tramo de la trayectoria original del CD |

Los dos tiempos duran aproximadamente tres minutos en total, más las pausas. En el entretiempo se intercambian los lados, podés ajustar la táctica y hacer sustituciones (hasta tres por partido). Al final, **Registrar resultado y volver** incorpora el marcador y las incidencias registradas a la liga.

### Gestión

- **Caja:** fijá el precio de la entrada, consultá la asistencia estimada y revisá ingresos, gastos y saldo por fecha o temporada. Los aforos vienen del CD. El resto de la economía se expresa en unidades de juego (u.m.).
- **Fichajes:** comprá a otros clubes de Primera A con una oferta al club y al jugador; también podés vender si hay comprador. Los traspasos cambian las plantillas y la caja en el momento. El mercado cierra tras la fecha 15 de cada torneo. Un fichaje queda inicialmente como suplente: podés incorporarlo al once desde **Plantel**.

## Volver a generar los datos locales

Montá tu copia de `PC Futbol 6.0 Argentina.iso`. El importador requiere Python 3, Pillow y una copia local de [Houdini](https://github.com/nuvolacat/Houdini), que solo se usa para leer los formatos durante la preparación. Con las rutas de esta sesión:

```sh
python3 pcf6_godot/tools/prepare_assets.py --cd-root /tmp/pcf6_iso --houdini /tmp/pcf_work/Houdini
godot --headless --path pcf6_godot --editor --import --quit
```

El importador lee `DAT.PKF`, `RECURSOS.PKF`, `DBDAT/EQ003003.PKF`, `IMG.PKF`, `RC_DBASE.PKF`, `INFOFUT/INFOGRAF.PKF` y `SIMULDAT.PKF`. También genera la pizarra desde `CAMPO.BMP`, los botones originales del manager y un tramo de la cámara `3CAMARA.P3D` / `3TARGET.P3D`. Los recursos se guardan en `local_assets/`, fuera del control de versiones.

## Evidencia del simulador en el ISO

| Archivo del CD | Qué confirma |
| --- | --- |
| `INFOFUT/MANCONFI.HTM`, líneas 42–79 y 121–126 | Cinco modos de partido, control directo en Interactivo y aceleración Direct3D opcional: también había renderizado por software. |
| `INFOFUT/MANCOPAR.HTM`, líneas 14–67 y 152–197 | Pantalla previa al saque, controles de cancha y cámaras. |
| `INFOFUT/MANMITFI.HTM` | Pantalla de entretiempo/final, posesión, estadísticas y cambios. |
| `INST_102.NFO` y `SIMULDAT.PKF` | El instalador incluía el paquete del simulador. Contiene, entre otros, `ESTADIO.P3D`, `CESPED.P3D`, `BALON.P3D`, `1CAMARA.P3D`, `1TARGET.P3D` y texturas de césped. |

## Fidelidad y comprobaciones

- Las campañas nuevas usan los cruces y localías de las 38 jornadas de [Argentina 1998/99](https://www.rsssf.org/tablesa/arg99.html), compiladas por Javier Roimiser y Pablo Ciullini para RSSSF. La programación se agrupa por jornada, sin reproducir las fechas de los partidos aplazados. Una partida con un calendario del Apertura generado conserva sus cruces y los invierte para el Clausura.
- Están verificados los modos y los recursos indicados, no la paridad 1:1 del motor. Los modelos y las animaciones `.P3D` todavía no se renderizan; la trayectoria accesible con F10 usa las coordenadas del CD adaptadas a la escala de Godot. Las demás cámaras, las físicas, los uniformes, las incidencias de la simulación y los clips de repetición son recreaciones. Faltan además otras divisiones, cesiones, subastas, renovación y temporadas posteriores.
- El guardado reconstruye las jornadas a partir de la semilla, los onces, las tácticas, los movimientos de gestión y los goles 3D. Usa el mismo conjunto de datos al reanudarlo. Un partido 3D en curso se guarda al registrar el resultado.

```sh
godot --headless --path pcf6_godot --script res://tests/apertura_test.gd
```

La prueba recorre los 380 partidos de una temporada y verifica cruces, clasificación, promedios, mercado y migración de partidas. Recorre los cinco modos; prueba el dibujo táctico, la comparación con el rival, las cámaras, una repetición y el guardado de un partido con sustituciones.
