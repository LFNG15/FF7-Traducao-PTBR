"""Gera o patch da tradução PT-BR de FINAL FANTASY VII (Steam).

O patch guarda só as diferenças entre os arquivos originais do jogo e os
traduzidos. Nenhum arquivo do jogo vai no pacote: o instalador lê os
arquivos do próprio jogador e aplica as diferenças.

Para os campos do flevel.lgp (comprimidos em LZSS), a diferença é feita
sobre o conteúdo descomprimido; o instalador descomprime o original,
aplica o patch e comprime de novo com o mesmo algoritmo usado no build,
o que reproduz o arquivo traduzido byte a byte.

Uso:
    python -I gerar_patch.py PASTA_ORIGINAIS PASTA_TRADUZIDOS SAIDA.ptbr
"""
import gzip
import hashlib
import os
import struct
import sys
from multiprocessing import Pool

FILES = [
    ('ff7/resources/ff7_1.02/ff7_en', 'raw'),
    ('ff7/workingdir/data/field/flevel.lgp', 'lgp'),
    ('ff7/workingdir/data/lang-en/battle/scene.bin', 'raw'),
    ('ff7/workingdir/data/lang-en/kernel/kernel2.bin', 'raw'),
    ('ff7/workingdir/data/wm/world_us.lgp', 'lgp'),
]

BLOCK = 8


# ---------------- LGP / LZSS (mesmo formato do build) ----------------
def lgp_entries(d):
    assert d[2:12] == b'SQUARESOFT'
    n = struct.unpack_from('<I', d, 12)[0]
    out = []
    for i in range(n):
        o = 16 + 27 * i
        name = d[o:o + 20].split(b'\0')[0].decode('latin1')
        off = struct.unpack_from('<I', d, o + 20)[0]
        ln = struct.unpack_from('<I', d, off + 20)[0]
        out.append((name, d[off + 24:off + 24 + ln]))
    return out


def lzss_decompress(d):
    clen = struct.unpack_from('<I', d, 0)[0]
    src = d[4:4 + clen]
    out = bytearray()
    i = 0
    n = len(src)
    while i < n:
        ctrl = src[i]
        i += 1
        for b in range(8):
            if i >= n:
                break
            if ctrl & (1 << b):
                out.append(src[i])
                i += 1
            else:
                if i + 1 >= n:
                    i = n
                    break
                b1 = src[i]
                b2 = src[i + 1]
                i += 2
                ln = (b2 & 0x0F) + 3
                tail = len(out)
                real = tail - ((tail - 18 - (b1 | ((b2 & 0xF0) << 4))) & 0xFFF)
                if real >= 0 and real + ln <= tail:
                    out += out[real:real + ln]
                else:
                    for k in range(ln):
                        p = real + k
                        out.append(out[p] if p >= 0 else 0)
    return bytes(out)


# ---------------- delta ----------------
def varint(n):
    out = bytearray()
    while True:
        b = n & 0x7F
        n >>= 7
        if n:
            out.append(b | 0x80)
        else:
            out.append(b)
            return bytes(out)


def delta(src, dst):
    """Lista de operações COPY (do original) e ADD (bytes novos)."""
    ops = bytearray()
    n, m = len(src), len(dst)
    pre = 0
    lim = min(n, m)
    while pre < lim and src[pre] == dst[pre]:
        pre += 1
    suf = 0
    while suf < lim - pre and src[n - 1 - suf] == dst[m - 1 - suf]:
        suf += 1

    def copy(off, ln):
        if ln:
            ops.extend(b'\x01' + varint(off) + varint(ln))

    def add(data):
        if data:
            ops.extend(b'\x02' + varint(len(data)) + bytes(data))

    copy(0, pre)
    s0, s1 = pre, n - suf
    t0, t1 = pre, m - suf
    index = {}
    for p in range(s0, s1 - BLOCK + 1, BLOCK):
        index.setdefault(src[p:p + BLOCK], p)
    j = t0
    lit = t0
    while j + BLOCK <= t1:
        sp = index.get(dst[j:j + BLOCK])
        if sp is None:
            j += 1
            continue
        a, b = sp, j
        # estende para trás sobre o literal pendente
        while b > lit and a > 0 and src[a - 1] == dst[b - 1]:
            a -= 1
            b -= 1
        e = sp + BLOCK
        f = j + BLOCK
        while e < n and f < t1 and src[e] == dst[f]:
            e += 1
            f += 1
        add(dst[lit:b])
        copy(a, f - b)
        j = lit = f
    add(dst[lit:t1])
    copy(n - suf, suf)
    ops.append(0)
    return bytes(ops)


def entry_job(args):
    name, a, b = args
    try:
        da = lzss_decompress(a)
        db = lzss_decompress(b)
        return name, 1, delta(da, db)
    except Exception:
        return name, 0, delta(a, b)


def s(text):
    raw = text.encode('utf-8')
    return struct.pack('<H', len(raw)) + raw


def main():
    orig_dir, mod_dir, out_path = sys.argv[1:4]
    blob = bytearray(b'FF7PTBR\x01')
    blob += struct.pack('<I', len(FILES))
    for rel, kind in FILES:
        a = open(os.path.join(orig_dir, rel), 'rb').read()
        b = open(os.path.join(mod_dir, rel), 'rb').read()
        blob += s(rel) + s(hashlib.sha1(a).hexdigest()) + s(hashlib.sha1(b).hexdigest())
        if kind == 'raw':
            dl = delta(a, b)
            blob += b'\x00' + struct.pack('<I', len(dl)) + dl
            print(rel, 'delta', len(dl), flush=True)
            continue
        ea = dict(lgp_entries(a))
        eb = lgp_entries(b)
        assert [n for n, _ in eb] == [n for n, _ in lgp_entries(a)], 'lista de entradas mudou'
        jobs = [(nm, ea[nm], d) for nm, d in eb if ea[nm] != d]
        with Pool() as pool:
            res = pool.map(entry_job, jobs, chunksize=4)
        blob += b'\x01' + struct.pack('<I', len(res))
        total = 0
        for nm, lz, dl in res:
            blob += s(nm) + bytes([lz]) + struct.pack('<I', len(dl)) + dl
            total += len(dl)
        print(rel, 'entradas alteradas', len(res), 'delta', total, flush=True)
    data = gzip.compress(bytes(blob), 9, mtime=0)
    open(out_path, 'wb').write(data)
    print('patch:', out_path, len(data), 'bytes')


if __name__ == '__main__':
    main()
