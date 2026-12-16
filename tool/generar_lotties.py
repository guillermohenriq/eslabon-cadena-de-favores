#!/usr/bin/env python3
"""Genera las animaciones Lottie de la app con los dos eslabones del logo.

Uso, desde la carpeta proyecto_final/:
    python3 tool/generar_lotties.py

Cada trazo tiene un nombre ('terracota', 'salvia', 'hueco'...). La app usa
esos nombres para cambiar el color según el tema (ver animacion_lottie.dart).
"""

import json
import math
from pathlib import Path

SALIDA = Path(__file__).resolve().parent.parent / 'assets' / 'lottie'

LADO = 200     # lienzo en píxeles
U = 28         # píxeles por "unidad de marca" (igual que generar_marca.py)
GROSOR = 0.62 * U
HUECO = 0.13 * U
TRAMO, MEDIO = 1.25, 0.5  # tramo recto y mitad del cruce
K = 0.5523     # constante para aproximar un cuarto de círculo con Bézier

COLORES = {
    'terracota': 'B4492F',
    'salvia': '2F5D50',
    'hueco': 'FBF5EE',   # del color del fondo: separa los eslabones
}


# ---------- Piezas básicas del formato Lottie ----------

def fijo(valor):
    return {'a': 0, 'k': valor}


def animado(*cuadros):
    """cuadros: (tiempo, valor). Entre uno y otro el movimiento es suave."""
    lista = []
    for i, (t, v) in enumerate(cuadros):
        v = v if isinstance(v, list) else [v]
        cuadro = {'t': t, 's': v}
        if i < len(cuadros) - 1:
            cuadro['o'] = {'x': [.4], 'y': [0]}
            cuadro['i'] = {'x': [.3], 'y': [1]}
        lista.append(cuadro)
    return {'a': 1, 'k': lista}


def lineal(t0, v0, t1, v1):
    """Velocidad constante, para que un bucle no dé tirones."""
    return {'a': 1, 'k': [
        {'t': t0, 's': [v0], 'o': {'x': [0], 'y': [0]}, 'i': {'x': [1], 'y': [1]}},
        {'t': t1, 's': [v1]},
    ]}


def trazo(nombre, grosor=GROSOR, opacidad=100, redondo=True):
    codigo = COLORES[nombre]
    rgb = [int(codigo[i:i + 2], 16) / 255 for i in (0, 2, 4)] + [1]
    punta = 2 if redondo else 1
    return {'ty': 'st', 'nm': nombre, 'c': fijo(rgb), 'o': fijo(opacidad),
            'w': fijo(grosor), 'lc': punta, 'lj': 2}


def recorte(inicio, fin, desfase=None):
    return {'ty': 'tm', 's': fijo(inicio), 'e': fijo(fin),
            'o': desfase or fijo(0), 'm': 1}


def grupo(nombre, *piezas):
    transformacion = {'ty': 'tr', 'p': fijo([0, 0]), 'a': fijo([0, 0]),
                      's': fijo([100, 100]), 'r': fijo(0), 'o': fijo(100)}
    return {'ty': 'gr', 'nm': nombre, 'it': [*piezas, transformacion]}


def capa(indice, nombre, formas, duracion, posicion=None, escala=None,
         opacidad=None, giro=-45):
    centro = [LADO / 2, LADO / 2, 0]
    return {'ddd': 0, 'ind': indice, 'ty': 4, 'nm': nombre, 'sr': 1, 'st': 0,
            'ip': 0, 'op': duracion, 'bm': 0, 'shapes': formas,
            'ks': {'o': opacidad or fijo(100), 'r': fijo(giro),
                   'p': posicion or fijo(centro), 'a': fijo([0, 0, 0]),
                   's': escala or fijo([100, 100, 100])}}


def guardar(nombre, capas, duracion):
    SALIDA.mkdir(parents=True, exist_ok=True)
    datos = {'v': '5.9.0', 'fr': 60, 'ip': 0, 'op': duracion, 'w': LADO,
             'h': LADO, 'nm': nombre, 'ddd': 0, 'assets': [], 'layers': capas}
    ruta = SALIDA / f'{nombre}.json'
    ruta.write_text(json.dumps(datos, separators=(',', ':')), encoding='utf-8')
    print(f'  assets/lottie/{ruta.name} ({ruta.stat().st_size / 1024:.1f} KB)')


# ---------- Geometría del eslabón ----------

def eslabon(izq, der):
    """Línea central de un eslabón: dos semicírculos unidos por rectas.

    Empieza en la mitad del extremo izquierdo y gira como el reloj.
    """
    v = [[izq - 1, 0], [izq, -1], [der, -1], [der + 1, 0], [der, 1], [izq, 1]]
    entra = [[0, K], [-K, 0], [0, 0], [0, -K], [K, 0], [0, 0]]
    sale = [[0, -K], [0, 0], [K, 0], [0, K], [0, 0], [-K, 0]]
    a_px = lambda puntos: [[x * U, y * U] for x, y in puntos]
    return {'ty': 'sh', 'ks': fijo({
        'c': True, 'v': a_px(v), 'i': a_px(entra), 'o': a_px(sale)})}


def tramo_cruce(cx, desde, recta):
    """Parte de un eslabón que pasa por encima del otro.

    Va por el extremo redondo, desde el ángulo `desde` (en grados) hasta 90°,
    y sigue `recta` unidades por el lado recto.
    """
    a, b = math.radians(desde), math.pi / 2
    largo = 4 / 3 * math.tan((b - a) / 4)
    p = lambda t: [(cx + math.cos(t)) * U, math.sin(t) * U]
    d = lambda t, s: [-math.sin(t) * largo * s * U, math.cos(t) * largo * s * U]
    return {'ty': 'sh', 'ks': fijo({
        'c': False, 'v': [p(a), p(b), [(cx - recta) * U, U]],
        'i': [[0, 0], d(b, -1), [0, 0]], 'o': [d(a, 1), [0, 0], [0, 0]]})}


ESLABON_A = eslabon(-MEDIO - TRAMO, -MEDIO)
ESLABON_B = eslabon(MEDIO, MEDIO + TRAMO)


# ---------- Animaciones ----------

def carga():
    """Un tramo recorre cada eslabón, en sentidos opuestos. Es un bucle."""
    fin = 96
    formas = [
        grupo('tramo a', ESLABON_A, recorte(0, 34, lineal(0, 0, fin, 360)),
              trazo('terracota')),
        grupo('tramo b', ESLABON_B, recorte(0, 34, lineal(0, 360, fin, 0)),
              trazo('salvia')),
        grupo('guia a', ESLABON_A, trazo('terracota', opacidad=18)),
        grupo('guia b', ESLABON_B, trazo('salvia', opacidad=18)),
    ]
    guardar('carga', [capa(1, 'eslabones', formas, fin)], fin)


def exito():
    """Los eslabones llegan de lados opuestos, se unen y saltan chispas."""
    fin, union, c = 90, 32, LADO / 2

    def llegada(signo):
        lejos = [c - 34 * signo, c + 34 * signo, 0]
        pasado = [c + 4 * signo, c - 4 * signo, 0]
        return animado((0, lejos), (union, pasado), (union + 14, [c, c, 0]))

    aparece = animado((0, 0), (14, 100))
    hueco = lambda: trazo('hueco', GROSOR + 2 * HUECO, redondo=False)
    # El eslabón A pasa por encima solo en uno de los dos cruces.
    cruce = [
        grupo('cruce', tramo_cruce(-MEDIO, -25, .9), trazo('terracota', redondo=False)),
        grupo('hueco cruce', tramo_cruce(-MEDIO, 25, .6), hueco()),
    ]
    b = [grupo('b', ESLABON_B, trazo('salvia')),
         grupo('hueco b', ESLABON_B, hueco())]
    a = [grupo('a', ESLABON_A, trazo('terracota'))]

    chispas = []
    for i in range(8):
        angulo = math.radians(i * 45 + 22.5)
        x, y = math.cos(angulo), math.sin(angulo)
        linea = {'ty': 'sh', 'ks': fijo({
            'c': False, 'v': [[x * 82, y * 82], [x * 97, y * 97]],
            'i': [[0, 0], [0, 0]], 'o': [[0, 0], [0, 0]]})}
        viaje = {'ty': 'tm', 'o': fijo(0), 'm': 1,
                 's': animado((union + 8, 0), (union + 30, 100)),
                 'e': animado((union, 0), (union + 18, 100))}
        color = 'terracota' if i % 2 else 'salvia'
        chispas.append(grupo(f'chispa {i}', linea, viaje, trazo(color, 5)))

    visible = animado((union - 1, 0), (union, 100))
    guardar('exito', [
        capa(1, 'chispas', chispas, fin, opacidad=visible, giro=0),
        capa(2, 'cruce', cruce, fin, llegada(1), opacidad=aparece),
        capa(3, 'eslabon b', b, fin, llegada(-1), opacidad=aparece),
        capa(4, 'eslabon a', a, fin, llegada(1), opacidad=aparece),
    ], fin)


def error():
    """La cadena está abierta: los eslabones se acercan, pero no se unen."""
    fin, c = 150, LADO / 2

    def intento(signo):
        lejos = [c - 13 * signo, c + 13 * signo, 0]
        cerca = [c - 3 * signo, c + 3 * signo, 0]
        rebote = [c - 17 * signo, c + 17 * signo, 0]
        return animado((0, lejos), (45, cerca), (62, rebote), (84, lejos),
                       (fin, lejos))

    # Se recorta el extremo que miraría al otro eslabón.
    a = [grupo('a', ESLABON_A, recorte(0, 78, fijo(220)), trazo('terracota'))]
    b = [grupo('b', ESLABON_B, recorte(0, 78, fijo(40)), trazo('salvia'))]
    guardar('error', [
        capa(1, 'eslabon a', a, fin, intento(1)),
        capa(2, 'eslabon b', b, fin, intento(-1)),
    ], fin)


def vacio():
    """Ondas que salen del centro; encima va el ícono de cada pantalla."""
    fin = 150
    circulo = {'ty': 'el', 'p': fijo([0, 0]), 's': fijo([180, 180])}
    capas = []
    for i, color in enumerate(('terracota', 'salvia')):
        inicio = i * 45
        capas.append(capa(
            i + 1, f'onda {i}', [grupo('onda', circulo, trazo(color, 5))], fin,
            escala=animado((inicio, [42, 42, 100]), (inicio + 100, [100, 100, 100])),
            opacidad=animado((inicio, 0), (inicio + 12, 60), (inicio + 100, 0)),
            giro=0))
    guardar('vacio', capas, fin)


if __name__ == '__main__':
    print('Generando las animaciones:')
    carga()
    exito()
    error()
    vacio()
