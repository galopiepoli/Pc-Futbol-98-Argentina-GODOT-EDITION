extends Node3D

const Cancha = preload("res://cancha.gd")

var evento: Dictionary
var duracion := 3.0
var tiempo := 0.0
var inicio: Vector2
var destino: Vector2
var giro := 1.0
var jugador: MeshInstance3D
var arquero: MeshInstance3D
var balon: MeshInstance3D


func _ready() -> void:
	inicio = evento.trayecto[0]
	destino = evento.trayecto[1]
	giro = 1.0 if evento.lado == 0 else -1.0
	var cancha := Cancha.new()
	add_child(cancha)
	cancha.construir()
	var cuerpo := CapsuleMesh.new()
	cuerpo.radius = 0.42
	cuerpo.height = 2.1
	jugador = Cancha.objeto(self, cuerpo, Vector3.ZERO, Cancha.material(Color("479ae7") if giro > 0 else Color("ee783b")))
	arquero = Cancha.objeto(self, cuerpo, Vector3.ZERO, Cancha.material(Color("f3cd63")))
	var bola := SphereMesh.new()
	bola.radius = 0.29
	bola.height = 0.58
	balon = Cancha.objeto(self, bola, Vector3.ZERO, Cancha.material(Color.WHITE))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = 31
	add_child(cam)
	cam.look_at_from_position(Vector3(inicio.x - giro * 13, 18, inicio.y + giro * 17), Vector3((inicio.x + destino.x) * 0.5, 0, inicio.y * 0.45))
	cam.make_current()
	_process(0.0)


func _process(delta: float) -> void:
	tiempo = fmod(tiempo + delta, duracion)
	var aproximacion := clampf(tiempo / 0.85, 0.0, 1.0)
	var golpe := clampf((tiempo - 0.85) / 1.05, 0.0, 1.0)
	var remate := inicio.lerp(destino, golpe)
	jugador.position = Vector3(inicio.x - giro * (2.1 - aproximacion * 1.6), 1.06, inicio.y)
	balon.position = Vector3(remate.x, 0.32 + sin(golpe * PI) * 1.7, remate.y)
	arquero.position = Vector3(giro * (44.8 - golpe * 0.6), 1.06, clampf(destino.y * (0.3 + golpe * 0.64), -4.0, 4.0))
