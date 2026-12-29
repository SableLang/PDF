#!/usr/bin/env python3
"""Prints each step from a password to the file key of a file encrypted at
revision 5 or 6 (ISO 32000-2 7.6.4.3, Algorithms 2.A, 2.B and 13), worked out
with Python's hashes and the openssl command, apart from Pdf.Security: the
known values of tests/DocumentSecurityTests.sb.

    python3 -I steps.py FILE USER OWNER

Reads only files whose encryption dictionary is written as qpdf writes it.
"""
import hashlib
import re
import subprocess
import sys


def aes(mode, data, key, iv=None):
    command = ["openssl", "enc", *mode, "-nopad", "-K", key.hex()]
    if iv is not None:
        command += ["-iv", iv.hex()]
    return subprocess.run(command, input=data, capture_output=True, check=True).stdout


def hashed(revision, password, salt, user=b""):
    key = hashlib.sha256(password + salt + user).digest()
    if revision == 5:
        return key
    done = 0
    while True:
        e = aes(["-aes-128-cbc", "-e"], (password + key + user) * 64, key[:16], key[16:32])
        name = ["sha256", "sha384", "sha512"][int.from_bytes(e[:16], "big") % 3]
        key = hashlib.new(name, e).digest()
        done += 1
        if done >= 64 and e[-1] <= done - 32:
            return key[:32]


def literal(text, at):
    """The string object at an offset: hexadecimal, or in parentheses."""
    if text[at:at + 1] == b"<":
        return bytes.fromhex(text[at + 1:text.index(b">", at)].decode())
    out, at, depth = bytearray(), at + 1, 1
    escapes = {b"n": 10, b"r": 13, b"t": 9, b"b": 8, b"f": 12}
    while True:
        c = text[at:at + 1]
        at += 1
        if c == b"\\":
            octal = re.match(rb"[0-7]{1,3}", text[at:at + 3])
            if octal:
                out.append(int(octal[0], 8))
                at += len(octal[0])
            else:
                out.append(escapes.get(text[at:at + 1], text[at]))
                at += 1
            continue
        depth += (c == b"(") - (c == b")")
        if depth == 0:
            return bytes(out)
        out += c


def main(path, user_password, owner_password):
    text = open(path, "rb").read()
    text = text[text.index(b"/Filter /Standard") - 400:]
    text = text[text.index(b"/CF"):]
    entry = {name: literal(text, re.search(rb"/" + name.encode() + rb" (?=[<(])", text).end())
             for name in ("O", "U", "OE", "UE", "Perms")}
    revision = int(re.search(rb"/R (\d)", text)[1])
    o, u = entry["O"][:48], entry["U"][:48]
    print("revision", revision)
    for name, password, value, wrapped, extra in (
            ("user", user_password.encode(), u, entry["UE"], b""),
            ("owner", owner_password.encode(), o, entry["OE"], u)):
        check = hashed(revision, password, value[32:40], extra)
        assert check == value[:32], f"{name}: not the password"
        between = hashed(revision, password, value[40:48], extra)
        key = aes(["-aes-256-cbc", "-d"], wrapped, between, bytes(16))
        print(name, "validation hash", check.hex())
        print(name, "intermediate key", between.hex())
        print(name, "file key", key.hex())
    print("perms", aes(["-aes-256-ecb", "-d"], entry["Perms"], key).hex())


main(*sys.argv[1:])
