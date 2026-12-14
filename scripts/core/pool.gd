extends RefCounted
## Pool genérico de nodos: evita instanciar/destruir constantemente.

var _libres: Array = []
var _crear: Callable
var _padre: Node
var creados := 0

func _init(crear: Callable, padre: Node) -> void:
	_crear = crear
	_padre = padre

func obtener():
	var n
	if _libres.is_empty():
		n = _crear.call()
		_padre.add_child(n)
		creados += 1
	else:
		n = _libres.pop_back()
	n.visible = true
	n.process_mode = Node.PROCESS_MODE_INHERIT
	return n

func liberar(n) -> void:
	n.visible = false
	n.process_mode = Node.PROCESS_MODE_DISABLED
	_libres.append(n)

func libres() -> int:
	return _libres.size()
