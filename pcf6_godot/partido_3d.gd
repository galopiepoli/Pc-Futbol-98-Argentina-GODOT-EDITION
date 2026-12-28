extends Node3D

signal finalizado(goles: Array, cambios: Array)
signal abandonado

const Cancha = preload("res://cancha.gd")
const RecorridoCD = preload("res://recorrido_cd.gd")
const META := Cancha.LARGO
const LATERAL := Cancha.ANCHO
const PALO := Cancha.ARCO
const MITAD := 90.0

var ficha: Dictionary
var jugadores: Array[Dictionary] = []
var goles: Array[Dictionary] = []
var marcador := [0, 0]
var equipo_usuario := 0
var interactivo := true
var activo := 0
var dueno := -1
var ultimo_toque := -1
var direccion := 1.0
var pelota := Vector2.ZERO
var velocidad := Vector2.ZERO
var altura := 0.0
var vuelo := 0.0
var tiempo := 0.0
var espera := 0.0
var libre := 0.0
var decision := 0.0
var protegido := 0.0
var pausa := false
var terminado := false
var paso_segundo := false
var vista := 0
var zoom := 105.0
var giro_libre := 0.0
var inclinacion := 51.0
var zoom_automatico := false
var posesion := [0.0, 0.0]
var remates := [0, 0]
var recorrido := RecorridoCD.new()
var camara_cd := false
var tiempo_camara_cd := 0.0
var cambios: Array[Dictionary] = []
var banco: Array = []
var cambio_pedido := false
var inicio_tiro := -1.0
var tirador := -1
var barra: Label
var aviso: Label
var pie: Label
var menu: PanelContainer
var camara: Camera3D
var balon: MeshInstance3D
var sombra: MeshInstance3D
var anillo: MeshInstance3D


func _ready() -> void:
	equipo_usuario = 0 if ficha.mi_club == ficha.local else 1
	interactivo = ficha.get("interactivo", true)
	recorrido.cargar()
	banco = ficha.get("banco", []).duplicate()
	var campo := Cancha.new()
	add_child(campo)
	campo.construir()
	_jugadores(ficha.dibujo_local, 0, Color("287dc4"))
	_jugadores(ficha.dibujo_visita, 1, Color("ee783b"))
	var esfera := SphereMesh.new()
	esfera.radius = 0.33
	esfera.height = 0.66
	balon = Cancha.objeto(self, esfera, Vector3.ZERO, Cancha.material(Color("fcf3d2")))
	sombra = _marca(self, 0.46, Color("264d36"))
	anillo = _marca(self, 1.05, Color("f7d367"))
	anillo.visible = interactivo
	camara = Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.keep_aspect = Camera3D.KEEP_WIDTH
	camara.size = 105.0
	add_child(camara)
	camara.make_current()
	_interfaz()
	_saque_central(0, "Saque inicial", 2.4)
	_dibujar(1.0)


func _jugadores(dibujo: Array, equipo: int, color: Color) -> void:
	var camiseta := Cancha.material(color)
	var arquero := Cancha.material(Color("69ce95") if equipo == 0 else Color("c7a7ef"))
	var pierna := Cancha.material(Color("e9e6d4"))
	var cabeza := Cancha.material(Color("d4ad90"))
	for i in range(dibujo.size()):
		var casilla: Dictionary = dibujo[i]
		var j: Dictionary = casilla.jugador
		var maniqui := Node3D.new()
		add_child(maniqui)
		_marca(maniqui, 0.88, Color("2e6140"))
		var cuerpo := CylinderMesh.new()
		cuerpo.top_radius = 0.49
		cuerpo.bottom_radius = 0.37
		cuerpo.height = 0.91
		Cancha.objeto(maniqui, cuerpo, Vector3(0, 1.16, 0), arquero if i == 0 else camiseta)
		var cr := SphereMesh.new()
		cr.radius = 0.31
		cr.height = 0.62
		Cancha.objeto(maniqui, cr, Vector3(0, 1.87, 0), cabeza)
		for lado in [-1.0, 1.0]:
			var p := BoxMesh.new()
			p.size = Vector3(0.29, 0.72, 0.34)
			Cancha.objeto(maniqui, p, Vector3(lado * 0.23, 0.42, 0), pierna)
		var media := 62.0 if j.media == null else float(j.media)
		jugadores.append({"id": int(j.id), "nombre": j.nombre, "equipo": equipo, "puesto": i,
			"def": casilla.def, "ata": casilla.ata, "zona": casilla.zona, "pos": Vector2.ZERO,
			"paso": 8.4 + clampf((media - 55.0) / 19.0, 0, 1.6), "nodo": maniqui})


func _marca(padre: Node3D, radio: float, color: Color) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = radio
	m.bottom_radius = radio
	m.height = 0.045
	return Cancha.objeto(padre, m, Vector3(0, 0.043, 0), Cancha.material(color))


func _sentido(equipo: int) -> float:
	return direccion if equipo == 0 else -direccion


func _base(j: Dictionary, avance: float = 0.0) -> Vector2:
	var dibujo: Vector2 = Vector2(j.def).lerp(j.ata, avance)
	return Vector2((dibujo.x * 2.0 - 1.0) * (META - 1.0), (dibujo.y * 2.0 - 1.0) * (LATERAL - 1.0)) * _sentido(j.equipo)


func _saque_central(equipo: int, texto: String, segundos: float) -> void:
	for j: Dictionary in jugadores:
		var base := _base(j, 0.45)
		var giro := _sentido(j.equipo)
		base.x = minf(-1.8, base.x * giro) * giro
		j.pos = base
	_reanudar(equipo, Vector2.ZERO, texto, segundos)


func _reanudar(equipo: int, punto: Vector2, texto: String, segundos: float = 0.9) -> void:
	velocidad = Vector2.ZERO
	vuelo = 0.0
	altura = 0.0
	dueno = _cercano(equipo, punto, false)
	jugadores[dueno].pos = punto
	pelota = punto
	ultimo_toque = dueno
	protegido = 1.5
	decision = 0.48
	inicio_tiro = -1.0
	if equipo == equipo_usuario:
		activo = dueno
		jugadores[activo]["mira"] = Vector2(_sentido(equipo), 0)
	else:
		activo = _cercano(equipo_usuario, punto, false)
	espera = segundos
	aviso.text = texto
	if cambio_pedido:
		cambio_pedido = false
		pausa = true
		_menu("Cambio solicitado", "Reanudar partido", _pausar, true)


func _cercano(equipo: int, punto: Vector2, contar_arq: bool = true, excluir: int = -1) -> int:
	var indice := -1
	var mejor := INF
	for i in range(jugadores.size()):
		var j := jugadores[i]
		if int(j.equipo) != equipo or i == excluir or (not contar_arq and int(j.puesto) == 0):
			continue
		var distancia: float = j.pos.distance_squared_to(punto)
		if distancia < mejor:
			mejor = distancia
			indice = i
	return indice


func _direccion_usuario() -> Vector2:
	var ejes := Vector2(
		int(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W))).normalized()
	var derecha := camara.global_basis.x
	var abajo := camara.global_basis.z
	return Vector2(derecha.x, derecha.z).normalized() * ejes.x + Vector2(abajo.x, abajo.z).normalized() * ejes.y


func _physics_process(delta: float) -> void:
	if pausa or terminado:
		return
	if espera > 0.0:
		espera -= delta
		_dibujar(delta)
		if espera <= 0.0:
			aviso.text = ""
		return
	tiempo += delta
	if tiempo >= MITAD * 2.0:
		_final()
		return
	if tiempo >= MITAD and not paso_segundo:
		paso_segundo = true
		direccion = -1.0
		_saque_central(1, "Segundo tiempo · cambio de lado", 3.0)
		pausa = true
		_dibujar(delta)
		_menu("Entretiempo", "Sacar en el segundo tiempo", _pausar, true)
		return
	libre = maxf(libre - delta, 0.0)
	protegido = maxf(protegido - delta, 0.0)
	decision = maxf(decision - delta, 0.0)
	if dueno >= 0:
		posesion[jugadores[dueno].equipo] += delta
	var presion := [_cercano(0, pelota, false), _cercano(1, pelota, false)]
	for i in range(jugadores.size()):
		var j := jugadores[i]
		var manual := interactivo and i == activo
		var mover := _direccion_usuario() if manual else _destino(i, presion) - Vector2(j.pos)
		if manual and mover != Vector2.ZERO:
			j["mira"] = mover.normalized()
		var sprint := 1.33 if manual and Input.is_physical_key_pressed(KEY_SHIFT) else 1.0
		var paso: float = j.paso * (1.0 if i != dueno else 0.85) * sprint
		var nueva: Vector2 = j.pos + mover.limit_length(1.0) * paso * delta
		j.pos = nueva.clamp(Vector2(-META + 0.45, -LATERAL + 0.35), Vector2(META - 0.45, LATERAL - 0.35))
	_separar()
	if dueno >= 0:
		_con_posesion()
	else:
		_balon_suelto(delta)
	_dibujar(delta)


func _destino(i: int, presion: Array) -> Vector2:
	var j := jugadores[i]
	var giro := _sentido(j.equipo)
	var avance := 0.35 if dueno < 0 else (0.9 if jugadores[dueno].equipo == j.equipo else 0.0)
	var base := _base(j, avance)
	if int(j.puesto) == 0 and i != dueno:
		return Vector2(clampf(base.x * giro, -44.2, -37.0) * giro, clampf(base.y + pelota.y * 0.25, -PALO + 0.2, PALO - 0.2))
	if i == dueno:
		return Vector2(giro * (META - 2), pelota.y * 0.62)
	if i == presion[j.equipo] and (dueno < 0 or jugadores[dueno].equipo != j.equipo):
		return pelota + velocidad * 0.19
	var postura: float = [0.0, 4.0, -4.0][int(ficha.tactica)] if j.equipo == equipo_usuario else 0.0
	var zona: Rect2 = j.zona
	var objetivo := base + Vector2(pelota.x * 0.28 + postura * giro, pelota.y * 0.22)
	var dibujo := objetivo * giro / Vector2(2.0 * (META - 1.0), 2.0 * (LATERAL - 1.0)) + Vector2(0.5, 0.5)
	dibujo = dibujo.clamp(zona.position, zona.end)
	return (dibujo - Vector2(0.5, 0.5)) * Vector2(2.0 * (META - 1.0), 2.0 * (LATERAL - 1.0)) * giro


func _separar() -> void:
	for i in range(jugadores.size()):
		for k in range(i + 1, jugadores.size()):
			var dif: Vector2 = jugadores[i].pos - jugadores[k].pos
			var d := dif.length()
			if d >= 1.08 or d < 0.001:
				continue
			var correccion := dif / d * (1.08 - d) * 0.33
			jugadores[i].pos += correccion
			jugadores[k].pos -= correccion


func _con_posesion() -> void:
	var j := jugadores[dueno]
	var giro := _sentido(j.equipo)
	var manual := interactivo and dueno == activo
	var mira: Vector2 = j.get("mira", Vector2(giro, 0)) if manual else Vector2(giro, 0)
	if mira == Vector2.ZERO:
		mira = Vector2(giro, 0)
	pelota = Vector2(j.pos) + mira * 0.63
	var rival := _cercano(1 - int(j.equipo), pelota)
	var distancia: float = jugadores[rival].pos.distance_to(pelota)
	if protegido <= 0.0 and distancia < 0.93 and (not interactivo or rival != activo):
		_poseer(rival)
		return
	if manual or decision > 0.0:
		return
	var arco := Vector2(META * giro, 0.0)
	if pelota.distance_to(arco) < 17.0:
		_rematar(Vector2(arco.x + giro * 4.0, clampf(-pelota.y * 0.23, -3, 3)), 33, 3.0)
	elif distancia < 6.8 or int(j.puesto) == 0:
		_pasar(Vector2(giro, 0))


func _poseer(i: int) -> void:
	dueno = i
	ultimo_toque = i
	velocidad = Vector2.ZERO
	altura = 0.0
	vuelo = 0.0
	decision = 0.48
	protegido = 0.55
	if jugadores[i].equipo == equipo_usuario:
		activo = i
		jugadores[i]["mira"] = Vector2(_sentido(equipo_usuario), 0)


func _rematar(destino: Vector2, potencia: float, elevacion: float) -> void:
	remates[jugadores[dueno].equipo] += 1
	_patear(destino, potencia, elevacion)


func _patear(objetivo: Vector2, potencia: float, salto: float) -> void:
	if objetivo.distance_squared_to(pelota) <= 0.02:
		return
	ultimo_toque = dueno
	dueno = -1
	velocidad = pelota.direction_to(objetivo) * potencia
	vuelo = salto
	libre = 0.21


func _pasar(mira: Vector2) -> void:
	var propio := jugadores[dueno]
	if mira == Vector2.ZERO:
		mira = Vector2(_sentido(propio.equipo), 0)
	var mejor := -INF
	var destino: Vector2 = pelota + mira * 15.0
	for j: Dictionary in jugadores:
		if j == propio or j.equipo != propio.equipo:
			continue
		var dif: Vector2 = j.pos - pelota
		var distancia := dif.length()
		if distancia < 2.5 or distancia > 32.0:
			continue
		var nota := mira.dot(dif.normalized()) * 14.0 - absf(distancia - 13.0) * 0.26 - (1.5 if j.puesto == 0 else 0.0)
		if nota > mejor:
			mejor = nota
			destino = j.pos
	_patear(destino, clampf(pelota.distance_to(destino) * 1.5, 16.0, 31.0), 0.5)


func _balon_suelto(delta: float) -> void:
	var antes := pelota
	pelota += velocidad * delta
	velocidad = velocidad.move_toward(Vector2.ZERO, delta * (3.4 if altura > 0.1 else 9.5))
	if altura > 0.0 or vuelo > 0.0:
		altura = maxf(altura + vuelo * delta, 0.0)
		vuelo -= delta * 9.8
		if altura == 0.0:
			vuelo = 0.0
	if absf(pelota.x) >= META:
		var signo := signf(pelota.x)
		var cruce := lerpf(antes.y, pelota.y, clampf((signo * META - antes.x) / (pelota.x - antes.x), 0.0, 1.0))
		var atacante := 0 if signo == direccion else 1
		if absf(cruce) < PALO - 0.13 and altura < 2.2:
			_gol(atacante)
			return
		var es_corner: bool = ultimo_toque >= 0 and jugadores[ultimo_toque].equipo != atacante
		if es_corner:
			_reanudar(atacante, Vector2(signo * (META - 0.6), (-1 if cruce < 0 else 1) * (LATERAL - 0.6)), "Tiro de esquina")
		else:
			_reanudar(1 - atacante, Vector2(signo * (META - 7), clampf(cruce, -5.0, 5.0)), "Saque de arco")
		return
	if absf(pelota.y) >= LATERAL:
		var turno: int = 1 - jugadores[ultimo_toque].equipo if ultimo_toque >= 0 else 0
		_reanudar(turno, Vector2(pelota.x, signf(pelota.y) * (LATERAL - 0.5)), "Saque lateral")
		return
	if altura >= 1.2:
		return
	var mejor := -1
	var distancia := INF
	for i in range(jugadores.size()):
		var j := jugadores[i]
		var d: float = j.pos.distance_to(pelota)
		if d < distancia and d < (1.12 if j.puesto == 0 else 0.84) and not (libre > 0.0 and i == ultimo_toque):
			mejor = i
			distancia = d
	if mejor >= 0:
		_poseer(mejor)


func _gol(equipo: int) -> void:
	marcador[equipo] += 1
	var autor := jugadores[ultimo_toque] if ultimo_toque >= 0 else {}
	var id := int(autor.id) if autor.get("equipo", -1) == equipo else 0
	goles.append({"minuto": _minuto(), "club": ficha.local if equipo == 0 else ficha.visitante, "id": id})
	_saque_central(1 - equipo, "¡Gol!   %s" % (autor.nombre if id != 0 else "En contra"), 2.6)


func _minuto() -> int:
	return clampi(ceili(tiempo * 45.0 / MITAD), 1, 90)


func _unhandled_key_input(evento: InputEvent) -> void:
	if not evento is InputEventKey or evento.echo:
		return
	if evento.pressed:
		if evento.physical_keycode == KEY_F1 and not terminado and cambios.size() < 3 and not banco.is_empty():
			cambio_pedido = true
			if not pausa:
				aviso.text = "Cambio pedido · se hará en la próxima interrupción"
			get_viewport().set_input_as_handled()
			return
		if evento.physical_keycode in [KEY_ESCAPE, KEY_F4] and not terminado:
			inicio_tiro = -1.0
			_pausar()
			get_viewport().set_input_as_handled()
			return
		if _tecla_camara(evento.physical_keycode):
			_dibujar(1.0)
			get_viewport().set_input_as_handled()
			return
	if not interactivo or pausa or terminado or espera > 0.0:
		return
	if not evento.pressed and evento.physical_keycode != KEY_X:
		return
	match evento.physical_keycode:
		KEY_C:
			if dueno != activo:
				var mejor := _cercano(equipo_usuario, pelota, false)
				activo = mejor if mejor != activo else _cercano(equipo_usuario, pelota, false, activo)
		KEY_Z:
			if dueno == activo:
				if inicio_tiro >= 0.0 and tirador == activo:
					_tiro_usuario(true)
				else:
					_pasar(jugadores[activo].get("mira", Vector2(_sentido(equipo_usuario), 0)))
			elif dueno >= 0 and protegido <= 0.0 and jugadores[dueno].equipo != equipo_usuario \
					and jugadores[activo].pos.distance_to(pelota) < 1.75:
				_poseer(activo)
		KEY_X:
			if evento.pressed and dueno == activo:
				inicio_tiro = tiempo
				tirador = activo
			elif not evento.pressed and inicio_tiro >= 0.0:
				if dueno == activo and tirador == activo:
					_tiro_usuario(false)
				inicio_tiro = -1.0
		_:
			return
	get_viewport().set_input_as_handled()


func _tiro_usuario(alto: bool) -> void:
	var giro := _sentido(equipo_usuario)
	var mira: Vector2 = jugadores[activo].get("mira", Vector2(giro, 0))
	var potencia := lerpf(29, 43, clampf((tiempo - inicio_tiro) / 0.85, 0, 1))
	inicio_tiro = -1.0
	_rematar(pelota + mira * 42.0, potencia, 6.0 if alto else 3.0)


func _tecla_camara(tecla: Key) -> bool:
	if tecla == KEY_F10:
		if recorrido.claves.is_empty():
			return false
		camara_cd = not camara_cd
		tiempo_camara_cd = 0.0
		return true
	if tecla in [KEY_F5, KEY_F6, KEY_F7, KEY_F8]:
		camara_cd = false
	match tecla:
		KEY_F5: vista = 3 + posmod(vista - 2, 8) if vista >= 3 else 3
		KEY_F6: vista = 3 + posmod(vista - 4, 8) if vista >= 3 else 10
		KEY_F7: vista = 1 if vista == 0 else 0
		KEY_F8: vista = 2
		KEY_F9: zoom_automatico = not zoom_automatico
		KEY_INSERT, KEY_DELETE:
			zoom = clampf(zoom + (-8 if tecla == KEY_INSERT else 8), 35, 138)
			zoom_automatico = false
		KEY_END, KEY_PAGEDOWN:
			if vista == 2:
				giro_libre += -12.0 if tecla == KEY_END else 12.0
		KEY_HOME, KEY_PAGEUP:
			if vista == 2:
				inclinacion = clampf(inclinacion + (7.0 if tecla == KEY_HOME else -7.0), 24, 78)
		_: return false
	return true


func _dibujar(delta: float) -> void:
	for j: Dictionary in jugadores:
		j.nodo.position = Vector3(j.pos.x, 0, j.pos.y)
	var pos: Vector2 = jugadores[activo].pos
	anillo.position = Vector3(pos.x, 0.039, pos.y)
	balon.position = Vector3(pelota.x, 0.35 + altura, pelota.y)
	sombra.position = Vector3(pelota.x, 0.028, pelota.y)
	_mover_camara(delta)
	barra.text = "%s   %d — %d   %s     |     %02d′" % [ficha.nombre_local, marcador[0], marcador[1], ficha.nombre_visita, _minuto()]
	pie.text = ("%s   |   Flechas/WASD · Z pase/robo · X tiro · C cambiar" % jugadores[activo].nombre if interactivo else "Visionado · ambos equipos controlados por la computadora") + "   |   F1 cambio · F5–F8 cámaras · Esc panel"
	if camara_cd:
		pie.text = "Recorrido de cámara del CD   ·   F10 volver a la cámara del partido"
	elif not recorrido.claves.is_empty() and not interactivo:
		pie.text += " · F10 CD"


func _mover_camara(delta: float) -> void:
	if camara_cd:
		var fotograma := recorrido.fotograma(tiempo_camara_cd)
		if not fotograma.is_empty():
			camara.projection = Camera3D.PROJECTION_PERSPECTIVE
			camara.fov = 69
			camara.look_at_from_position(fotograma[0], fotograma[1])
			tiempo_camara_cd += delta
			return
	if camara.projection != Camera3D.PROJECTION_ORTHOGONAL:
		camara.projection = Camera3D.PROJECTION_ORTHOGONAL
		delta = 1.0
	var meta_camara := Vector3(clampf(pelota.x * 0.36, -33.0, 33.0), 0, 0)
	var incremento := clampf(delta * 4.5, 0, 1)
	var angulo := 180.0 if vista == 1 else giro_libre if vista == 2 else 0.0
	if vista >= 3:
		angulo = float(vista - 3) * 45.0 + 22.5
		meta_camara = Vector3(pelota.x * 0.20, 0, pelota.y * 0.20)
	var altura_camara := deg_to_rad(inclinacion if vista == 2 else 51.0)
	var offset := Vector3(0, sin(altura_camara) * 87.7, cos(altura_camara) * 87.7).rotated(Vector3.UP, deg_to_rad(angulo))
	camara.position = camara.position.lerp(meta_camara + offset, incremento)
	camara.look_at(meta_camara)
	camara.size = 105.0 - absf(pelota.x) * 0.62 if zoom_automatico else zoom


func _interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var control := Control.new()
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	barra = _etiqueta(control, Control.PRESET_CENTER_TOP, Vector2(720, 50), Vector2(0, 14), 23, Color("e6edf6"))
	aviso = _etiqueta(control, Control.PRESET_CENTER_TOP, Vector2(520, 37), Vector2(0, 73), 18, Color("f7d367"))
	pie = _etiqueta(control, Control.PRESET_CENTER_BOTTOM, Vector2(840, 42), Vector2(0, -12), 14, Color("e6edf6"))
	menu = PanelContainer.new()
	menu.add_theme_stylebox_override("panel", _estilo())
	control.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	menu.hide()


func _etiqueta(padre: Control, ancla: int, medidas: Vector2, desplazamiento: Vector2, tam: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", tam)
	label.add_theme_color_override("font_color", color)
	label.add_theme_stylebox_override("normal", _estilo())
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(label)
	label.set_anchors_and_offsets_preset(ancla)
	label.offset_left = -medidas.x / 2.0 + desplazamiento.x
	label.offset_right = medidas.x / 2.0 + desplazamiento.x
	label.offset_top = desplazamiento.y if ancla == Control.PRESET_CENTER_TOP else desplazamiento.y - medidas.y
	label.offset_bottom = label.offset_top + medidas.y
	return label


func _estilo() -> StyleBoxFlat:
	var marco := StyleBoxFlat.new()
	marco.bg_color = Color("0b1320e8")
	marco.border_color = Color("516778")
	marco.set_border_width_all(1)
	marco.content_margin_left = 14
	marco.content_margin_right = 14
	marco.content_margin_top = 9
	marco.content_margin_bottom = 9
	return marco


func _pausar() -> void:
	pausa = not pausa
	if not pausa:
		menu.hide()
		return
	_menu("Partido en pausa", "Seguir jugando", _pausar, true)


func _final() -> void:
	terminado = true
	_dibujar(1.0)
	aviso.text = "Tiempo cumplido · %s" % ficha.estadio
	_menu("Final del partido", "Registrar resultado y volver", func() -> void: finalizado.emit(goles, cambios), false)


func _menu(titulo: String, boton: String, accion: Callable, abandonar: bool) -> void:
	for hijo: Node in menu.get_children():
		menu.remove_child(hijo)
		hijo.queue_free()
	var col := VBoxContainer.new()
	menu.add_child(col)
	var label := Label.new()
	label.text = titulo
	label.add_theme_font_size_override("font_size", 19)
	col.add_child(label)
	var total := maxf(posesion[0] + posesion[1], 0.001)
	var porcentaje := roundi(100.0 * posesion[0] / total) if posesion[0] + posesion[1] > 0.0 else 50
	var datos := Label.new()
	datos.text = "Posesión  %d / %d %%    ·    Remates  %d / %d" % [porcentaje, 100 - porcentaje, remates[0], remates[1]]
	col.add_child(datos)
	if titulo == "Entretiempo":
		var tacticas := OptionButton.new()
		for opcion in ["Equilibrada", "Ofensiva", "Defensiva"]:
			tacticas.add_item(opcion)
		tacticas.select(int(ficha.tactica))
		tacticas.item_selected.connect(func(i: int) -> void: ficha.tactica = i)
		col.add_child(tacticas)
	if titulo in ["Entretiempo", "Cambio solicitado"]:
		_formacion(col, titulo, boton, accion)
	var volver := Button.new()
	volver.text = boton
	volver.pressed.connect(accion)
	col.add_child(volver)
	if abandonar:
		var salir := Button.new()
		salir.text = "Abandonar sin registrar"
		salir.pressed.connect(func() -> void: abandonado.emit())
		col.add_child(salir)
	menu.show()
	volver.grab_focus()


func _formacion(col: VBoxContainer, titulo: String, boton: String, accion: Callable) -> void:
	var rotulo := Label.new()
	rotulo.text = "Cambios de tu club: %d / 3" % cambios.size()
	col.add_child(rotulo)
	if cambios.size() >= 3 or banco.is_empty():
		return
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	col.add_child(fila)
	var salen := OptionButton.new()
	salen.tooltip_text = "Jugador que sale"
	var entran := OptionButton.new()
	entran.tooltip_text = "Suplente que entra"
	for i in range(jugadores.size()):
		if jugadores[i].equipo == equipo_usuario:
			salen.add_item(jugadores[i].nombre, i)
	for i in range(banco.size()):
		entran.add_item(banco[i].nombre, i)
	fila.add_child(salen)
	fila.add_child(entran)
	var confirmar := Button.new()
	confirmar.text = "Confirmar cambio"
	confirmar.pressed.connect(func() -> void:
		_sustituir(salen.get_selected_id(), entran.get_selected_id())
		_menu(titulo, boton, accion, true))
	fila.add_child(confirmar)


func _sustituir(posicion: int, suplente: int) -> void:
	var sale := jugadores[posicion]
	var entra: Dictionary = banco.pop_at(suplente)
	cambios.append({"minuto": _minuto(), "sale": int(sale.id), "entra": int(entra.id)})
	sale.id = int(entra.id)
	sale.nombre = entra.nombre
	var media := 62.0 if entra.media == null else float(entra.media)
	sale.paso = 8.4 + clampf((media - 55.0) / 19.0, 0, 1.6)
	aviso.text = "Entra %s" % entra.nombre
