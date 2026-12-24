"""python -I oculto.py <nombre> orden args...   -> ejecuta la orden en un escritorio propio de Windows y espera.
Cada escritorio tiene su propia ventana [zSpy], asi que varias pruebas pueden ir a la vez y no se ven en pantalla."""
import ctypes as C, os, subprocess, sys
from ctypes import wintypes as W
u, k = C.WinDLL("user32", use_last_error=True), C.WinDLL("kernel32", use_last_error=True)
class SI(C.Structure):
    _fields_ = [("cb", W.DWORD), ("r", W.LPWSTR), ("desk", W.LPWSTR), ("title", W.LPWSTR)] + [(f"d{i}", W.DWORD) for i in range(8)] + [("show", W.WORD), ("cb2", W.WORD), ("r2", C.c_void_p), ("i", W.HANDLE), ("o", W.HANDLE), ("e", W.HANDLE)]
class PI(C.Structure):
    _fields_ = [("p", W.HANDLE), ("t", W.HANDLE), ("pid", W.DWORD), ("tid", W.DWORD)]
u.CreateDesktopW.restype = W.HANDLE
k.GetStdHandle.restype = W.HANDLE
n = "td_" + sys.argv[1]
h = u.CreateDesktopW(n, None, None, 0, 0x10000000, None)
assert h, C.get_last_error()
if "SUELTO" in os.environ: os.environ["TURNO"] = n + ".lock"
si, pi = SI(), PI(); si.cb = C.sizeof(SI); si.desk = "WinSta0\\" + n; si.d7 = 0x100
import msvcrt
for a, f in (("i", 0), ("o", 1), ("e", 2)):
    hd = msvcrt.get_osfhandle(f); os.set_handle_inheritable(hd, True); setattr(si, a, hd)
ok = k.CreateProcessW(None, C.create_unicode_buffer(subprocess.list2cmdline(sys.argv[2:])), None, None, True, 0, None, None, C.byref(si), C.byref(pi))
assert ok, C.get_last_error()
k.WaitForSingleObject(W.HANDLE(pi.p), 0xFFFFFFFF)
c = W.DWORD(); k.GetExitCodeProcess(W.HANDLE(pi.p), C.byref(c)); sys.exit(c.value)
