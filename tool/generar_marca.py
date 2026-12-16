#!/usr/bin/env python3
"""Genera los archivos de la marca Encarguitos a partir de una sola geometría.

Uso, desde la carpeta proyecto_final/:
    python3 tool/generar_marca.py
    dart run flutter_launcher_icons   # crea los íconos de Android, iOS, web...

Requiere pycairo (en Fedora: sudo dnf install python3-cairo).
"""

import math
from pathlib import Path

import cairo

RAIZ = Path(__file__).resolve().parent.parent
SALIDA = RAIZ / 'assets' / 'branding'


def hex_a_rgb(codigo):
    """'B4492F' -> (0.70, 0.28, 0.18), el formato de color que usa cairo."""
    return tuple(int(codigo[i:i + 2], 16) / 255 for i in (0, 2, 4))


# Paleta (la misma de lib/theme/app_theme.dart).
TERRACOTA = hex_a_rgb('B4492F')
SALVIA = hex_a_rgb('2F5D50')
CREMA = hex_a_rgb('FBF5EE')
# Tonos más claros para que el logo se lea sobre el fondo oscuro de la app.
TERRACOTA_CLARA = hex_a_rgb('EE8E74')
SALVIA_CLARA = hex_a_rgb('84BCAA')
BLANCO = (1, 1, 1)

# Geometría en "unidades de marca": 1 unidad = radio de los extremos.
RADIO = 1.0     # radio de cada extremo, medido al centro del trazo
GROSOR = 0.62   # grosor del trazo
TRAMO = 1.25    # largo del tramo recto de cada eslabón
CRUCE = 1.0     # distancia entre los dos extremos que se entrelazan
HUECO = 0.13    # separación que muestra qué eslabón pasa por encima
ANGULO = -math.pi / 4  # 45°, subiendo hacia la derecha
RADIO_CORTE = GROSOR * 1.35  # zona alrededor de cada cruce donde se corta

# Distancia del centro a la punta más lejana (sirve para dar margen).
ALCANCE = CRUCE / 2 + TRAMO + RADIO + GROSOR / 2
# Lado del cuadrado que contiene la marca ya girada a 45°.
LADO_GIRADA = (CRUCE + 2 * TRAMO) / math.sqrt(2) + 2 * RADIO + GROSOR


def _estadio(ctx, centro_izq, centro_der):
    """Traza la línea central de un eslabón: dos semicírculos unidos."""
    ctx.new_path()
    ctx.move_to(centro_izq, -RADIO)
    ctx.line_to(centro_der, -RADIO)
    ctx.arc(centro_der, 0, RADIO, -math.pi / 2, math.pi / 2)
    ctx.line_to(centro_izq, RADIO)
    ctx.arc(centro_izq, 0, RADIO, math.pi / 2, 3 * math.pi / 2)
    ctx.close_path()


def _eslabon(ctx, propio, color, otro, cruce):
    """Pinta un eslabón y le abre un hueco donde el otro le pasa por encima."""
    ctx.push_group()
    ctx.set_source_rgb(*color)
    ctx.set_line_width(GROSOR)
    _estadio(ctx, *propio)
    ctx.stroke()

    ctx.save()
    ctx.arc(cruce[0], cruce[1], RADIO_CORTE, 0, 2 * math.pi)
    ctx.clip()
    ctx.set_operator(cairo.OPERATOR_CLEAR)
    ctx.set_line_width(GROSOR + 2 * HUECO)
    _estadio(ctx, *otro)
    ctx.stroke()
    ctx.restore()

    ctx.pop_group_to_source()
    ctx.paint()


def dibujar_marca(ctx, cx, cy, escala, color_a, color_b):
    """Dibuja los dos eslabones entrelazados con su centro en (cx, cy).

    `escala` son los píxeles que mide una unidad de marca.
    """
    medio = CRUCE / 2
    eslabon_a = (-medio - TRAMO, -medio)  # centros de sus dos extremos
    eslabon_b = (medio, medio + TRAMO)
    # Los extremos que se entrelazan se cruzan en dos puntos:
    # en uno pasa por encima A y en el otro pasa por encima B.
    altura = math.sqrt(RADIO ** 2 - medio ** 2)
    a_encima = (0, altura)
    b_encima = (0, -altura)

    ctx.save()
    ctx.translate(cx, cy)
    ctx.rotate(ANGULO)
    ctx.scale(escala, escala)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)
    _eslabon(ctx, eslabon_a, color_a, otro=eslabon_b, cruce=b_encima)
    _eslabon(ctx, eslabon_b, color_b, otro=eslabon_a, cruce=a_encima)
    ctx.restore()


def _guardar(nombre, lado, escala, color_a, color_b, fondo=None):
    superficie = cairo.ImageSurface(cairo.FORMAT_ARGB32, lado, lado)
    ctx = cairo.Context(superficie)
    if fondo is not None:
        ctx.set_source_rgb(*fondo)
        ctx.paint()
    dibujar_marca(ctx, lado / 2, lado / 2, escala, color_a, color_b)
    ruta = SALIDA / nombre
    superficie.write_to_png(str(ruta))
    print(f'  {ruta.relative_to(RAIZ)}')


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    print('Generando la marca Encarguitos:')

    # Ícono principal (iOS, web, Windows, macOS y Android antiguo):
    # fondo crema y la marca ocupando ~66% del ancho (así también cabe
    # en la zona segura de los íconos "maskable" de la web: 80% del radio).
    escala_icono = 1024 * .66 / LADO_GIRADA
    assert ALCANCE * escala_icono < 512 * .8, 'se sale de la zona segura web'
    _guardar('icono_app.png', 1024, escala_icono,
             TERRACOTA, SALVIA, fondo=CREMA)

    # Ícono adaptable de Android: el sistema recorta un círculo o
    # "squircle" de 72/108 del lienzo, y todo debe caber en la zona
    # segura de 66/108. El fondo crema se pone en pubspec.yaml.
    visible = 1024 * 72 / 108
    escala_adaptable = visible * .66 / LADO_GIRADA
    assert ALCANCE * escala_adaptable < 1024 * 33 / 108, 'se sale de la zona segura'
    _guardar('icono_adaptable_frente.png', 1024, escala_adaptable,
             TERRACOTA, SALVIA)
    # Versión de un solo color para los íconos temáticos de Android 13+.
    _guardar('icono_monocromo.png', 1024, escala_adaptable, BLANCO, BLANCO)

    # Logo dentro de la app, con fondo transparente.
    escala_logo = 512 * .96 / LADO_GIRADA
    _guardar('logo_claro.png', 512, escala_logo, TERRACOTA, SALVIA)
    _guardar('logo_oscuro.png', 512, escala_logo, TERRACOTA_CLARA, SALVIA_CLARA)


if __name__ == '__main__':
    main()
