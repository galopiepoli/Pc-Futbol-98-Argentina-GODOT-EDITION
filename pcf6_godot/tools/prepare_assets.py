#!/usr/bin/env python3
"""Prepare local Godot assets from the readable containers of a mounted CD."""

import argparse
import io
import json
import math
import struct
import sys
from pathlib import Path

from PIL import Image


PROJECT = Path(__file__).resolve().parents[1]


def read_members(path, index):
    data = path.read_bytes()
    if data[:1] != b'\x01':
        raise ValueError(f'Expected a readable PKF: {path}')
    return {name: data[offset:offset + size] for name, (offset, size) in index.entries(data).items()}


def palette(data):
    if data[:4] != b'RIFF' or data[8:16] != b'PAL data':
        raise ValueError('Invalid RIFF PAL')
    count = struct.unpack_from('<H', data, 22)[0]
    if count != 256 or len(data) < 24 + 4 * count:
        raise ValueError('Expected a 256-color palette')
    return [color for i in range(24, 24 + 4 * count, 4) for color in data[i:i + 3]]


def bitmap(data, colors):
    header = struct.unpack_from('<I', data, 14)[0]
    if header == 12:
        width, height, planes, bits = struct.unpack_from('<HHHH', data, 18)
    elif header >= 40:
        width, height, planes, bits = struct.unpack_from('<iiHH', data, 18)
    else:
        raise ValueError(f'Unsupported bitmap header: {header}')
    if not (0 < width <= 4096 and 0 < abs(height) <= 4096 and planes == 1):
        raise ValueError(f'Invalid bitmap dimensions: {width} × {height}')
    offset = struct.unpack_from('<I', data, 10)[0]
    stride = ((width * bits + 31) // 32) * 4
    size = stride * abs(height)
    palette_bytes = (3 if header == 12 else 4) * (1 << bits) if bits <= 8 else 0
    if data[:2] == b'BM' and offset >= 14 + header + palette_bytes and offset + size <= len(data):
        with Image.open(io.BytesIO(data)) as image:
            return image.convert('RGB')
    if bits != 8:
        raise ValueError('Expected an indexed bitmap without an embedded palette')
    pixels = data[14 + header:14 + header + size].ljust(size, b'\0')
    image = Image.frombytes('P', (width, abs(height)), pixels, 'raw', 'P', stride, -1 if height > 0 else 1)
    image.putpalette(colors)
    return image


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--cd-root', type=Path, required=True)
    cli.add_argument('--houdini', type=Path, required=True)
    cli.add_argument('--output', type=Path, default=PROJECT / 'local_assets')
    args = cli.parse_args()
    sys.path.insert(0, str(args.houdini / 'engine'))
    from houdini_engine import tactics
    from houdini_engine.formats import equipos_pkf, textos_pkf

    members = read_members(args.cd_root / 'DBDAT/EQ003003.PKF', textos_pkf)
    equipos = [equipos_pkf.parse(blob, name) for name, blob in members.items() if name.endswith('.DBC')]
    teams = [team for ficha in equipos for team in ficha.teams]
    dat = read_members(args.cd_root / 'DAT.PKF', textos_pkf)
    recursos = read_members(args.cd_root / 'RECURSOS.PKF', textos_pkf)
    menu = bitmap(recursos['FONDO_MENU.BMP'], palette(dat['MENU.PAL']))
    export_matchday(args.output, teams, menu)
    export_formations(args.output, equipos, equipos_pkf, tactics)
    export_simulator(args.cd_root, args.output, textos_pkf)
    export_manager(args.cd_root, args.output, textos_pkf, dat)


def export_matchday(output, teams, menu):
    # Apertura 98 participants, mapped to the IDs observed in this edition's team records.
    ids = (1607, 1633, 1816, 1521, 1742, 1580, 1804, 1850, 1594, 1731,
           1530, 1849, 1548, 1818, 2025, 2142, 1825, 1759, 1699, 1506)
    by_id = {team.pointer: team for team in teams if team.country == 3}
    if not all(i in by_id and len(by_id[i].players) >= 11 for i in ids):
        raise ValueError('Missing a club or its squad in the Apertura 98 data.')
    output.mkdir(parents=True, exist_ok=True)
    menu.save(output / 'menu.png')
    clubs = []
    for club_id in ids:
        team = by_id[club_id]
        players = []
        for player in team.players:
            ratings = player.ratings
            players.append({
                'id': player.pointer, 'nombre': player.short_name, 'dorsal': player.number,
                'puesto': player.demarcations[0], 'orden': player.lineup_position,
                'roles': [rol for rol in player.demarcations if 1 <= rol <= 18],
                'media': round(sum(ratings) / len(ratings), 1) if ratings and any(ratings) else None,
            })
        clubs.append({'id': club_id, 'nombre': team.short_name, 'estadio': team.stadium,
                      'entrenador': team.coach_short, 'aforo': team.capacity,
                      'socios': team.members, 'presupuesto_juego': team.budget_game,
                      'jugadores': players})
    clubs.sort(key=lambda club: club['nombre'].casefold())
    (output / 'clubes.json').write_text(json.dumps(clubs, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(f'{len(clubs)} clubes · {sum(len(club["jugadores"]) for club in clubs)} jugadores')


def export_formations(output, equipos, parser, tactics):
    def positions(shape, roles):
        if len(shape) != 11:
            return []
        if any(not (0 <= p['dx'] <= 1.1 and 0 <= p['ax'] <= 1.1 and
                    0 <= p['dy'] <= 1.1 and 0 <= p['ay'] <= 1.1) for p in shape):
            return []
        return [{'rol': int(rol), 'def': [p['dx'], p['dy']], 'ata': [p['ax'], p['ay']],
                 'zona': [p['zone']['x'] / tactics.X_MAX, p['zone']['y'] / tactics.Y_MAX,
                          p['zone']['w'] / tactics.X_MAX, p['zone']['h'] / tactics.Y_MAX]}
                for p, rol in zip(shape, roles, strict=True)]

    defaults = {}
    for ficha in equipos:
        for team in ficha.teams:
            if team.country != 3:
                continue
            shape = parser.get_tactic_shape(ficha, team)
            if not shape:
                continue
            lineup = {p.lineup_position: p.demarcations[0] for p in team.players if 1 <= p.lineup_position <= 11}
            if len(lineup) == 11:
                roles = [lineup.get(i, 0) for i in range(1, 12)]
            else:
                roles = [1] + tactics.infer_demarcations(shape)
            if len(roles) == 11 and (slots := positions(shape, roles)):
                defaults[str(team.pointer)] = slots

    presets = {}
    for nombre in parser.tactic_preset_names():
        if nombre != 'Por defecto' and (shape := tactics.preset_shape(nombre)):
            if slots := positions(shape, [p['dem'] for p in shape]):
                presets[nombre] = slots
    if not presets:
        raise ValueError('No se encontró ninguna táctica predefinida legible.')
    (output / 'formaciones.json').write_text(json.dumps({'predefinidas': presets, 'clubes': defaults}, ensure_ascii=False) + '\n', encoding='utf-8')
    print(f'{len(presets)} formaciones de referencia · {len(defaults)} dibujos argentinos del CD')


def export_simulator(cd, output, index):
    graficos = read_members(cd / 'INFOFUT/INFOGRAF.PKF', index)
    simulador = read_members(cd / 'SIMULDAT.PKF', index)
    destino = output / 'simulador'
    destino.mkdir(exist_ok=True)
    for nombre in ('CONRESUL', 'CONRESUM', 'CONHIGH', 'CONVISIO', 'CONINTER'):
        with Image.open(io.BytesIO(graficos[nombre + '.GIF'])) as icono:
            icono.convert('RGBA').save(destino / (nombre.lower() + '.png'))
    colores = palette(simulador['0.PAL'])
    for nombre in ('0HIERBA1', '0HIERBA2'):
        imagen = bitmap(simulador[nombre + '.BMP'], colores)
        imagen.convert('RGB').save(destino / (nombre.lower() + '.png'))
    def trayectoria(nombre):
        data = simulador[nombre]
        if len(data) != 32244 or data[:4] != b'\xfe\xff\x7f\xff':
            raise ValueError(f'Trayectoria P3D no reconocida: {nombre}')
        return list(struct.iter_unpack('<3f', data[444:]))

    cam = trayectoria('3CAMARA.P3D')
    objetivo = trayectoria('3TARGET.P3D')
    tramos = [[]]
    # Keep the longest continuous segment instead of the padding or invalid samples.
    for i in range(0, len(cam), 12):
        a, b = cam[i], objetivo[i]
        if not all(math.isfinite(n) and abs(n) < 120 for n in a + b) or a[2] < 1 or math.dist(a, b) < 1:
            if tramos[-1]:
                tramos.append([])
            continue
        if tramos[-1] and any(math.dist(p, q) > 12 for p, q in zip((a, b), tramos[-1][-1], strict=True)):
            tramos.append([])
        tramos[-1].append([[round(n, 4) for n in p] for p in (a, b)])
    claves = max(tramos, key=len)
    if len(claves) >= 2:
        (destino / 'recorrido.json').write_text(json.dumps(claves) + '\n', encoding='utf-8')
    print(f'SIMULDAT.PKF: {len(simulador)} entradas legibles; iconos y césped original importados.')


def export_manager(cd, output, index, dat):
    archivo = read_members(cd / 'RC_DBASE.PKF', index)
    manager = read_members(cd / 'IMG.PKF', index)
    destino = output / 'manager'
    destino.mkdir(exist_ok=True)
    base = palette(dat['DBASE.PAL'])
    pal = palette(dat['MANAGER.PAL'])
    campo = bitmap(archivo['CAMPO.BMP'], base).convert('RGB')
    campo.transpose(Image.Transpose.ROTATE_90).save(destino / 'campo.png')
    for nombre, destino_nombre in [('TACTICAS_ON.BMP', 'tacticas'), ('VERRIVAL_ON.BMP', 'rival'), ('ALINEACION_ON.BMP', 'alineacion')]:
        imagen = bitmap(manager[nombre], pal).convert('RGB')
        imagen.save(destino / f'{destino_nombre}.png')
    print('Manager: campo de tácticas y botones de alineación, tácticas y rival importados.')


if __name__ == '__main__':
    main()
