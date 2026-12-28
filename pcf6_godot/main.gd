extends Control

const Liga = preload("res://liga.gd")
const GraficoGoles = preload("res://grafico_goles.gd")
const Partido3D = preload("res://partido_3d.gd")
const PartePartido = preload("res://parte_partido.gd")
const Repeticion = preload("res://repeticion.gd")
const Pizarra = preload("res://pizarra.gd")
const SAVE := "user://apertura98.json"
const FONDO := Color("0b1320")
const PANEL := Color("142233")
const PANEL_ALT := Color("1b2d42")
const BORDE := Color("3b5876")
const TEXTO := Color("e6edf6")
const TENUE := Color("aac0d8")
const CIAN := Color("78e0fb")
const AMARILLO := Color("f7d367")
const POSICIONES := ["—", "ARQ", "LD", "LI", "LIB", "CI", "CD", "MD", "ID", "DC",
	"MCO", "MI", "ED", "MP", "EI", "MCD", "MPD", "MPI", "II"]

var liga := Liga.new()
var root: VBoxContainer
var aviso: Label
var jugar_button: Button
var partido_3d: Node3D
var lineup_count: Label
var tab := 0
var fecha_vista := -1
var aviso_texto := ""
var nuevos: ConfirmationDialog
var ruta_partida := SAVE
var confirmacion_inicio: ConfirmationDialog
var club_pendiente := 0
var comparados: Array = []
var fecha_caja := -1
var modo_mercado := 0
var mercado_club := 0
var operacion: Dictionary = {}
var modo_partido := PartePartido.RESULTADO
var vista_tabla := 0


func _ready() -> void:
	get_window().min_size = Vector2i(860, 580)
	theme = _tema()
	nuevos = ConfirmationDialog.new()
	nuevos.title = "Nueva liga"
	nuevos.dialog_text = "¿Volver a la selección de club?"
	nuevos.ok_button_text = "Elegir otro club"
	nuevos.cancel_button_text = "Cancelar"
	nuevos.confirmed.connect(_portada)
	add_child(nuevos)
	confirmacion_inicio = ConfirmationDialog.new()
	confirmacion_inicio.title = "Empezar Apertura"
	confirmacion_inicio.dialog_text = "Ya hay una partida guardada. ¿Querés reemplazarla?"
	confirmacion_inicio.ok_button_text = "Reemplazar partida"
	confirmacion_inicio.cancel_button_text = "Cancelar"
	confirmacion_inicio.confirmed.connect(func() -> void: _iniciar(club_pendiente))
	add_child(confirmacion_inicio)
	if liga.cargar_clubes():
		_portada()
	else:
		_base()
		_titulo(root, "No se encontraron los datos locales", 30)
		_texto(root, "Ejecutá tools/prepare_assets.py según el README y volvé a abrir el proyecto.", 16, TENUE)


func _tema() -> Theme:
	var t := Theme.new()
	t.default_font_size = 15
	t.set_color("font_color", "Label", TEXTO)
	for tipo in ["Button", "OptionButton", "CheckButton"]:
		t.set_color("font_color", tipo, TEXTO)
		t.set_color("font_hover_color", tipo, CIAN)
		t.set_color("font_pressed_color", tipo, AMARILLO)
		t.set_color("font_focus_color", tipo, CIAN)
		t.set_color("font_disabled_color", tipo, Color("7f94ab"))
		t.set_stylebox("normal", tipo, _estilo(PANEL_ALT, BORDE, 10, 5))
		t.set_stylebox("hover", tipo, _estilo(Color("243d55"), CIAN, 10, 5))
		t.set_stylebox("pressed", tipo, _estilo(Color("23354a"), AMARILLO, 10, 5))
		t.set_stylebox("disabled", tipo, _estilo(PANEL, Color("263f56"), 10, 5))
		t.set_stylebox("focus", tipo, _estilo(Color.TRANSPARENT, CIAN, 10, 5))
	t.set_stylebox("panel", "PopupMenu", _estilo(PANEL, BORDE, 6, 6))
	t.set_constant("v_separation", "PopupMenu", 7)
	return t


func _estilo(color: Color, borde: Color, x: int = 0, y: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = borde
	s.set_border_width_all(1)
	s.content_margin_left = x
	s.content_margin_right = x
	s.content_margin_top = y
	s.content_margin_bottom = y
	return s


func _base() -> void:
	for hijo: Node in get_children():
		if hijo != nuevos and hijo != confirmacion_inicio:
			remove_child(hijo)
			hijo.queue_free()
	aviso = null
	jugar_button = null
	lineup_count = null
	var bg := ColorRect.new()
	bg.color = FONDO
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margen := MarginContainer.new()
	add_child(margen)
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for direccion in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + direccion, 20)
	root = _vertical(margen, 12)


func _portada() -> void:
	aviso_texto = ""
	_base()
	var cab := _horizontal(root, 16)
	_titulo(cab, "PC FÚTBOL 6", 34).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texto(cab, "ARGENTINA   /   APERTURA 98", 16, AMARILLO)
	var area := _horizontal(root, 16)
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var arte := _panel(area, 12)
	arte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arte.custom_minimum_size.x = 385
	var arte_col := _vertical(arte, 10)
	_texto(arte_col, "EDICIÓN ARGENTINA   /   PANTALLA ORIGINAL", 13, CIAN)
	var imagen := TextureRect.new()
	imagen.texture = _textura("res://local_assets/menu.png")
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	imagen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arte_col.add_child(imagen)
	var selec := _panel(area, 18)
	selec.custom_minimum_size.x = 360
	var form := _vertical(selec, 13)
	_texto(form, "MODO LIGA", 13, CIAN)
	_titulo(form, "Elegí tu club", 29)
	_multilinea(form, "20 equipos · 19 fechas\nArmá el once, elegí la táctica y disputá el torneo.", TENUE)
	var clubes := OptionButton.new()
	form.add_child(clubes)
	for id: int in liga.clubes:
		clubes.add_item(liga.nombre(id), id)
	clubes.select(0)
	var inf := _vertical(_panel(form, 9, true), 5)
	var club_nombre := _titulo(inf, "", 21)
	var club_estadio := _multilinea(inf, "", TENUE)
	var club_plantel := _texto(inf, "", 14, TENUE)
	var actualizar := func(index: int) -> void:
		var club: Dictionary = liga.clubes[clubes.get_item_id(index)]
		club_nombre.text = club.nombre
		club_estadio.text = club.estadio
		club_plantel.text = "%d jugadores en el plantel" % club.jugadores.size()
	clubes.item_selected.connect(actualizar)
	actualizar.call(0)
	_boton(form, "Empezar Apertura", func() -> void:
		club_pendiente = clubes.get_selected_id()
		if FileAccess.file_exists(ruta_partida):
			confirmacion_inicio.popup_centered()
		else:
			_iniciar(club_pendiente), true)
	var continuar := _boton(form, "Cargar partida", _cargar)
	continuar.disabled = not FileAccess.file_exists(ruta_partida)
	aviso = _multilinea(form, "", AMARILLO)
	_texto(root, "PROTOTIPO GODOT   /   PLANTELES DEL CD   /   SIMULACIÓN POR RESULTADOS", 13, TENUE)
	clubes.grab_focus()


func _iniciar(id: int) -> void:
	liga.iniciar(id, randi() & 0x7fffffff)
	modo_partido = PartePartido.RESULTADO
	comparados.clear()
	_reiniciar_gestion()
	tab = 0
	fecha_vista = -1
	_guardar()
	_campana()


func _cargar() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta_partida))
	if not liga.restaurar(data):
		_mensaje("No se pudo cargar esta partida.")
		return
	var modo_guardado: Variant = data.get("modo_partido", PartePartido.RESULTADO)
	modo_partido = clampi(int(modo_guardado), 0, PartePartido.MODOS.size() - 1) if modo_guardado is int or modo_guardado is float else PartePartido.RESULTADO
	comparados.clear()
	_reiniciar_gestion()
	tab = 0
	fecha_vista = -1
	aviso_texto = "Partida cargada."
	_campana()


func _guardar(mensaje: String = "Partida guardada.") -> void:
	var tmp := ruta_partida + ".tmp"
	var archivo := FileAccess.open(tmp, FileAccess.WRITE)
	if archivo == null:
		_mensaje("No se pudo guardar la partida.")
		return
	var datos := liga.snapshot()
	datos["modo_partido"] = modo_partido
	var ok := archivo.store_string(JSON.stringify(datos))
	archivo.close()
	if not ok or DirAccess.rename_absolute(tmp, ruta_partida) != OK:
		_mensaje("No se pudo guardar la partida.")
	else:
		_mensaje(mensaje)


func _mensaje(texto: String) -> void:
	aviso_texto = texto
	if is_instance_valid(aviso):
		aviso.text = texto


func _campana() -> void:
	_base()
	var hdr := _horizontal(root, 12)
	var marca := _vertical(hdr, 0)
	marca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texto(marca, "PC FÚTBOL 6   /   " + Liga.TORNEOS[int(liga.clausura)].to_upper(), 13, CIAN)
	_titulo(marca, liga.nombre(liga.club_id), 32)
	_boton(hdr, "Guardar", _guardar)
	_boton(hdr, "Nueva liga…", func() -> void: nuevos.popup_centered())
	var barra := _horizontal(root, 8)
	var pestanas := ["Resumen", "Plantel", "Calendario", "Posiciones", "Goleadores", "Caja", "Fichajes"]
	for i in range(pestanas.size()):
		var idx := i
		var boton := _boton(barra, pestanas[i], func() -> void:
			tab = idx
			_campana(), i == tab)
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cuerpo := _horizontal(root, 12)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var contenedor := _panel(cuerpo, 12)
	contenedor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pagina := _vertical(contenedor, 8)
	match tab:
		0: _resumen(pagina)
		1: _plantel(pagina)
		2: _partidos(pagina)
		3: _posiciones(pagina)
		4: _goleadores(pagina)
		5: _caja(pagina)
		6: _mercado(pagina)
	var lateral := _panel(cuerpo, 13)
	lateral.custom_minimum_size.x = 248
	_centro(_vertical(lateral, 10))
	var pie := _horizontal(root, 8)
	_texto(pie, "TEMPORADA 1998/99", 13, TENUE).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aviso = _texto(pie, aviso_texto, 13, AMARILLO)


func _resumen(area: VBoxContainer) -> void:
	var club: Dictionary = liga.clubes[liga.club_id]
	var identidad := _vertical(_panel(area, 12, true), 3)
	_titulo(identidad, club.nombre, 26)
	_texto(identidad, "Estadio: " + club.estadio, 15, TENUE)
	if not String(club.entrenador).is_empty():
		_texto(identidad, "Entrenador en la base: " + club.entrenador, 14, TENUE)
	var fila: Dictionary = liga.tabla[liga.club_id]
	var estad := _horizontal(area, 8)
	_indicador(estad, "POSICIÓN", "%d.º" % _puesto() if fila.pj > 0 else "—")
	_indicador(estad, "PUNTOS", str(fila.pts))
	_indicador(estad, "JUGADOS EN EL TORNEO", "%d / %d" % [fila.pj, Liga.JORNADAS])
	var ultimo := liga.partido_propio(liga.resultados.size() - 1)
	if ultimo.is_empty():
		_titulo(area, "La temporada está por empezar", 23)
		_multilinea(area, "En Plantel podés cambiar el once. Simulá la fecha para obtener los diez resultados de la jornada.", TENUE)
	else:
		_titulo(area, "Último resultado", 23)
		_informe(_scroll(area), ultimo)


func _centro(area: VBoxContainer) -> void:
	var fecha := liga.resultados.size()
	_texto(area, "CENTRO DE PARTIDOS", 13, CIAN)
	if fecha == liga.calendario.size():
		_titulo(area, "Apertura finalizado" if liga.puede_iniciar_clausura() else "Temporada finalizada", 22)
		var lider: Dictionary = liga.clasificacion()[0]
		_multilinea(area, "Campeón del %s: %s\nTu posición: %d.º" % ["Clausura" if liga.clausura else "Apertura", liga.nombre(lider.id), _puesto()], AMARILLO)
		_boton(area, "Resumen de temporada", _balance_temporada)
		if liga.puede_iniciar_clausura():
			_boton(area, "Comenzar Clausura 1999", _iniciar_clausura, true)
		return
	_titulo(area, "Fecha %02d / %02d" % [fecha % Liga.JORNADAS + 1, Liga.JORNADAS], 23)
	var cruce := liga.cruce_propio(fecha)
	if not cruce.is_empty():
		_texto(area, "LOCAL", 12, TENUE)
		_multilinea(area, liga.nombre(cruce[0]), TEXTO)
		_texto(area, "VISITANTE", 12, TENUE)
		_multilinea(area, liga.nombre(cruce[1]), TEXTO)
		_multilinea(area, liga.clubes[cruce[0]].estadio, TENUE)
	_texto(area, "PLANTEAMIENTO", 12, CIAN)
	var estrategias := OptionButton.new()
	for opcion: String in Liga.TACTICAS:
		estrategias.add_item(opcion)
	estrategias.select(liga.tactica)
	estrategias.item_selected.connect(func(indice: int) -> void:
		liga.tactica = indice
		_guardar())
	area.add_child(estrategias)
	_multilinea(area, "Formación: " + liga.formaciones.nombre(liga.formacion), TENUE)
	_boton_manager(area, "Tácticas", "tacticas", func() -> void: _pizarra_tactica(_campana))
	_boton_manager(area, "Ver contrario", "rival", func() -> void: _ver_contrario(_campana))
	jugar_button = _boton(area, "Comenzar partido…", _opciones_partido, true)
	jugar_button.disabled = liga.titulares.size() != 11
	_multilinea(area, "Modo: " + PartePartido.MODOS[modo_partido], TENUE)


func _iniciar_clausura() -> void:
	if not liga.iniciar_clausura():
		return
	tab = 0
	vista_tabla = 0
	fecha_vista = liga.resultados.size()
	fecha_caja = -1
	operacion = {}
	_guardar("Clausura 1999 iniciado. El mercado está abierto.")
	_campana()


func _balance_temporada() -> void:
	_base()
	var cab := _horizontal(root, 12)
	_titulo(cab, "Resumen de temporada 1998/99", 28).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boton(cab, "Volver a la liga", _campana)
	var tarjetas := _horizontal(root, 10)
	var apertura := liga.clasificacion("apertura")
	_indicador(tarjetas, "CAMPEÓN DEL APERTURA", liga.nombre(apertura[0].id))
	if liga.clausura:
		var clausura := liga.clasificacion()
		_indicador(tarjetas, "CAMPEÓN DEL CLAUSURA", liga.nombre(clausura[0].id))
	var anual: Dictionary = liga.tabla_anual[liga.club_id]
	_indicador(tarjetas, "PUNTOS DE TU CLUB", "%d en %d partidos" % [anual.pts, anual.pj])
	var zona := _vertical(_panel(root, 10), 7)
	_texto(zona, "DESCENSO POR PROMEDIOS", 13, CIAN)
	for fila: Dictionary in liga.promedios():
		if not String(fila.estado).is_empty():
			_texto(zona, "%s · %.3f · %s" % [liga.nombre(fila.id), float(fila.pts) / float(fila.pj), fila.estado], 16, AMARILLO)
	_boton(root, "Consultar tabla de promedios", func() -> void:
		vista_tabla = 3
		tab = 3
		_campana())
	if liga.puede_iniciar_clausura():
		_boton(root, "Comenzar Clausura 1999", _iniciar_clausura, true)


func _opciones_partido() -> void:
	var cruce := liga.cruce_propio(liga.resultados.size())
	if cruce.is_empty():
		return
	_base()
	var cab := _horizontal(root, 12)
	_titulo(cab, "Opciones de juego", 29).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boton(cab, "Volver a la liga", _campana)
	_texto(root, "%s   /   %s – %s" % [Liga.rotulo_fecha(liga.resultados.size()).to_upper(), liga.nombre(cruce[0]), liga.nombre(cruce[1])], 17, CIAN)
	var zona := _horizontal(root, 13)
	zona.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var izquierda := _panel(zona, 10)
	izquierda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var modos := _vertical(izquierda, 7)
	_texto(modos, "TIPO DE PARTIDO", 13, CIAN)
	var botones: Array[Button] = []
	var grupo := ButtonGroup.new()
	for i in range(PartePartido.MODOS.size()):
		var indice := i
		var row := _horizontal(_panel(modos, 4, i == modo_partido), 8)
		var bouton := _boton(row, PartePartido.MODOS[i], func() -> void:
			modo_partido = indice
			_guardar())
		bouton.custom_minimum_size.x = 152
		bouton.icon = _textura("res://local_assets/simulador/%s.png" % PartePartido.ICONOS[i])
		bouton.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bouton.toggle_mode = true
		bouton.button_group = grupo
		botones.append(bouton)
		_multilinea(row, PartePartido.DESCRIPCIONES[i], TENUE).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botones[modo_partido].set_pressed_no_signal(true)
	var derecha := _panel(zona, 10)
	derecha.custom_minimum_size.x = 278
	var plantel := _vertical(derecha, 8)
	_texto(plantel, "FORMACIÓN Y TÁCTICA", 13, CIAN)
	var tactica := OptionButton.new()
	for estilo: String in Liga.TACTICAS:
		tactica.add_item(estilo)
	tactica.select(liga.tactica)
	tactica.item_selected.connect(func(i: int) -> void:
		liga.tactica = i
		_guardar())
	plantel.add_child(tactica)
	_boton(plantel, "Elegir formación", func() -> void: _pizarra_tactica(_opciones_partido))
	_boton_manager(plantel, "Ver contrario", "rival", func() -> void: _ver_contrario(_opciones_partido))
	_boton_manager(plantel, "Revisar alineación", "alineacion", func() -> void:
		tab = 1
		_campana())
	var lista := _scroll(plantel)
	for j: Dictionary in liga.plantilla(liga.club_id):
		if int(j.id) in liga.titulares:
			_fila(lista, [str(int(j.dorsal)), j.nombre], [36, -1])
	var pie := _horizontal(root, 10)
	aviso = _texto(pie, "", 13, AMARILLO)
	aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sacar := _boton(pie, "Sacar", _sacar, true)
	sacar.disabled = liga.titulares.size() != 11
	botones[modo_partido].grab_focus()


func _sacar() -> void:
	if modo_partido >= PartePartido.VISIONADO:
		_abrir_partido()
	elif liga.jugar():
		_tras_fecha()


func _abrir_partido() -> void:
	var datos := liga.ficha_3d()
	if datos.is_empty() or is_instance_valid(partido_3d):
		return
	datos["interactivo"] = modo_partido == PartePartido.INTERACTIVO
	var escena := Partido3D.new()
	escena.ficha = datos
	escena.finalizado.connect(_registrar_3d, CONNECT_DEFERRED)
	escena.abandonado.connect(_abandonar_3d, CONNECT_DEFERRED)
	for hijo: Node in get_children():
		if hijo is Control:
			hijo.hide()
	partido_3d = escena
	add_child(escena)


func _registrar_3d(goles: Array, cambios: Array) -> void:
	if not is_instance_valid(partido_3d):
		return
	partido_3d.queue_free()
	partido_3d = null
	if liga.jugar(goles, cambios):
		_tras_fecha()
	else:
		_mensaje("El resultado no pudo registrarse. No se avanzó la fecha.")
		_campana()


func _abandonar_3d() -> void:
	if not is_instance_valid(partido_3d):
		return
	partido_3d.queue_free()
	partido_3d = null
	_mensaje("Partido abandonado. La fecha sigue pendiente.")
	_campana()


func _tras_fecha() -> void:
	operacion = {}
	fecha_vista = liga.resultados.size() - 1
	tab = 2
	_guardar()
	_pantalla_informe(fecha_vista, modo_partido)


func _plantel(area: VBoxContainer) -> void:
	var hdr := _horizontal(area, 8)
	_titulo(hdr, "Plantel", 25).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lineup_count = _texto(hdr, "Titulares: %d / 11" % liga.titulares.size(), 15, AMARILLO)
	_boton(hdr, "Elegir formación", func() -> void: _pizarra_tactica(_campana))
	_boton(hdr, "Restaurar once", func() -> void:
		liga.titulares = liga.once_original(liga.club_id)
		_guardar()
		_campana())
	_multilinea(area, "Para hacer un cambio, desmarcá primero al jugador que sale. La fecha requiere once titulares.", TENUE)
	var col := _scroll(area)
	_fila(col, ["DOR.", "JUGADOR", "POS.", "MEDIA", "ONCE"], [51, -1, 50, 56, 57], true)
	for jugador: Dictionary in liga.plantilla(liga.club_id):
		var id := int(jugador.id)
		var row := _fila(col, [str(int(jugador.dorsal)), jugador.nombre,
			POSICIONES[clampi(int(jugador.puesto), 0, POSICIONES.size() - 1)],
			"—" if jugador.media == null else "%.1f" % float(jugador.media)], [51, -1, 50, 56])
		var check := CheckBox.new()
		check.custom_minimum_size.x = 57
		check.button_pressed = id in liga.titulares
		check.tooltip_text = "Titular: " + jugador.nombre
		row.add_child(check)
		check.toggled.connect(func(marcado: bool) -> void:
			if marcado and liga.titulares.size() >= 11:
				check.set_pressed_no_signal(false)
				_mensaje("Quitá a un titular antes de añadir otro.")
				return
			if marcado:
				liga.titulares.append(id)
			else:
				liga.titulares.erase(id)
			lineup_count.text = "Titulares: %d / 11" % liga.titulares.size()
			if is_instance_valid(jugar_button):
				jugar_button.disabled = liga.titulares.size() != 11
			_guardar())


func _pizarra_tactica(volver: Callable) -> void:
	_base()
	var cab := _horizontal(root, 10)
	_titulo(cab, "Tácticas y formación", 28).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boton(cab, "Volver", volver)
	var barra := _horizontal(root, 12)
	_texto(barra, "FORMACIÓN", 13, CIAN)
	var selector := OptionButton.new()
	selector.name = "SelectorFormacion"
	var opciones := [Liga.Formaciones.CLUB]
	opciones.append_array(liga.formaciones.predefinidas.keys())
	for clave: String in opciones:
		selector.add_item(liga.formaciones.nombre(clave))
	selector.select(maxi(0, opciones.find(liga.formacion)))
	barra.add_child(selector)
	var fases := OptionButton.new()
	fases.add_item("Posiciones defensivas")
	fases.add_item("Posiciones ofensivas")
	fases.add_item("Defensa y ataque")
	barra.add_child(fases)
	var zona := _horizontal(root, 12)
	zona.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pizarra := Pizarra.new()
	pizarra.name = "CampoTactico"
	pizarra.editable = true
	pizarra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pizarra.dibujo = liga.dibujo(liga.club_id)
	zona.add_child(pizarra)
	var panel := _panel(zona, 9)
	panel.custom_minimum_size.x = 253
	var ficha := _vertical(panel, 7)
	_texto(ficha, "ONCE EN LA CANCHA", 13, CIAN)
	var detalle := _multilinea(ficha, "Seleccioná un jugador para ver su zona.", TENUE)
	var lista := _scroll(ficha)
	var refrescar := func() -> void:
		pizarra.dibujo = liga.dibujo(liga.club_id)
		pizarra.queue_redraw()
		for n: Node in lista.get_children():
			lista.remove_child(n)
			n.queue_free()
		for i in range(pizarra.dibujo.size()):
			var indice := i
			var slot: Dictionary = pizarra.dibujo[i]
			var jugador: Dictionary = slot.jugador
			var rol: String = Liga.Formaciones.ROLES[slot.rol]
			var nombre: String = "%s  ·  Vacante" % rol if jugador.is_empty() else "%s  ·  %s" % [rol, jugador.nombre]
			var boton := _boton(lista, nombre, func() -> void:
				pizarra.seleccionado = indice
				pizarra.elegido.emit(indice)
				pizarra.queue_redraw())
			boton.custom_minimum_size.y = 25
			boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	refrescar.call()
	pizarra.elegido.connect(func(i: int) -> void:
		if i < 0:
			detalle.text = "Seleccioná un jugador para ver su zona."
			return
		var slot: Dictionary = pizarra.dibujo[i]
		var j: Dictionary = slot.jugador
		if j.is_empty():
			detalle.text = "Puesto vacante. Revisá los titulares en Plantel."
			return
		var natural := Liga.Formaciones.ROLES[clampi(int(j.puesto), 0, 18)] as String
		detalle.text = "%s · demarcación natural: %s" % [j.nombre, natural])
	selector.item_selected.connect(func(i: int) -> void:
		liga.elegir_formacion(opciones[i])
		pizarra.seleccionado = -1
		pizarra.elegido.emit(-1)
		refrescar.call()
		_guardar("Formación guardada."))
	fases.item_selected.connect(func(i: int) -> void:
		pizarra.fase = ["def", "ata", "ambas"][i]
		pizarra.queue_redraw())
	pizarra.movido.connect(func(i: int, fase: String, punto: Vector2) -> void:
		liga.mover_posicion(i, fase, punto)
		pizarra.dibujo = liga.dibujo(liga.club_id)
		pizarra.queue_redraw()
		_guardar("Posición guardada."))
	var pie := _horizontal(root, 8)
	_multilinea(pie, "Arrastrá un dorsal para ajustar su posición. Clic derecho para dejar de mostrar su zona.", TENUE).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boton(pie, "Restaurar dibujo", func() -> void:
		liga.posiciones_editadas.clear()
		refrescar.call()
		_guardar("Dibujo restaurado."))
	aviso = _texto(root, aviso_texto, 13, AMARILLO)


func _ver_contrario(volver: Callable) -> void:
	var cruce := liga.cruce_propio(liga.resultados.size())
	if cruce.is_empty():
		return
	var rival: int = cruce[1] if cruce[0] == liga.club_id else cruce[0]
	var club: Dictionary = liga.clubes[rival]
	_base()
	var cab := _horizontal(root, 10)
	_titulo(cab, "Ver contrario · " + liga.nombre(rival), 28).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boton_manager(cab, "Tácticas", "tacticas", func() -> void: _pizarra_tactica(func() -> void: _ver_contrario(volver)))
	_boton(cab, "Volver", volver)
	var datos: Dictionary = liga.tabla[rival]
	_texto(root, "%s   ·   %d pts en %d partidos   ·   %s" % [club.estadio, datos.pts, datos.pj, club.entrenador], 15, TENUE)
	var barra := _horizontal(root, 10)
	_texto(barra, "●  TU CLUB", 13, Pizarra.PROPIO)
	_texto(barra, "●  RIVAL", 13, Pizarra.RIVAL)
	var fases := OptionButton.new()
	fases.add_item("Defensa y ataque")
	fases.add_item("Posiciones defensivas")
	fases.add_item("Posiciones ofensivas")
	barra.add_child(fases)
	var superponer := CheckButton.new()
	superponer.text = "Superponer mi equipo"
	superponer.button_pressed = true
	barra.add_child(superponer)
	var zona := _horizontal(root, 12)
	zona.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pizarra := Pizarra.new()
	pizarra.name = "CampoRival"
	pizarra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pizarra.fase = "ambas"
	pizarra.dibujo = liga.dibujo(liga.club_id)
	pizarra.rival = liga.dibujo(rival)
	zona.add_child(pizarra)
	fases.item_selected.connect(func(i: int) -> void:
		pizarra.fase = ["ambas", "def", "ata"][i]
		pizarra.queue_redraw())
	superponer.toggled.connect(func(mostrar: bool) -> void:
		pizarra.dibujo = liga.dibujo(liga.club_id) if mostrar else []
		pizarra.queue_redraw())
	var panel := _panel(zona, 10)
	panel.custom_minimum_size.x = 255
	var ficha := _vertical(panel, 6)
	_texto(ficha, "ONCE DEL RIVAL", 13, CIAN)
	var once := _scroll(ficha)
	_fila(once, ["DOR.", "JUGADOR", "ROL"], [45, -1, 46], true)
	for slot: Dictionary in pizarra.rival:
		var j: Dictionary = slot.jugador
		if not j.is_empty():
			_fila(once, [str(int(j.dorsal)), j.nombre, Liga.Formaciones.ROLES[slot.rol]], [45, -1, 46])


func _partidos(area: VBoxContainer) -> void:
	var hdr := _horizontal(area, 8)
	_titulo(hdr, "Calendario y resultados", 25).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texto(area, "FIXTURE 1998/99" if liga.calendario_historico else "CALENDARIO DE LA PARTIDA", 12, CIAN)
	var elegir := OptionButton.new()
	for f in range(liga.calendario.size()):
		elegir.add_item(Liga.rotulo_fecha(f, true))
	var inicial := mini(liga.resultados.size(), liga.calendario.size() - 1)
	var fecha := clampi(fecha_vista if fecha_vista >= 0 else inicial, 0, liga.calendario.size() - 1)
	_boton(hdr, "‹", func() -> void:
		fecha_vista = fecha - 1
		_campana()).disabled = fecha == 0
	elegir.select(fecha)
	elegir.item_selected.connect(func(i: int) -> void:
		fecha_vista = i
		_campana())
	hdr.add_child(elegir)
	_boton(hdr, "›", func() -> void:
		fecha_vista = fecha + 1
		_campana()).disabled = fecha == liga.calendario.size() - 1
	var col := _scroll(area)
	_fila(col, ["LOCAL", "MARCADOR", "VISITANTE"], [-1, 112, -1], true)
	var disputado := fecha < liga.resultados.size()
	for i in range(liga.calendario[fecha].size()):
		var cruce: Array = liga.calendario[fecha][i]
		var marcador := "—"
		if disputado:
			var partido: Dictionary = liga.resultados[fecha][i]
			marcador = "%d – %d" % [partido.gl, partido.gv]
		_fila(col, [liga.nombre(cruce[0]), marcador, liga.nombre(cruce[1])], [-1, 112, -1], false, liga.club_id in cruce)
	if disputado:
		var fin := _horizontal(col, 8)
		_titulo(fin, "Detalle de tu partido", 19).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_boton(fin, "Abrir informe", func() -> void:
			var partido := liga.partido_propio(fecha)
			_pantalla_informe(fecha, PartePartido.VISIONADO if partido.get("en_campo", false) else PartePartido.RESUMEN))
		_informe(col, liga.partido_propio(fecha))
	else:
		_texto(col, "Fecha pendiente", 14, TENUE)


func _informe(area: VBoxContainer, partido: Dictionary) -> void:
	var col := _vertical(_panel(area, 10, true), 5)
	_titulo(col, "%s   %d – %d   %s" % [liga.nombre(partido.local), partido.gl, partido.gv,
		liga.nombre(partido.visitante)], 18)
	if partido.goles.is_empty():
		_texto(col, "Final · Sin goles", 15, TENUE)
	for gol: Dictionary in partido.goles:
		_texto(col, "%02d′   %s · %s" % [gol.minuto, gol.jugador, liga.nombre(gol.club)], 15, TEXTO)


func _pantalla_informe(fecha: int, modo: int) -> void:
	var partido := liga.partido_propio(fecha)
	if partido.is_empty():
		return
	_base()
	var local: int = partido.local
	var visita: int = partido.visitante
	var cab := _horizontal(root, 12)
	_titulo(cab, PartePartido.MODOS[modo], 29).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boton(cab, "Volver al calendario", _campana, true)
	var ficha := _vertical(_panel(root, 11, true), 5)
	_texto(ficha, "FINAL   /   %s   /   %s" % [Liga.rotulo_fecha(fecha).to_upper(), liga.clubes[local].estadio], 13, CIAN)
	_titulo(ficha, "%s   %d – %d   %s" % [liga.nombre(local), partido.gl, partido.gv, liga.nombre(visita)], 26)
	var eventos := PartePartido.cronica(partido, partido.once, liga.semilla * 64 + fecha, not partido.get("en_campo", false))
	var titulo := "GOLEADORES Y TARJETAS"
	if modo == PartePartido.RESUMEN:
		titulo = "INCIDENCIAS DEL PARTIDO"
	elif modo == PartePartido.HIGHLIGHTS:
		titulo = "JUGADAS DESTACADAS"
	elif modo >= PartePartido.VISIONADO:
		titulo = "GOLEADORES"
	_texto(root, titulo, 13, AMARILLO)
	var col := _scroll(root)
	_fila(col, ["MIN.", "JUGADA", "JUGADOR", "CLUB"], [55, 170, -1, -1], true)
	var mostrados := 0
	for evento: Dictionary in eventos:
		if not PartePartido.mostrar(evento, modo):
			continue
		mostrados += 1
		var row := _fila(col, ["%02d′" % evento.minuto, evento.tipo, evento.jugador, liga.nombre(evento.club)], [55, 170, -1, -1],
			false, evento.tipo == "Gol")
		if modo in [PartePartido.RESUMEN, PartePartido.HIGHLIGHTS] and evento.has("trayecto"):
			_boton(row, "Repetición", func() -> void: _repetir(evento))
	if mostrados == 0:
		_texto(col, "Sin incidencias registradas en esta vista.", 15, TENUE)
	for cambio: Dictionary in partido.get("cambios", []):
		var suplente := liga.gestion.jugador(liga.club_id, cambio.entra)
		var sale := liga.gestion.jugador(liga.club_id, cambio.sale)
		_fila(col, ["%02d′" % cambio.minuto, "Cambio", "%s → %s" % [sale.get("nombre", str(cambio.sale)),
			suplente.get("nombre", str(cambio.entra))], liga.nombre(liga.club_id)], [55, 170, -1, -1])


func _repetir(evento: Dictionary) -> void:
	var panel := AcceptDialog.new()
	panel.name = "RepeticionPartido"
	panel.title = "Repetición · %02d′ %s" % [evento.minuto, evento.tipo]
	panel.ok_button_text = "Cerrar"
	add_child(panel)
	var contenido := VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 6)
	panel.add_child(contenido)
	_texto(contenido, "Recreación de la jugada · %s" % evento.jugador, 15, TENUE)
	var visor := SubViewportContainer.new()
	visor.custom_minimum_size = Vector2(590, 336)
	visor.stretch = true
	visor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenido.add_child(visor)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	visor.add_child(viewport)
	var repeticion := Repeticion.new()
	repeticion.evento = evento
	viewport.add_child(repeticion)
	panel.confirmed.connect(panel.queue_free)
	panel.canceled.connect(panel.queue_free)
	panel.popup_centered()


func _posiciones(area: VBoxContainer) -> void:
	var cab := _horizontal(area, 8)
	_titulo(cab, "Tabla de posiciones", 25).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vistas := OptionButton.new()
	vistas.name = "VistasPosiciones"
	vistas.add_item(Liga.TORNEOS[int(liga.clausura)], 0)
	if liga.clausura:
		vistas.add_item(Liga.TORNEOS[0], 1)
	vistas.add_item("Tabla anual 1998/99", 2)
	vistas.add_item("Promedios de descenso", 3)
	vistas.select(maxi(0, vistas.get_item_index(vista_tabla)))
	vistas.item_selected.connect(func(indice: int) -> void:
		vista_tabla = vistas.get_item_id(indice)
		_campana())
	cab.add_child(vistas)
	var col := _scroll(area)
	if vista_tabla == 3:
		var ancho := [35, -1, 52, 45, 79, 134]
		_fila(col, ["#", "CLUB", "PTS", "PJ", "PROM.", "ESTADO"], ancho, true)
		var promedios := liga.promedios()
		for i in range(promedios.size()):
			var p: Dictionary = promedios[i]
			_fila(col, [str(i + 1) if p.pj else "—", liga.nombre(p.id), str(p.pts), str(p.pj),
				"%.3f" % (float(p.pts) / float(p.pj)) if p.pj else "—", p.estado], ancho, false, p.id == liga.club_id)
		_multilinea(area, "Puntos sobre partidos en Primera: 1996/97, 1997/98 y tu campaña 1998/99.", TENUE)
		return
	var anchos := [38, -1, 37, 36, 36, 36, 36, 36, 39, 43]
	_fila(col, ["#", "CLUB", "PJ", "PG", "PE", "PP", "GF", "GC", "DG", "PTS"], anchos, true)
	var filas := liga.clasificacion(["actual", "apertura", "anual"][vista_tabla])
	for i in range(filas.size()):
		var f: Dictionary = filas[i]
		_fila(col, [str(i + 1), liga.nombre(f.id), str(f.pj), str(f.pg), str(f.pe), str(f.pp),
			str(f.gf), str(f.gc), str(f.gf - f.gc), str(f.pts)], anchos, false, f.id == liga.club_id)


func _goleadores(area: VBoxContainer) -> void:
	_titulo(area, "Goleadores de la temporada" if liga.clausura else "Goleadores del Apertura", 25)
	var lista := liga.goleadores()
	if lista.is_empty():
		_multilinea(area, "Todavía no se registraron goles en el torneo.", TENUE)
		return
	var hdr := _horizontal(area, 8)
	var indicacion := _texto(hdr, "Elegí hasta tres jugadores para comparar.", 13, CIAN)
	var etiquetas: Array[Label] = []
	for color: Color in GraficoGoles.SERIES:
		var etiqueta := _texto(hdr, "", 13, color)
		etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		etiqueta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		etiquetas.append(etiqueta)
	var grafico := GraficoGoles.new()
	var refrescar := func() -> void:
		var series: Array = []
		for clave: Vector2i in comparados:
			for fila: Dictionary in lista:
				if fila.clave == clave:
					series.append(fila)
					break
		indicacion.visible = series.is_empty()
		for i in range(etiquetas.size()):
			etiquetas[i].visible = i < series.size()
			etiquetas[i].text = "● " + series[i].nombre if i < series.size() else ""
		grafico.visible = not series.is_empty()
		grafico.actualizar(series)
	grafico.custom_minimum_size.y = 162
	area.add_child(grafico)
	refrescar.call()
	var col := _scroll(area)
	_fila(col, ["JUGADOR", "CLUB", "GOLES", "VER"], [-1, -1, 62, 50], true)
	for fila: Dictionary in lista:
		var clave: Vector2i = fila.clave
		var renglon := _fila(col, [fila.nombre, liga.nombre(fila.club), str(fila.goles)], [-1, -1, 62], false,
			fila.club == liga.club_id)
		var check := CheckBox.new()
		check.custom_minimum_size.x = 50
		check.tooltip_text = "Comparar a " + fila.nombre
		check.button_pressed = clave in comparados
		renglon.add_child(check)
		check.toggled.connect(func(marcado: bool) -> void:
			if marcado and comparados.size() >= 3:
				check.set_pressed_no_signal(false)
				_mensaje("Podés comparar hasta tres goleadores.")
				return
			if marcado:
				comparados.append(clave)
			else:
				comparados.erase(clave)
			refrescar.call())


func _puesto() -> int:
	var orden := liga.clasificacion()
	for i in range(orden.size()):
		if orden[i].id == liga.club_id:
			return i + 1
	return 0


func _reiniciar_gestion() -> void:
	fecha_caja = -1
	vista_tabla = 0
	modo_mercado = 0
	mercado_club = 0
	operacion = {}


func _caja(area: VBoxContainer) -> void:
	var id := liga.club_id
	var fecha := liga.resultados.size()
	var datos: Array = liga.gestion.movimientos[id]
	var cab := _horizontal(area, 8)
	_titulo(cab, "Caja del club", 25).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var periodo := OptionButton.new()
	periodo.add_item("Toda la temporada", 0)
	var ultima := mini(fecha + 1, liga.calendario.size())
	for f in range(1, ultima + 1):
		periodo.add_item(Liga.rotulo_fecha(f - 1, true), f)
	periodo.select(clampi(fecha_caja, 0, ultima))
	periodo.item_selected.connect(func(i: int) -> void:
		fecha_caja = periodo.get_item_id(i)
		_campana())
	cab.add_child(periodo)
	var ingresos := 0
	var gastos := 0
	for mov: Dictionary in datos:
		if fecha_caja <= 0 or mov.fecha == fecha_caja:
			ingresos += maxi(0, mov.importe)
			gastos -= mini(0, mov.importe)
	var totales := _horizontal(area, 7)
	_indicador(totales, "SALDO ACTUAL", _dinero(liga.gestion.caja[id]))
	_indicador(totales, "INGRESOS", _dinero(ingresos))
	_indicador(totales, "GASTOS", _dinero(gastos))
	var entrada := _horizontal(_panel(area, 6, true), 7)
	_texto(entrada, "Entrada local", 14, TEXTO)
	var precio := _numero(entrada, Liga.Gestion.PRECIO_MIN, Liga.Gestion.PRECIO_MAX, liga.gestion.entradas[id])
	var publico := _texto(entrada, "", 13, TENUE)
	publico.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fila: Dictionary = liga.tabla[id]
	var estimar := func(p: float) -> void:
		publico.text = "Público est.: %d / %d" % [liga.gestion.asistencia(id, int(p), fila.pts, fila.pj), liga.gestion.aforos[id]]
	precio.value_changed.connect(estimar)
	estimar.call(precio.value)
	_boton(entrada, "Aplicar", func() -> void: _hacer_gestion({"tipo": "entrada", "precio": int(precio.value)}, "Precio de entrada actualizado.")).disabled = fecha >= liga.calendario.size()
	precio.editable = fecha < liga.calendario.size()
	var col := _scroll(area)
	_fila(col, ["FECHA", "CONCEPTO", "IMPORTE", "SALDO"], [106, -1, 100, 108], true)
	for i in range(datos.size() - 1, -1, -1):
		var mov: Dictionary = datos[i]
		if fecha_caja <= 0 or mov.fecha == fecha_caja:
			_fila(col, [Liga.rotulo_fecha(int(mov.fecha) - 1, true), mov.concepto, _dinero(mov.importe, true), _dinero(mov.saldo)], [106, -1, 100, 108])
	if ingresos == 0 and gastos == 0:
		_texto(col, "Sin movimientos para el período seleccionado.", 14, TENUE)


func _mercado(area: VBoxContainer) -> void:
	_titulo(area, "Mercado de fichajes", 25)
	var fecha := liga.resultados.size()
	var abierto := fecha < liga.calendario.size() and Liga.Gestion.mercado_abierto(fecha)
	var club := liga.club_id
	_texto(area, "%s   ·   Caja: %s u.m." % ["Abierto hasta la fecha %d" % Liga.Gestion.CIERRE if abierto else "Mercado cerrado", _dinero(liga.gestion.caja[club])], 14, CIAN)
	var hdr := _horizontal(area, 8)
	_boton(hdr, "Comprar", func() -> void: _elegir_mercado(0), modo_mercado == 0)
	_boton(hdr, "Vender", func() -> void: _elegir_mercado(1), modo_mercado == 1)
	if modo_mercado == 0:
		var equipos := OptionButton.new()
		equipos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for id: int in liga.clubes:
			if id != club:
				if mercado_club == 0:
					mercado_club = id
				equipos.add_item(liga.nombre(id), id)
				if id == mercado_club:
					equipos.select(equipos.item_count - 1)
		equipos.item_selected.connect(func(indice: int) -> void:
			mercado_club = equipos.get_item_id(indice)
			operacion = {}
			_campana())
		hdr.add_child(equipos)
	if not operacion.is_empty():
		_detalle_oferta(area)
	var col := _scroll(area)
	_fila(col, ["JUGADOR", "POS.", "MEDIA", "IMPORTE", "ACCIÓN"], [-1, 45, 51, 98, 110], true)
	var equipo := mercado_club if modo_mercado == 0 else club
	for j: Dictionary in liga.plantilla(equipo):
		var cotizacion: Dictionary = liga.gestion.cotizacion_venta(club, j) if modo_mercado == 1 else {}
		var habilitado: bool = liga.gestion.puede_sacar(equipo, j) if modo_mercado == 0 else not cotizacion.is_empty()
		var importe: int = (liga.gestion.precio_pedido(j) if modo_mercado == 0 else int(cotizacion.get("importe", 0))) if habilitado else 0
		var row := _fila(col, [j.nombre, POSICIONES[clampi(int(j.puesto), 0, POSICIONES.size() - 1)],
			"—" if j.media == null else "%.1f" % float(j.media), _dinero(importe) if habilitado else "—"], [-1, 45, 51, 98])
		var b := _boton(row, "Ofertar" if modo_mercado == 0 else "Ver oferta", func() -> void:
			operacion = {"club": equipo, "jugador": j, "importe": importe, "comprador": cotizacion.get("comprador", club)}
			_campana())
		b.custom_minimum_size = Vector2(110, 27)
		b.disabled = not abierto or not habilitado


func _elegir_mercado(modo: int) -> void:
	modo_mercado = modo
	operacion = {}
	_campana()


func _detalle_oferta(area: VBoxContainer) -> void:
	var col := _vertical(_panel(area, 7, true), 6)
	var j: Dictionary = operacion.jugador
	var hdr := _horizontal(col, 7)
	_texto(hdr, j.nombre + "   ·   " + liga.nombre(operacion.club), 16, AMARILLO).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boton(hdr, "Cancelar", func() -> void:
		operacion = {}
		_campana())
	var row := _horizontal(col, 6)
	if modo_mercado == 1:
		_multilinea(row, "%s ofrece %s u.m." % [liga.nombre(operacion.comprador), _dinero(operacion.importe)], TEXTO).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_boton(row, "Aceptar venta", func() -> void: _hacer_gestion({"tipo": "vender", "jugador": int(j.id)}, "Traspaso completado."), true)
	else:
		_texto(row, "Traspaso", 13, TENUE)
		var importe := _numero(row, 1000, 50000000, operacion.importe, 1000)
		_texto(row, "Sueldo/fecha", 13, TENUE)
		var sueldo := _numero(row, 1, 100000, int(j.sueldo))
		_texto(row, "Años", 13, TENUE)
		var contrato := _numero(row, 1, 4, 1)
		_boton(col, "Enviar oferta al club y al jugador", func() -> void:
			_hacer_gestion({"tipo": "comprar", "origen": operacion.club, "jugador": int(j.id), "importe": int(importe.value),
				"sueldo": int(sueldo.value), "contrato": int(contrato.value)}, "Fichaje confirmado. Podés convocarlo desde Plantel."), true)


func _hacer_gestion(op: Dictionary, texto: String) -> void:
	var error := liga.gestionar(op)
	if not error.is_empty():
		_mensaje(error)
		return
	operacion = {}
	_guardar(texto)
	_campana()


func _numero(area: Control, bajo: int, alto: int, valor: int, paso: int = 1) -> SpinBox:
	var input := SpinBox.new()
	input.min_value = bajo
	input.max_value = alto
	input.step = paso
	input.value = valor
	area.add_child(input)
	return input


static func _dinero(valor: int, mostrar_signo: bool = false) -> String:
	var texto := str(absi(valor))
	var i := texto.length() - 3
	while i > 0:
		texto = texto.insert(i, ".")
		i -= 3
	return ("−" if valor < 0 else ("+" if mostrar_signo else "")) + texto


func _textura(ruta: String) -> Texture2D:
	return load(ruta) as Texture2D if ResourceLoader.exists(ruta) else null


func _boton_manager(padre: Control, texto: String, grafico: String, accion: Callable) -> Button:
	var boton := _boton(padre, texto, accion)
	var textura := _textura("res://local_assets/manager/%s.png" % grafico)
	if textura != null:
		boton.text = ""
		boton.icon = textura
		boton.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		boton.tooltip_text = texto
		boton.accessibility_name = texto
		boton.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return boton


func _panel(padre: Control, padding: int, alt: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _estilo(PANEL_ALT if alt else PANEL, BORDE, padding, padding))
	padre.add_child(p)
	return p


func _vertical(padre: Control, espacio: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", espacio)
	padre.add_child(box)
	return box


func _horizontal(padre: Control, espacio: int) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", espacio)
	padre.add_child(box)
	return box


func _texto(padre: Control, valor: String, px: int, color: Color = TEXTO) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = valor
	etiqueta.add_theme_font_size_override("font_size", px)
	etiqueta.add_theme_color_override("font_color", color)
	padre.add_child(etiqueta)
	return etiqueta


func _multilinea(padre: Control, valor: String, color: Color) -> Label:
	var etiqueta := _texto(padre, valor, 15, color)
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return etiqueta


func _titulo(padre: Control, valor: String, px: int) -> Label:
	return _texto(padre, valor, px)


func _boton(padre: Control, valor: String, accion: Callable, principal: bool = false) -> Button:
	var boton := Button.new()
	boton.text = valor
	boton.custom_minimum_size.y = 36
	if principal:
		boton.add_theme_stylebox_override("normal", _estilo(Color("263e4d"), AMARILLO, 10, 5))
		boton.add_theme_color_override("font_color", AMARILLO)
	boton.pressed.connect(accion)
	padre.add_child(boton)
	return boton


func _scroll(padre: VBoxContainer) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	padre.add_child(sc)
	var cont := _vertical(sc, 3)
	cont.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return cont


func _indicador(padre: HBoxContainer, titulo: String, valor: String) -> void:
	var panel := _panel(padre, 8, true)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := _vertical(panel, 4)
	_texto(col, titulo, 12, CIAN)
	_titulo(col, valor, 24)


func _fila(padre: VBoxContainer, textos: Array, anchos: Array, cabecera: bool = false, propia: bool = false) -> HBoxContainer:
	var decorado := _panel(padre, 3, cabecera or propia)
	if propia:
		decorado.add_theme_stylebox_override("panel", _estilo(Color("253c4e"), CIAN, 3, 3))
	var fila := _horizontal(decorado, 3)
	fila.custom_minimum_size.y = 21
	for i in range(textos.size()):
		var celda := _texto(fila, textos[i], 13 if cabecera else 14, CIAN if cabecera else TEXTO)
		if int(anchos[i]) < 0:
			celda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			celda.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		else:
			celda.custom_minimum_size.x = anchos[i]
			celda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return fila
