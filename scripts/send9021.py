#!/usr/bin/env python3
"""Send a PS5 ELF payload over TCP 9021 (ps5-elfldr / onion_elfldr socksrv).

Usage:
  python3 send9021.py <payload.elf> [--host 192.168.31.155] [--port 9021]
                      [--wait 12] [--log out.log]

Collects whatever the payload writes back to the socket (stdout) for --wait
seconds after sending, and saves it to --log when given.
"""
import argparse
import pathlib
import socket
import sys
import time


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("elf")
    ap.add_argument("--host", default="192.168.31.155")
    ap.add_argument("--port", type=int, default=9021)
    ap.add_argument("--wait", type=float, default=12.0)
    ap.add_argument("--log")
    args = ap.parse_args()

    path = pathlib.Path(args.elf)
    log = pathlib.Path(args.log) if args.log else None
    data = path.read_bytes()

    s = socket.create_connection((args.host, args.port), timeout=10)
    s.settimeout(0.5)
    print(f"connected {args.host}:{args.port}, sending {len(data)} bytes", flush=True)
    s.sendall(data)
    print("sent", flush=True)

    end = time.time() + args.wait
    total = 0
    out = open(log, "wb") if log else None
    try:
        while time.time() < end:
            try:
                chunk = s.recv(65536)
            except socket.timeout:
                continue
            if not chunk:
                print("peer closed", flush=True)
                break
            total += len(chunk)
            if out:
                out.write(chunk)
                out.flush()
            sys.stdout.write(chunk.decode("utf-8", "replace"))
            sys.stdout.flush()
    finally:
        if out:
            out.close()
        s.close()
    print(f"\n--- recv total {total} bytes", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
