extends RefCounted
## Altura del suelo que se ve. La colisión es una malla simplificada (error típico de 6 mm, 2 cm en un punto de cada diez);
## este mapa sale del propio escaneo, cada 2,5 cm, para que las suelas apoyen donde está dibujada la piedra.
## Lo genera medidas/suelo_fino.py. Si falta el archivo, o fuera de él, se usan rayos contra la colisión.

const RUTA := "res://datos/suelo_fino.res"
const VACIO := -32768
const CANTO := 240               # 12 cm entre muestras vecinas

var _a := PackedByteArray()
var _x0 := 0.0
var _z0 := 0.0
var _paso := 1.0
var _ancho := 0
var _alto := 0

func cargar() -> bool:
	if not ResourceLoader.exists(RUTA): return false
	var r: Resource = load(RUTA)
	if r == null or not r.has_meta("alturas"): return false
	_a = r.get_meta("alturas")
	_x0 = r.get_meta("x0")
	_z0 = r.get_meta("z0")
	_paso = r.get_meta("paso")
	_ancho = r.get_meta("ancho")
	_alto = r.get_meta("alto")
	if _a.size() != _ancho * _alto * 2:
		push_warning("suelo_fino.res no tiene el tamaño esperado; se usa la colisión")
		_ancho = 0
	return _ancho > 0

## Altura en metros, o NAN si ahí no hay dato
func altura(x: float, z: float) -> float:
	var u := (x - _x0) / _paso
	var v := (z - _z0) / _paso
	if u < 0.0 or v < 0.0: return NAN
	var i := int(u)
	var k := int(v)
	if i >= _ancho - 1 or k >= _alto - 1: return NAN
	u -= i
	v -= k
	var o := (k * _ancho + i) * 2
	var p := o + _ancho * 2
	var a := _a.decode_s16(o)
	var b := _a.decode_s16(o + 2)
	var c := _a.decode_s16(p)
	var d := _a.decode_s16(p + 2)
	if maxi(maxi(a, b), maxi(c, d)) - mini(mini(a, b), mini(c, d)) > CANTO:
		# junto a un hueco o en un canto vertical vale la esquina más próxima: a media altura no hay nada que pisar
		var e := (d if u > 0.5 else c) if v > 0.5 else (b if u > 0.5 else a)
		return NAN if e == VACIO else e * 0.0005
	return ((a * (1.0 - u) + b * u) * (1.0 - v) + (c * (1.0 - u) + d * u) * v) * 0.0005
