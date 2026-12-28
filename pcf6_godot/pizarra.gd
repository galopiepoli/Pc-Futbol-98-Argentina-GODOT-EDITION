extends Control

signal elegido(indice: int)
signal movido(indice: int, fase: String, punto: Vector2)

const HIERBA := Color("317552")
const CLARO := Color("387e57")
const LINEA := Color("d6edda")
const PROPIO := Color("73e0ff")
const RIVAL := Color("ffd166")

var dibujo: Array = []
var rival: Array = []
var fase := "def"
var editable := false
var seleccionado := -1
var arrastrando := -1
var punto_arrastre := Vector2.ZERO
var cancha: Texture2D


func _ready() -> void:
	var ruta := "res://local_assets/manager/campo.png"
	if ResourceLoader.exists(ruta):
		cancha = load(ruta) as Texture2D
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if editable else Control.CURSOR_ARROW
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)


func _area() -> Rect2:
	var disponible := size - Vector2(30, 32)
	var ancho := minf(disponible.x, disponible.y * 1.65)
	var terreno := Vector2(ancho, ancho / 1.65)
	return Rect2((size - terreno) * 0.5, terreno)


func _punto(u: Vector2) -> Vector2:
	return _area().position + u * _area().size


func _coordenada(p: Vector2) -> Vector2:
	return ((p - _area().position) / _area().size).clamp(Vector2.ZERO, Vector2.ONE)


func _draw() -> void:
	var area := _area()
	if area.size.x <= 0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("101c28"))
	if cancha != null:
		draw_texture_rect(cancha, area, false)
	else:
		for i in range(12):
			var ancho := area.size.x / 12.0
			draw_rect(Rect2(area.position + Vector2(i * ancho, 0), Vector2(ancho, area.size.y)), CLARO if i % 2 == 0 else HIERBA)
		draw_rect(area, LINEA, false, 1.5)
		draw_line(_punto(Vector2(0.5, 0)), _punto(Vector2(0.5, 1)), LINEA, 1.5)
		draw_arc(area.get_center(), area.size.x * 0.077, 0, TAU, 40, LINEA, 1.5, true)
		for lado in [0.0, 0.84]:
			draw_rect(Rect2(_punto(Vector2(lado, 0.22)), area.size * Vector2(0.16, 0.56)), LINEA, false, 1.5)
	if seleccionado >= 0 and seleccionado < dibujo.size():
		var zona: Rect2 = dibujo[seleccionado].zona
		if arrastrando == seleccionado:
			zona = zona.expand(punto_arrastre)
		draw_rect(Rect2(_punto(zona.position), zona.size * area.size), Color(0.45, 0.88, 1.0, 0.19))
		draw_rect(Rect2(_punto(zona.position), zona.size * area.size), PROPIO, false, 1.2)
	_dibujar_equipo(rival, true)
	_dibujar_equipo(dibujo, false)


func _dibujar_equipo(equipo: Array, contrario: bool) -> void:
	for i in range(equipo.size()):
		var slot: Dictionary = equipo[i]
		var def: Vector2 = slot.def
		var ata: Vector2 = slot.ata
		if contrario:
			def = Vector2.ONE - def
			ata = Vector2.ONE - ata
		elif i == arrastrando:
			if fase == "def": def = punto_arrastre
			else: ata = punto_arrastre
		var d := _punto(def)
		var a := _punto(ata)
		var color := RIVAL if contrario else PROPIO
		if fase == "ambas" and d.distance_to(a) > 5:
			draw_line(d, a, color, 1.6, true)
			var frente := (a - d).normalized()
			draw_colored_polygon(PackedVector2Array([a, a - frente.rotated(0.5) * 8, a - frente.rotated(-0.5) * 8]), color)
		var centro := a if fase == "ata" else d
		var radio := 10.5 if i == seleccionado and not contrario else 9.0
		draw_circle(centro, radio + 1.5, Color("172332"), true, -1.0, true)
		draw_circle(centro, radio, color, true, -1.0, true)
		var jugador: Dictionary = slot.get("jugador", {})
		var texto := "—" if jugador.is_empty() else str(int(jugador.dorsal))
		var fuente := get_theme_default_font()
		var w := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(fuente, centro + Vector2(-w / 2.0, 4), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("122232"))


func _gui_input(evento: InputEvent) -> void:
	if not editable or not evento is InputEventMouse:
		return
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_RIGHT and evento.pressed:
		seleccionado = -1
		elegido.emit(-1)
		queue_redraw()
		return
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if evento.pressed:
			var mejor := 17.0
			var indice := -1
			for i in range(dibujo.size()):
				var d := _punto(dibujo[i].ata if fase == "ata" else dibujo[i].def).distance_to(evento.position)
				if d < mejor:
					mejor = d
					indice = i
			seleccionado = indice
			elegido.emit(indice)
			if indice >= 0 and fase != "ambas":
				arrastrando = indice
				punto_arrastre = dibujo[indice][fase]
		elif arrastrando >= 0:
			var indice := arrastrando
			arrastrando = -1
			if punto_arrastre.distance_to(dibujo[indice][fase]) > 0.002:
				movido.emit(indice, fase, punto_arrastre)
		queue_redraw()
		accept_event()
	elif evento is InputEventMouseMotion and arrastrando >= 0:
		punto_arrastre = _coordenada(evento.position)
		if dibujo[arrastrando].rol == 1:
			punto_arrastre.x = dibujo[arrastrando][fase].x
		queue_redraw()
		accept_event()
