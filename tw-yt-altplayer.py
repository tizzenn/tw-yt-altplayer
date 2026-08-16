#!/usr/bin/env python3
"""
TW-YT-AltPlayer - lanzador para Linux
---------------------------------------------------------------------
Equivalente del TW-YT-AltPlayer.ps1 de Windows (v6). Sirve el HTML en
http://localhost:8777 y abre el navegador cuando el servidor ya responde.

Por que un servidor y no abrir el .html directamente: el login de Twitch
exige una Redirect URL http://localhost:PUERTO, y un file:// no vale.

Que conserva del original:
  - Puerto 8777, y "localhost" en la URL (la Redirect URL de Twitch).
  - Guardado de ajustes por POST a twyt-settings.json, para que el modo
    teatro y el on/off de YouTube sobrevivan aunque el navegador borre
    cookies y localStorage al cerrarse.
  - Si ya hay un servidor NUESTRO en el puerto, lo reutiliza en vez de
    saltar a otro: cambiar de puerto cambia el origen y el navegador
    guarda el localStorage por origen, asi que saltar perdia los ajustes.
  - Solo salta de puerto si el 8777 lo ocupa OTRA cosa.
  - Prefiere Firefox, como hacia el script de Windows.
"""

import http.server
import os
import socket
import subprocess
import sys
import urllib.parse
import urllib.request

DIR = os.path.dirname(os.path.abspath(__file__))
HTML = "TW-YT-AltPlayer.html"
AJUSTES = "twyt-settings.json"
PUERTO_INICIAL = 8777
PUERTO_MAXIMO = 8827


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=DIR, **kwargs)

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def do_POST(self):
        rel = urllib.parse.unquote(self.path.lstrip("/"))
        if rel != AJUSTES:
            self.send_error(404, "Solo se admite POST a %s" % AJUSTES)
            return
        try:
            n = int(self.headers.get("Content-Length", 0))
            cuerpo = self.rfile.read(n)
            with open(os.path.join(DIR, AJUSTES), "wb") as f:
                f.write(cuerpo)
        except Exception as e:
            self.send_error(500, "No se pudo guardar: %s" % e)
            return
        respuesta = b'{"ok":true}'
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(respuesta)))
        self.end_headers()
        self.wfile.write(respuesta)

    def log_message(self, formato, *args):
        pass  # sin ruido en la consola


class Servidor(http.server.ThreadingHTTPServer):
    # Escucha en IPv4 e IPv6 a la vez. Asi "localhost" funciona resuelva
    # a 127.0.0.1 o a ::1, que era el motivo de que el script de Windows
    # evitara atarse a una sola familia.
    address_family = socket.AF_INET6
    allow_reuse_address = True

    def server_bind(self):
        self.socket.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_V6ONLY, 0)
        super().server_bind()


def hay_algo_en(puerto):
    for familia, direccion in ((socket.AF_INET, "127.0.0.1"), (socket.AF_INET6, "::1")):
        s = socket.socket(familia, socket.SOCK_STREAM)
        s.settimeout(0.3)
        try:
            if s.connect_ex((direccion, puerto)) == 0:
                return True
        finally:
            s.close()
    return False


def es_nuestro(puerto):
    try:
        url = "http://localhost:%d/%s" % (puerto, HTML)
        with urllib.request.urlopen(url, timeout=3) as r:
            return r.status == 200 and b"TW-YT-AltPlayer" in r.read(200000)
    except Exception:
        return False


def abrir_navegador(url):
    for navegador in ("firefox", "xdg-open"):
        try:
            subprocess.Popen(
                [navegador, url],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            return
        except FileNotFoundError:
            continue
    print("  No encuentro navegador. Abre a mano: %s" % url)


def main():
    print()
    print("  === TW-YT-AltPlayer - lanzador (Linux) ===")
    print()

    if not os.path.isfile(os.path.join(DIR, HTML)):
        print("  [ERROR] No encuentro %s en esta carpeta:" % HTML)
        print("     %s" % DIR)
        print()
        print("  Contenido actual:")
        for n in sorted(os.listdir(DIR)):
            print("     - %s" % n)
        input("\n  Pulsa INTRO para cerrar. ")
        return 1

    print("  [ok] %s encontrado." % HTML)

    puerto = PUERTO_INICIAL
    while hay_algo_en(puerto):
        if es_nuestro(puerto):
            url = "http://localhost:%d/%s" % (puerto, HTML)
            print("  [ok] Ya habia un servidor nuestro en el puerto %d." % puerto)
            print("       Lo reutilizo para conservar tus ajustes guardados.")
            print("     %s" % url)
            abrir_navegador(url)
            print()
            print("  Esta ventana puede cerrarse: el servidor ya estaba en marcha.")
            return 0
        print("  Puerto %d ocupado por otra cosa, probando %d..." % (puerto, puerto + 1))
        puerto += 1
        if puerto > PUERTO_MAXIMO:
            print("  [ERROR] Sin puertos libres entre %d y %d." % (PUERTO_INICIAL, PUERTO_MAXIMO))
            input("\n  Pulsa INTRO para cerrar. ")
            return 1

    servidor = Servidor(("", puerto), Handler)
    url = "http://localhost:%d/%s" % (puerto, HTML)
    print("  [ok] Servidor iniciado en %s" % url)
    print("       Sirviendo desde: %s" % DIR)
    abrir_navegador(url)
    print()
    print("  >> DEJA ESTA VENTANA ABIERTA mientras veas streams.")
    print("  >> Cierrala (o Ctrl+C) para apagar el servidor.")
    print()

    try:
        servidor.serve_forever()
    except KeyboardInterrupt:
        print("\n  Servidor detenido.")
    finally:
        servidor.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
