#!/usr/bin/env python3
"""Python 3 WebSocket-to-TCP proxy (SSH WebSocket)."""
import base64
import hashlib
import select
import socket
import sys
import threading

LISTENING_ADDR = "0.0.0.0"
LISTENING_PORT = sys.argv[1] if len(sys.argv) > 1 else "8880"
DEFAULT_HOST = "127.0.0.1:109"
PASS = ""
BUFLEN = 65536
TIMEOUT = 60
WS_GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"


def websocket_accept(key):
    digest = hashlib.sha1((key + WS_GUID).encode("ascii")).digest()
    return base64.b64encode(digest).decode("ascii")


class Server(threading.Thread):
    def __init__(self, host, port):
        super().__init__()
        self.running = False
        self.host = host
        self.port = int(port)
        self.threads = []
        self.threads_lock = threading.Lock()
        self.log_lock = threading.Lock()

    def run(self):
        self.soc = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        self.soc.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        self.soc.settimeout(2)
        self.soc.bind((self.host, self.port))
        self.soc.listen(128)
        self.running = True
        try:
            while self.running:
                try:
                    client, addr = self.soc.accept()
                except socket.timeout:
                    continue
                conn = ConnectionHandler(client, self, addr)
                conn.start()
                with self.threads_lock:
                    self.threads.append(conn)
        finally:
            self.running = False
            self.soc.close()

    def print_log(self, message):
        with self.log_lock:
            print(message, flush=True)

    def remove_conn(self, conn):
        with self.threads_lock:
            if conn in self.threads:
                self.threads.remove(conn)

    def close(self):
        self.running = False
        with self.threads_lock:
            threads = list(self.threads)
        for conn in threads:
            conn.close()


class ConnectionHandler(threading.Thread):
    def __init__(self, client, server, addr):
        super().__init__()
        self.client = client
        self.server = server
        self.addr = addr
        self.target = None
        self.client_closed = False
        self.target_closed = True
        self.daemon = True

    def close(self):
        for sock, attr in ((self.client, "client_closed"), (self.target, "target_closed")):
            if sock is not None and not getattr(self, attr):
                try:
                    sock.shutdown(socket.SHUT_RDWR)
                except OSError:
                    pass
                try:
                    sock.close()
                except OSError:
                    pass
                setattr(self, attr, True)

    def parse_headers(self, data):
        text = data.decode("latin-1", "replace")
        headers = {}
        for line in text.split("\r\n")[1:]:
            if not line or ":" not in line:
                continue
            key, value = line.split(":", 1)
            headers[key.strip().lower()] = value.strip()
        return headers

    def connect_target(self, host):
        if ":" in host:
            name, port = host.rsplit(":", 1)
            port = int(port)
        else:
            name, port = host, 80
        family, socktype, proto, _, address = socket.getaddrinfo(name, port)[0]
        self.target = socket.socket(family, socktype, proto)
        self.target_closed = False
        self.target.connect(address)

    def pump(self):
        socks = [self.client, self.target]
        idle = 0
        while idle < TIMEOUT:
            readable, _, exceptional = select.select(socks, [], socks, 3)
            if exceptional:
                break
            if not readable:
                idle += 3
                continue
            idle = 0
            for sock in readable:
                try:
                    data = sock.recv(BUFLEN)
                except OSError:
                    return
                if not data:
                    return
                destination = self.target if sock is self.client else self.client
                destination.sendall(data)

    def run(self):
        try:
            self.client.settimeout(3)
            try:
                request = self.client.recv(BUFLEN)
            except socket.timeout:
                request = b''
            except OSError:
                return
            finally:
                self.client.settimeout(None)

            if not request:
                # No client data (server-speaks-first, e.g. direct SSL->SSH). Tunnel raw.
                host = DEFAULT_HOST
                self.connect_target(host)
                self.server.print_log("Connection: {0} - RAW(server-first) {1}".format(self.addr, host))
                self.pump()
                return

            head = request[:8]
            if not (head.startswith(b'GET ') or head.startswith(b'POST ') or head.startswith(b'HEAD ') or
                    head.startswith(b'PUT ') or head.startswith(b'OPTIONS ') or head.startswith(b'CONNECT ') or
                    head.startswith(b'HTTP/')):
                host = DEFAULT_HOST
                self.connect_target(host)
                self.target.sendall(request)
                self.server.print_log("Connection: {0} - RAW {1}".format(self.addr, host))
                self.pump()
                return

            headers = self.parse_headers(request)
            host = headers.get("x-real-host", DEFAULT_HOST)
            if PASS and headers.get("x-pass") != PASS:
                self.client.sendall(b"HTTP/1.1 400 WrongPass!\r\n\r\n")
                return
            if host != DEFAULT_HOST and not host.startswith(("127.0.0.1", "localhost")):
                self.client.sendall(b"HTTP/1.1 403 Forbidden!\r\n\r\n")
                return

            key = headers.get("sec-websocket-key", "")
            accept = websocket_accept(key) if key else "foo"
            response = (
                "HTTP/1.1 101 Switching Protocol\r\n"
                "Upgrade: websocket\r\n"
                "Connection: Upgrade\r\n"
                "Sec-WebSocket-Accept: " + accept + "\r\n\r\n"
            ).encode("ascii")

            self.connect_target(host)
            self.client.sendall(response)
            self.server.print_log("Connection: {0} - CONNECT {1}".format(self.addr, host))
            self.pump()
        except Exception as exc:
            self.server.print_log("Connection: {0} - error: {1}".format(self.addr, exc))
        finally:
            self.close()
            self.server.remove_conn(self)


def main():
    server = Server(LISTENING_ADDR, LISTENING_PORT)
    server.start()
    try:
        while True:
            server.join(1)
    except KeyboardInterrupt:
        server.close()


if __name__ == "__main__":
    main()
