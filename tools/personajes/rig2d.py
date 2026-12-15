# 1.1: ensambla en reposo los Animon "solo de combate" del cliente (rigs 2D de Unity: un GameObject con SpriteRenderers
# colgados de huesos). No inventa ninguna animación: dibuja las piezas originales en su sitio, una sola imagen por vista.
import math, UnityPy
from PIL import Image
B = '/home/claude/game/LumenTale Memories of Trey/LumenTale Memories of Trey_Data/StreamingAssets/aa/StandaloneWindows64/'

def _matriz(t):
    """Transform de Unity -> (a, b, c, d, tx, ty) 2D local (escala, giro Z, posición)"""
    p = t.m_LocalPosition; s = t.m_LocalScale; q = t.m_LocalRotation
    ang = 2.0 * math.atan2(q.z, q.w)
    ca, sa = math.cos(ang), math.sin(ang)
    return (ca * s.x, sa * s.x, -sa * s.y, ca * s.y, p.x, p.y)

def _mul(m, n):
    a, b, c, d, tx, ty = m; e, f, g, h, ux, uy = n
    return (a * e + c * f, b * e + d * f, a * g + c * h, b * g + d * h, a * ux + c * uy + tx, b * ux + d * uy + ty)

def ensamblar(id_, vista='Front', px=100.0):
    env = UnityPy.load(B + 'team17_animon_assets_%s.bundle' % id_, B + 'team17_animon_textures_assets_%s.bundle' % id_)
    gos = {}; trans = {}
    for o in env.objects:
        if o.type.name == 'GameObject': gos[o.path_id] = o.read()
        elif o.type.name == 'Transform': trans[o.path_id] = o.read()
    # raíz de la vista pedida (B_<Nombre>_Front / _Back)
    raiz = None
    for g in gos.values():
        n = g.m_Name.lower()
        if n in (('b_%s_%s' % (id_, vista)).lower(), ('%s_%s' % (id_, vista)).lower()):
            raiz = g
    if raiz is None:   # variantes (Majetsune-G / -P): la primera vista que termine en _Front / _Back
        for g in sorted(gos.values(), key=lambda x: x.m_Name):
            n = g.m_Name.lower()
            if n.startswith('b_') and n.endswith('_' + vista.lower()) and id_ in n:
                raiz = g
                break
    if raiz is None:
        return None
    def tr_de(g):
        for c in g.m_Component:
            r = c.component.read() if hasattr(c, 'component') else c.read()
            if r.__class__.__name__ == 'Transform': return r
    partes = []
    def bajar(t, mat, prof):
        m = _mul(mat, _matriz(t))
        g = t.m_GameObject.read()
        for c in g.m_Component:
            r = c.component.read() if hasattr(c, 'component') else c.read()
            if r.__class__.__name__ == 'SpriteRenderer' and r.m_Enabled and r.m_Sprite.path_id != 0:
                partes.append((int(r.m_SortingOrder), t.m_LocalPosition.z, len(partes), m, r))
        for h in t.m_Children:
            bajar(h.read(), m, prof + 1)
    t0 = tr_de(raiz)
    bajar(t0, (1, 0, 0, 1, 0, 0), 0)
    partes.sort(key=lambda x: (x[0], -x[1], x[2]))
    lienzo = Image.new('RGBA', (int(px * 16), int(px * 16)), (0, 0, 0, 0))
    cx, cy = lienzo.width / 2, lienzo.height * 0.6
    for orden, z, i, m, r in partes:
        sp = r.m_Sprite.read()
        tx_ = sp.m_RD.texture.read().image
        rc = sp.m_RD.textureRect
        im = tx_.crop((int(round(rc.x)), tx_.height - int(round(rc.y + rc.height)), int(round(rc.x + rc.width)), tx_.height - int(round(rc.y))))
        if im.width == 0 or im.height == 0: continue
        w, h = im.size
        ppu = sp.m_PixelsToUnits or 100.0
        pv = sp.m_Pivot
        if r.m_FlipX: im = im.transpose(Image.FLIP_LEFT_RIGHT)
        if r.m_FlipY: im = im.transpose(Image.FLIP_TOP_BOTTOM)
        # píxel de imagen (u, v desde arriba) -> unidades locales: x=(u-pvx*w)/ppu, y=((1-pvy)*h-v)/ppu
        pvx, pvy = pv.x * w, (1 - pv.y) * h
        a, b, c, d, tx, ty = m
        k = px
        # destino (X, Y pantalla) = (cx + k*wx, cy - k*wy); wx=a*lx+c*ly+tx, wy=b*lx+d*ly+ty
        # inversa para PIL: de destino a origen
        A = k * a / ppu; Bc = k * c / ppu * -1; Dd = k * b / ppu * -1; E = k * d / ppu
        # lx=(u-pvx)/ppu, ly=(pvy-v)/ppu
        # X = cx + k*(a*lx + c*ly + tx) ; Y = cy - k*(b*lx + d*ly + ty)
        M = [[k * a / ppu, -k * c / ppu, cx + k * (tx - a * pvx / ppu + c * pvy / ppu)],
             [-k * b / ppu, k * d / ppu, cy - k * (ty - b * pvx / ppu + d * pvy / ppu)]]
        # PIL transform espera la matriz inversa (destino -> origen)
        det = M[0][0] * M[1][1] - M[0][1] * M[1][0]
        if abs(det) < 1e-9: continue
        i00, i01 = M[1][1] / det, -M[0][1] / det
        i10, i11 = -M[1][0] / det, M[0][0] / det
        i02 = -(i00 * M[0][2] + i01 * M[1][2]); i12 = -(i10 * M[0][2] + i11 * M[1][2])
        capa = im.convert('RGBA').transform(lienzo.size, Image.AFFINE, (i00, i01, i02, i10, i11, i12), resample=Image.BICUBIC)
        col = r.m_Color
        if col is not None and (col.r, col.g, col.b, col.a) != (1, 1, 1, 1):
            px_ = capa.split(); capa = Image.merge('RGBA', (px_[0].point(lambda v: int(v * col.r)), px_[1].point(lambda v: int(v * col.g)), px_[2].point(lambda v: int(v * col.b)), px_[3].point(lambda v: int(v * col.a))))
        lienzo.alpha_composite(capa)
    bb = lienzo.getbbox()
    return lienzo.crop(bb) if bb else None

if __name__ == '__main__':
    import sys
    for n in sys.argv[1:]:
        for v in ('Front', 'Back'):
            im = ensamblar(n, v)
            print(n, v, im.size if im else None)
            if im: im.save('/tmp/rig_%s_%s.png' % (n, v))
