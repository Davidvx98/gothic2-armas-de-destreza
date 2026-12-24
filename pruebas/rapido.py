"""Mini zSpy: abre una ventana oculta "[zSpy]", lanza Gothic2.exe y guarda sus mensajes.

python -I compilar.py <carpeta del juego> <log> <segundos> [args extra del juego...]
Termina al agotar el tiempo o si el juego se cierra; solo mata el proceso que ha lanzado.
"""
import atexit
import ctypes as C
import os
import re
import struct
import subprocess
import sys
import time
import zlib
from ctypes import wintypes as W

juego, log, segundos, extra = sys.argv[1], open(sys.argv[2], "w", encoding="utf-8"), float(sys.argv[3]), sys.argv[4:]
u = C.WinDLL("user32", use_last_error=True)
LRESULT = C.c_ssize_t
WNDPROC = C.WINFUNCTYPE(LRESULT, W.HWND, W.UINT, W.WPARAM, W.LPARAM)


class CDS(C.Structure):
    _fields_ = [("dwData", C.c_size_t), ("cbData", W.DWORD), ("lpData", C.c_void_p)]


class WC(C.Structure):
    _fields_ = [("style", W.UINT), ("proc", WNDPROC), ("a", C.c_int), ("b", C.c_int), ("inst", W.HINSTANCE),
                ("icon", W.HANDLE), ("cur", W.HANDLE), ("bg", W.HANDLE), ("menu", W.LPCWSTR), ("name", W.LPCWSTR)]


u.DefWindowProcW.argtypes = [W.HWND, W.UINT, W.WPARAM, W.LPARAM]
u.DefWindowProcW.restype = LRESULT
u.CreateWindowExW.argtypes = [W.DWORD, W.LPCWSTR, W.LPCWSTR, W.DWORD] + [C.c_int] * 4 + [W.HWND, W.HANDLE, W.HINSTANCE, C.c_void_p]
u.CreateWindowExW.restype = W.HWND
n, ultimo = 0, time.time() + 20   # 20 s de margen hasta el primer mensaje


def recibir(h, msg, wp, lp):
    global n, ultimo
    if msg == 0x4A:
        d = C.cast(lp, C.POINTER(CDS)).contents
        log.write(f"[{time.time() - ini:.2f}] " + C.string_at(d.lpData, d.cbData).split(b"\0")[0].decode("cp1252", "replace").rstrip("\r\n") + "\n")
        n += 1
        if b"AP| FIN" in C.string_at(d.lpData, d.cbData) or b"FATAL !" in C.string_at(d.lpData, d.cbData): globals().__setitem__("fin", min(fin, time.time() + 1))
        t = C.string_at(d.lpData, d.cbData)
        if HASTA and HASTA.search(t): globals().__setitem__("fin", min(fin, time.time() + 2))
        if b"AP| INICIO" in t and "CARGA" not in os.environ:                 # los segundos cuentan desde que se entra en el mundo
            globals().__setitem__("fin", time.time() + segundos)
        if b"AP| TECLA " in t:                        # el guion de la prueba pide teclas: "AP| TECLA ctrl*3 arriba"
            PEDIDAS.extend(t.split(b"\0")[0].split(b"AP| TECLA ")[1].split(b" ....")[0].decode("ascii").split())
        if b"AP| GUARDAR" in t: ORD.append((0, 1))
        if b"AP| FOTO " in t:
            FOTOS.append(t.split(b"\0")[0].split(b"AP| FOTO ")[1].split()[0].decode("ascii"))
        ultimo = time.time()
        return 1
    return u.DefWindowProcW(h, msg, wp, lp)


PEDIDAS, FOTOS, ORD = [], [], []
HASTA = re.compile(os.environ["HASTA"].encode()) if "HASTA" in os.environ else None     # se cierra a los 2 s de este mensaje
proc = WNDPROC(recibir)
wc = WC(proc=proc, name="miniSpy")
assert u.RegisterClassW(C.byref(wc))
CAP = [float(x) for x in os.environ.get("CAP", "").split()]   # segundos en los que capturar


def captura(ruta):
    """PNG de la ventana visible mas grande del proceso lanzado (PrintWindow: nada de lo que haya encima)."""
    g = C.WinDLL("gdi32")
    for f, r in ((u.GetDC, W.HANDLE), (g.CreateCompatibleDC, W.HANDLE), (g.CreateCompatibleBitmap, W.HANDLE), (g.SelectObject, W.HANDLE)):
        f.restype = r
    ok = []

    @C.WINFUNCTYPE(W.BOOL, W.HWND, W.LPARAM)
    def ver(h, _):
        pid = W.DWORD()
        u.GetWindowThreadProcessId(W.HWND(h), C.byref(pid))
        if pid.value == p.pid and u.IsWindowVisible(W.HWND(h)):
            r = W.RECT()
            u.GetClientRect(W.HWND(h), C.byref(r))
            ok.append((r.right * r.bottom, h, r.right, r.bottom))
        return True
    u.EnumWindows(ver, 0)
    if not ok or max(ok)[0] == 0:
        return print("sin ventana que capturar")
    _, h, w, a = max(ok)
    dc = W.HANDLE(u.GetDC(W.HWND(h)))
    mem = W.HANDLE(g.CreateCompatibleDC(dc))
    bmp = W.HANDLE(g.CreateCompatibleBitmap(dc, w, a))
    g.SelectObject(mem, bmp)
    u.PrintWindow(W.HWND(h), mem, 3)
    cab = struct.pack("<IiiHHIIiiII", 40, w, -a, 1, 32, 0, 0, 0, 0, 0, 0)
    pix = C.create_string_buffer(w * a * 4)
    g.GetDIBits(mem, bmp, 0, a, pix, cab, 0)
    b = bytearray(pix.raw)
    b[0::4], b[2::4] = b[2::4], b[0::4]
    b[3::4] = b"\xff" * (w * a)
    filas = b"".join(b"\0" + bytes(b[i * w * 4:(i + 1) * w * 4]) for i in range(a))
    ch = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    open(ruta, "wb").write(b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", w, a, 8, 6, 0, 0, 0)) + ch(b"IDAT", zlib.compress(filas, 1)) + ch(b"IEND", b""))
    print("captura", ruta, w, a)


turno = os.path.join(juego, "turno.lock")
espera = time.time()
while True:
    try:
        os.close(os.open(turno, os.O_CREAT | os.O_EXCL))
        break
    except FileExistsError:
        try:
            if time.time() - os.path.getmtime(turno) > 900:   # restos de una prueba interrumpida
                os.remove(turno)
        except FileNotFoundError:
            continue                                          # lo acaban de soltar
        assert time.time() - espera < 1500, "Otra prueba lleva 5 minutos ocupando el juego"
        time.sleep(0.3)
atexit.register(lambda: os.path.exists(turno) and os.remove(turno))
SINLOG = "SINLOG" in os.environ
assert SINLOG or u.CreateWindowExW(0, "miniSpy", "[zSpy]", 0, 0, 0, 10, 10, None, None, None, None)
ini = time.time()
ultimo = ini + 20
p = subprocess.Popen([juego + r"\system\Gothic2.exe", *extra], cwd=juego + r"\system")
fin, m = time.time() + segundos + (0 if HASTA else 60), W.MSG()
# GUARDA / CARGA: segundos en los que el propio bucle del juego llama a guardar o cargar la partida 15
k = C.WinDLL("kernel32", use_last_error=True)
k.VirtualAllocEx.restype = C.c_void_p
k.VirtualAllocEx.argtypes = [W.HANDLE, C.c_void_p, C.c_size_t, W.DWORD, W.DWORD]
k.WriteProcessMemory.argtypes = [W.HANDLE, C.c_void_p, C.c_char_p, C.c_size_t, C.c_void_p]
k.VirtualProtectEx.argtypes = [W.HANDLE, C.c_void_p, C.c_size_t, W.DWORD, C.POINTER(W.DWORD)]
H = W.HANDLE(int(p._handle))
def pon(a, b):
    assert k.WriteProcessMemory(H, a, b, len(b), None), C.get_last_error()
ORD += [(float(s), 1) for s in os.environ.get("GUARDA", "").split()] + [(float(s), 2) for s in os.environ.get("CARGA", "").split()]
ORD.sort()
BANDERA = 0
def engancha():
    global BANDERA
    m = k.VirtualAllocEx(H, None, 4096, 0x3000, 0x40)
    BANDERA = m
    c = m + 16
    q = lambda d, desde: struct.pack("<i", d - (desde + 4))
    b = bytearray(b"\x60\xa1" + struct.pack("<I", m) + b"\x85\xc0\x74\x00" + b"\xc7\x05" + struct.pack("<II", m, 0))
    salto = 9
    b += b"\x6a\x0f\x8b\xcd\x83\xf8\x01\x75\x07"      # push 15; mov ecx,ebp; cmp eax,1; jne cargar
    b += b"\xe8" + q(0x42a2d0, c + len(b) + 1) + b"\xeb\x05"
    b += b"\xe8" + q(0x42a040, c + len(b) + 1)
    b[salto] = len(b) - salto - 1
    b += b"\x61\xe9"
    b += q(0x5053e0, c + len(b))
    pon(c, bytes(b))
    v = W.DWORD()
    k.VirtualProtectEx(H, 0x425e35, 5, 0x40, C.byref(v))
    pon(0x425e35, b"\xe8" + q(c, 0x425e36))
# poligonos transparentes: zrenderer (0x982F08) + 0x82A24; el tope es 2048
ALFA = {}; FINO = int(os.environ.get('FINO', '1'))


def leer(a):
    v = C.c_uint32(0)
    return v.value if k.ReadProcessMemory(W.HANDLE(int(p._handle)), C.c_void_p(a), C.byref(v), 4, None) else 0


CUADROS = {}
# TECLAS="seg:tecla seg:tecla*duracion ...": las pone en la cola del propio motor, sin foco ni teclado de verdad
VEL = float(os.environ.get('VEL', '1'))
DIK = dict(arriba=0xC8, abajo=0xD0, izq=0xCB, der=0xCD, enter=0x1C, esc=1, m=0x32, ctrl=0x1D, w=0x11, a=0x1E, s=0x1F, d=0x20, tab=0x0F, espacio=0x39, b=0x30, n=0x31, uno=2, f5=0x3F)
TECLAS = [(float(x.split(':')[0]), x.split(':')[1]) for x in os.environ.get('TECLAS', '').split()]
SUELTA = []
def prepara_teclas():
    v = W.DWORD()
    for a, b in ((0x4D5395, b'\xeb'), (0x4D54DC, b'\x90\x90')):            # como si la ventana estuviera activa
        k.VirtualProtectEx(H, a, 8, 0x40, C.byref(v)); pon(a, b)
    for a in (0x4D3AC4, 0x4D3B0E):                                          # sin teclado de verdad no borra las que ponemos
        k.VirtualProtectEx(H, a, 8, 0x40, C.byref(v)); pon(a + 2, struct.pack('<i', 0x4D3C5E - (a + 6)))
    k.VirtualProtectEx(H, 0x4D55D0, 16, 0x40, C.byref(v)); pon(0x4D55D0, b'\xc7\x05' + struct.pack('<II', 0x8D1D58, 0) + b'\xc3')     # vaciar la cola sin liberar mi memoria
    m = k.VirtualAllocEx(H, None, 4096, 0x3000, 0x04); pon(0x8D1D50, struct.pack('<III', m, 512, 0))
def pulsa(q):
    q, _, dura = q.partition('*'); c = DIK[q]; n_ = leer(0x8D1D58)
    pon(leer(0x8D1D50) + 4 * n_, struct.pack('<I', c)); pon(0x8D1D58, struct.pack('<I', n_ + 1))
    pon(0x8D1678 + c, b'\1'); pon(0x8D18B8 + c, b'\1'); SUELTA.append((time.time() + float(dura or .15) / VEL, c)); None
while time.time() < (fin if SINLOG else min(fin, ultimo + float(os.environ.get('SILENCIO','60')))) and p.poll() is None:
    while u.PeekMessageW(C.byref(m), None, 0, 0, 1):
        u.DispatchMessageW(C.byref(m))
    if VEL != 1 and time.time() - ini > 6:              # camara rapida: factor del reloj del motor
        f = struct.unpack('<f', struct.pack('<I', leer(0x99B3D4)))[0]
        if 0.5 < f < 20 and abs(f - VEL) > 0.01:
            pon(0x99B3D4, struct.pack('<f', VEL)); print('velocidad', f, '->', VEL)
    if leer(0x8CDCF8) == 3: pon(0x8CDCF8, struct.pack('<I', 4))      # como en una partida normal: los avisos no paran el juego
    if 'FPS' in os.environ:                              # zCTimer: ms del ultimo cuadro
        ft = struct.unpack('<f', struct.pack('<I', leer(0x99B3D8)))[0]
        if 0.5 < ft < 2000: CUADROS.setdefault(int(time.time() - ini), []).append(ft)
    r = leer(0x982F08)
    if r:
        s = int((time.time() - ini) * FINO) / FINO
        for _ in range(40):
            ALFA[s] = max(ALFA.get(s, 0), leer(r + 0x82A24))
    if TECLAS and time.time() - ini > TECLAS[0][0]:
        if leer(0x8D1D54) != 512: prepara_teclas()
        pulsa(TECLAS.pop(0)[1])
    if PEDIDAS:
        if leer(0x8D1D54) != 512: prepara_teclas()
        while PEDIDAS: pulsa(PEDIDAS.pop(0))
    while FOTOS: captura(f"{sys.argv[2]}.{FOTOS.pop(0)}.png")
    for x in [x for x in SUELTA if time.time() > x[0]]:
        SUELTA.remove(x); pon(0x8D1678 + x[1], b'\0'); pon(0x8D18B8 + x[1], b'\0')
    if CAP and time.time() - ini > CAP[0]:
        captura(f"{sys.argv[2]}.{CAP.pop(0):g}.png")
    if ORD and not BANDERA and time.time() - ini > 6:
        engancha()
    if ORD and BANDERA and time.time() - ini > ORD[0][0]:
        q = ORD.pop(0)[1]
        print("GUARDAR" if q == 1 else "CARGAR", round(time.time() - ini, 1))
        pon(BANDERA, struct.pack("<I", q))
    if CAP and time.time() - ini > CAP[0]:
        captura(f"{sys.argv[2]}.{CAP.pop(0):g}.png")
    u.MsgWaitForMultipleObjects(0, None, False, 5, 0x04FF | 0x40)
print('transparentes por segundo:', ' '.join(f'{s:g}:{v}' for s, v in ALFA.items() if v))
if CUADROS: print('fps por segundo:', ' '.join(f'{s}:{1000 * len(v) / sum(v):.0f}' for s, v in CUADROS.items()))
estado = p.poll()
if estado is None:
    p.kill()
log.close()
print(f"{n} mensajes; el juego", "seguia abierto y lo he cerrado" if estado is None else f"se cerro solo (codigo {estado})")
