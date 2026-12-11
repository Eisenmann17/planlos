#!/usr/bin/env python3
"""Lokaler SMTP- und IMAP-Server für die Prüfung. Schreibt kein Passwort. """

import socket
import ssl
import sys
import threading
from pathlib import Path

HOST = "127.0.0.1"
BENUTZER = "planlos-test"
PASSWORT = "PostfachGeheim99"
HIER = Path(__file__).resolve().parent
CERT = HIER / "mail-test.crt"
KEY = HIER / "mail-test.key"


def zeile(sock):
    daten = b""
    while b"\n" not in daten:
        stueck = sock.recv(1)
        if not stueck:
            return ""
        daten += stueck
    return daten.decode("utf-8", "replace").rstrip("\r\n")


def smtp_dialog(sock, ziel, begruessen=True):
    if begruessen:
        sock.sendall(b"220 planlos.test ESMTP\r\n")
    while True:
        kommando = zeile(sock)
        if kommando == "":
            return
        wort = kommando.split(" ", 1)[0].upper()
        if wort == "EHLO":
            sock.sendall(b"250-planlos.test\r\n250-STARTTLS\r\n250 AUTH LOGIN PLAIN\r\n")
        elif wort == "STARTTLS":
            sock.sendall(b"220 Go\r\n")
            return "tls"
        elif wort == "AUTH":
            if "LOGIN" in kommando.upper():
                sock.sendall(b"334 VXNlcm5hbWU6\r\n")
                user = base64_zeile(zeile(sock))
                sock.sendall(b"334 UGFzc3dvcmQ6\r\n")
                pw = base64_zeile(zeile(sock))
                if user == BENUTZER and pw == PASSWORT:
                    sock.sendall(b"235 ok\r\n")
                else:
                    sock.sendall(b"535 no\r\n")
            elif "PLAIN" in kommando.upper():
                sock.sendall(b"235 ok\r\n")
            else:
                sock.sendall(b"504 no\r\n")
        elif wort == "MAIL":
            sock.sendall(b"250 ok\r\n")
        elif wort == "RCPT":
            sock.sendall(b"250 ok\r\n")
        elif wort == "DATA":
            sock.sendall(b"354 go\r\n")
            inhalt = b""
            while True:
                roh = b""
                while not roh.endswith(b"\n"):
                    stueck = sock.recv(1)
                    if not stueck:
                        break
                    roh += stueck
                if roh.strip() == b".":
                    break
                if roh.startswith(b".."):
                    roh = roh[1:]
                inhalt += roh
            Path(ziel).write_bytes(inhalt)
            sock.sendall(b"250 queued\r\n")
        elif wort == "QUIT":
            sock.sendall(b"221 bye\r\n")
            return
        else:
            sock.sendall(b"250 ok\r\n")


def base64_zeile(text):
    import base64
    try:
        return base64.b64decode(text.encode("ascii"), validate=False).decode("utf-8")
    except Exception:
        return ""


def beispiel_nachricht():
    xml = (HIER / "rechnung-cii.xml").read_bytes()
    return (
        b"Message-ID: <rechnung-test@planlos.test>\r\n"
        b"Subject: Rechnung\r\n"
        b"MIME-Version: 1.0\r\n"
        b'Content-Type: multipart/mixed; boundary="planlos"\r\n'
        b"\r\n"
        b"--planlos\r\n"
        b"Content-Type: text/plain; charset=UTF-8\r\n"
        b"\r\n"
        b"Rechnung im Anhang.\r\n"
        b"--planlos\r\n"
        b"Content-Type: application/xml\r\n"
        b'Content-Disposition: attachment; filename="rechnung-cii.xml"\r\n'
        b"\r\n"
        + xml
        + b"\r\n--planlos--\r\n"
    )


def imap_dialog(sock):
    sock.sendall(b"* OK planlos.test\r\n")
    while True:
        kommando = zeile(sock)
        if kommando == "":
            return
        teile = kommando.split(" ", 2)
        tag = teile[0] if teile else "A"
        wort = teile[1].upper() if len(teile) > 1 else ""
        oben = kommando.upper()
        if wort == "STARTTLS":
            sock.sendall((tag + " OK\r\n").encode("ascii"))
            return "tls"
        if wort == "LOGIN":
            if BENUTZER in kommando and PASSWORT in kommando:
                sock.sendall((tag + " OK\r\n").encode("ascii"))
            else:
                sock.sendall((tag + " NO\r\n").encode("ascii"))
        elif "UID SEARCH" in oben:
            sock.sendall(b"* SEARCH 1\r\n" + (tag + " OK\r\n").encode("ascii"))
        elif "HEADER.FIELDS" in oben:
            kopf = b"Message-ID: <rechnung-test@planlos.test>\r\n\r\n"
            sock.sendall(
                b"* 1 FETCH (BODY[HEADER.FIELDS (MESSAGE-ID)] {"
                + str(len(kopf)).encode("ascii")
                + b"}\r\n"
                + kopf
                + b")\r\n"
                + (tag + " OK\r\n").encode("ascii")
            )
        elif "BODY.PEEK[]" in oben or "BODY[]" in oben:
            brief = beispiel_nachricht()
            sock.sendall(
                b"* 1 FETCH (BODY[] {"
                + str(len(brief)).encode("ascii")
                + b"}\r\n"
                + brief
                + b")\r\n"
                + (tag + " OK\r\n").encode("ascii")
            )
        elif wort == "SELECT":
            sock.sendall(b"* 1 EXISTS\r\n" + (tag + " OK\r\n").encode("ascii"))
        elif wort == "LOGOUT":
            sock.sendall(b"* BYE\r\n")
            sock.sendall((tag + " OK\r\n").encode("ascii"))
            return
        else:
            sock.sendall((tag + " OK\r\n").encode("ascii"))


def bedienen(name, port, sofort_tls, art, ziel, kontext):
    serv = socket.socket()
    serv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    serv.bind((HOST, port))
    serv.listen(5)
    print(f"bereit {name} {port}", flush=True)
    while True:
        verbindung, _ = serv.accept()
        try:
            if sofort_tls:
                verbindung = kontext.wrap_socket(verbindung, server_side=True)
            if art == "smtp":
                weiter = smtp_dialog(verbindung, ziel, True)
                if weiter == "tls":
                    sicher = kontext.wrap_socket(verbindung, server_side=True)
                    smtp_dialog(sicher, ziel, False)
            else:
                weiter = imap_dialog(verbindung)
                if weiter == "tls":
                    sicher = kontext.wrap_socket(verbindung, server_side=True)
                    imap_dialog(sicher)
        except Exception:
            pass
        finally:
            try:
                verbindung.close()
            except Exception:
                pass


def main():
    ziel = sys.argv[1] if len(sys.argv) > 1 else "mail-empfangen.eml"
    kontext = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    kontext.load_cert_chain(CERT, KEY)
    dienste = [
        ("smtp-start", 1587, False, "smtp"),
        ("smtp-ssl", 1465, True, "smtp"),
        ("imap-ssl", 1993, True, "imap"),
        ("imap-start", 1143, False, "imap"),
    ]
    for name, port, sofort, art in dienste:
        threading.Thread(
            target=bedienen,
            args=(name, port, sofort, art, ziel, kontext),
            daemon=True,
        ).start()
    threading.Event().wait()


if __name__ == "__main__":
    main()
