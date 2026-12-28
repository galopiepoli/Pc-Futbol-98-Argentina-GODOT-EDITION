extends RefCounted

const PRECIO_MIN := 4
const PRECIO_MAX := 40
const PRECIO_INICIAL := 14
const CIERRE := 15
const PLANTEL_MIN := 16
const PLANTEL_MAX := 32

var planteles: Dictionary = {}
var caja: Dictionary = {}
var entradas: Dictionary = {}
var movimientos: Dictionary = {}
var aforos: Dictionary = {}


func iniciar(clubes: Dictionary) -> void:
	for id: int in clubes:
		var club: Dictionary = clubes[id]
		var aforo := int(club.get("aforo", 24000))
		aforos[id] = aforo if aforo > 0 else 24000
		planteles[id] = club.jugadores.duplicate(true)
		for jugador: Dictionary in planteles[id]:
			jugador["origen"] = id
			jugador["sueldo"] = sueldo_base(jugador)
			jugador["contrato"] = 1
		caja[id] = int(aforos[id]) * 36 + 420000
		entradas[id] = PRECIO_INICIAL
		movimientos[id] = []


static func sueldo_base(jugador: Dictionary) -> int:
	return 1200 + roundi(pow(maxf(_media(jugador) - 35.0, 0.0), 1.4) * 11.0)


static func _media(jugador: Dictionary) -> float:
	return 62.0 if jugador.media == null else float(jugador.media)


func jugador(club: int, id: int) -> Dictionary:
	for j: Dictionary in planteles[club]:
		if int(j.id) == id:
			return j
	return {}


func club_actual(origen: int, id: int) -> int:
	for club: int in planteles:
		var j := jugador(club, id)
		if not j.is_empty() and int(j.origen) == origen:
			return club
	return origen


func puede_sacar(club: int, j: Dictionary) -> bool:
	if j.is_empty() or planteles[club].size() <= PLANTEL_MIN:
		return false
	if int(j.puesto) != 1:
		return true
	return planteles[club].filter(func(p: Dictionary) -> bool: return int(p.puesto) == 1).size() > 1


func precio_pedido(j: Dictionary) -> int:
	var titular := int(j.orden) > 0 and int(j.orden) <= 11
	return roundi((56000.0 + pow(maxf(_media(j) - 40.0, 0.0), 2) * 310.0) * (1.48 if titular else 1.0) / 1000.0) * 1000


func cotizacion_venta(vendedor: int, j: Dictionary) -> Dictionary:
	if not puede_sacar(vendedor, j):
		return {}
	var oferta := roundi(precio_pedido(j) * 0.66 / 1000.0) * 1000
	var comprador := 0
	for id: int in planteles:
		if id != vendedor and caja[id] > oferta + 100000 and planteles[id].size() < PLANTEL_MAX \
				and jugador(id, int(j.id)).is_empty() and (comprador == 0 or caja[id] > caja[comprador]):
			comprador = id
	return {"comprador": comprador, "importe": oferta} if comprador != 0 else {}


func comprar(destino: int, origen: int, id: int, importe: int, sueldo: int, contrato: int, fecha: int) -> String:
	if not mercado_abierto(fecha):
		return "El mercado está cerrado."
	if origen == destino or not planteles.has(origen):
		return "El club de origen no está disponible."
	var j := jugador(origen, id)
	if not puede_sacar(origen, j):
		return "El club necesita conservar a ese jugador."
	if not jugador(destino, id).is_empty() or planteles[destino].size() >= PLANTEL_MAX:
		return "No hay lugar para incorporar a ese jugador."
	if importe < precio_pedido(j):
		return "El club rechazó la oferta de traspaso."
	if sueldo < int(j.sueldo) or contrato < 1:
		return "El jugador rechazó las condiciones del contrato."
	if caja[destino] < importe + sueldo:
		return "No alcanza el saldo para el traspaso y el primer sueldo."
	_transferir(origen, destino, j, importe, sueldo, contrato, fecha)
	return ""


func vender(origen: int, id: int, fecha: int) -> String:
	if not mercado_abierto(fecha):
		return "El mercado está cerrado."
	var j := jugador(origen, id)
	var trato := cotizacion_venta(origen, j)
	if trato.is_empty():
		return "No hay una oferta válida para ese jugador."
	_transferir(origen, trato.comprador, j, trato.importe, int(j.sueldo), int(j.contrato), fecha)
	return ""


static func mercado_abierto(fecha: int) -> bool:
	return fecha >= 0 and fecha < 38 and fecha % 19 < CIERRE


func _transferir(origen: int, destino: int, j: Dictionary, importe: int, sueldo: int, contrato: int, fecha: int) -> void:
	planteles[origen].erase(j)
	var copia := j.duplicate()
	copia.sueldo = sueldo
	copia.contrato = contrato
	# An incoming player starts as a reserve; the manager can change the once.
	copia.orden = 90
	var ocupados: Array = planteles[destino].map(func(p: Dictionary) -> int: return int(p.dorsal))
	if int(copia.dorsal) in ocupados:
		for dorsal in range(1, 100):
			if dorsal not in ocupados:
				copia.dorsal = dorsal
				break
	planteles[destino].append(copia)
	_asentar(origen, fecha, "Venta · " + j.nombre, importe)
	_asentar(destino, fecha, "Fichaje · " + j.nombre, -importe)


func nomina(id: int) -> int:
	var total := 0
	for j: Dictionary in planteles[id]:
		total += int(j.sueldo)
	return total


func asistencia(id: int, precio: int, puntos: int, jugados: int) -> int:
	var rendimiento := float(puntos) / maxi(jugados, 1) if jugados > 0 else 1.4
	var ocupacion := clampf(0.69 + (rendimiento - 1.4) * 0.085 - (precio - 14) * 0.017, 0.20, 0.98)
	return roundi(aforos[id] * ocupacion)


func liquidar(fecha: int, partidos: Array, tabla: Dictionary) -> void:
	for partido: Dictionary in partidos:
		var local: int = partido.local
		var visitante: int = partido.visitante
		var precio: int = entradas[local]
		var fila: Dictionary = tabla[local]
		var publico := asistencia(local, precio, int(fila.pts), int(fila.pj))
		_asentar(local, fecha, "Taquilla · %d entradas" % publico, publico * precio)
		_asentar(local, fecha, "Estadio y organización", -(19000 + int(aforos[local]) * 2))
		for id: int in [local, visitante]:
			_asentar(id, fecha, "Derechos de TV", 55000 + int(aforos[id]))
			_asentar(id, fecha, "Sueldos del plantel", -nomina(id))
		if partido.gl != partido.gv:
			_asentar(local if partido.gl > partido.gv else visitante, fecha, "Prima por victoria", -18000)


func _asentar(id: int, fecha: int, concepto: String, importe: int) -> void:
	caja[id] += importe
	movimientos[id].append({"fecha": fecha + 1, "concepto": concepto, "importe": importe, "saldo": caja[id]})
