"""Tes alur OTP lupa password ke backend yang sedang jalan (SMTP belum diatur -> kode dibaca dari log).

    python3 backend/tests/otp_test.py
Membuat akun uji @tes.id; bersihkan dengan backend/tests/bersihkan_data_uji.sql
"""
import json
import re
import subprocess
import sys
import time
import urllib.request

B = "http://127.0.0.1:8000/graphql"
GAGAL = []


def q(query, v=None, tok=None):
    h = {"Content-Type": "application/json"}
    if tok:
        h["Authorization"] = "Bearer " + tok
    return json.load(urllib.request.urlopen(urllib.request.Request(
        B, json.dumps({"query": query, "variables": v or {}}).encode(), h)))


def cek(nama, ok, detail=""):
    print(("  PASS " if ok else "  FAIL ") + nama + ("" if ok else f"  -> {detail}"))
    if not ok:
        GAGAL.append(nama)


def kode_dari_log(email):
    time.sleep(0.5)
    log = subprocess.run(["docker", "compose", "logs", "api", "--since", "2m"],
                         capture_output=True, text=True).stdout
    kode = re.findall(rf"Email ke {re.escape(email)} \| Kode OTP reset password [^:]+: (\d{{6}})", log)
    return kode[-1] if kode else None


MINTA = 'mutation($e:String!){ mintaOtpReset(email:$e) }'
RESET = ('mutation($e:String!,$k:String!,$p:String!,$c:String!)'
         '{ resetPasswordOtp(email:$e, kode:$k, passwordBaru:$p, konfirmasiPassword:$c) }')
LOGIN = 'mutation($e:String!,$p:String!){ login(email:$e,password:$p){ token } }'

email = f"otp{int(time.time())}@tes.id"
paket = q("{ daftarPaket { id } }")["data"]["daftarPaket"][0]["id"]
tok = q('mutation($i:RegisterInput!){ register(input:$i){ token } }', {"i": dict(
    nama="Uji OTP", noWa="081299998888", email=email, password="lama12345",
    konfirmasiPassword="lama12345", alamatJalan="Jl. Uji", rt="1", rw="1", kelurahan="Uji",
    patokan="Uji", paketId=paket, setujuSyarat=True)})["data"]["register"]["token"]

print("== OTP lupa password")
cek("email tak terdaftar tetap true", q(MINTA, {"e": "tidakada@tes.id"})["data"]["mintaOtpReset"] is True)
cek("minta OTP", q(MINTA, {"e": email.upper()})["data"]["mintaOtpReset"] is True)
kode1 = kode_dari_log(email)
cek("kode 6 digit terkirim (log dev)", kode1 is not None and len(kode1) == 6, kode1)
q(MINTA, {"e": email})
cek("minta ulang < 60 detik diabaikan", kode_dari_log(email) == kode1)

salah = "000000" if kode1 != "000000" else "111111"
r = q(RESET, {"e": email, "k": salah, "p": "baru12345", "c": "baru12345"})
cek("kode salah ditolak + sisa percobaan", "Sisa 4 percobaan" in str(r.get("errors")), r)
r = q(RESET, {"e": email, "k": kode1, "p": "baru12345", "c": "beda12345"})
cek("konfirmasi beda ditolak", "tidak sama" in str(r.get("errors")), r)
r = q(RESET, {"e": email, "k": kode1, "p": "baru12345", "c": "baru12345"})
cek("kode benar -> password diganti", r.get("data", {}).get("resetPasswordOtp") is True, r)
cek("sesi lama otomatis keluar", q("{ me { id } }", tok=tok).get("errors") is not None)
cek("login dengan password baru", q(LOGIN, {"e": email, "p": "baru12345"}).get("data") is not None)
cek("password lama tidak berlaku", q(LOGIN, {"e": email, "p": "lama12345"}).get("errors") is not None)
r = q(RESET, {"e": email, "k": kode1, "p": "lagi12345", "c": "lagi12345"})
cek("kode bekas tidak bisa dipakai lagi", "kedaluwarsa" in str(r.get("errors")), r)

print("== 5x salah -> kode hangus")
subprocess.run(["docker", "compose", "exec", "-T", "db", "psql", "-U", "berconnect", "-d", "berconnect",
                "-qc", f"UPDATE otp_reset SET created_at = now() - interval '2 minutes' "
                       f"WHERE user_id = (SELECT id FROM users WHERE email='{email}')"],
               capture_output=True)
q(MINTA, {"e": email})
kode2 = kode_dari_log(email)
cek("kode baru setelah jeda", kode2 is not None and kode2 != kode1, (kode1, kode2))
salah = "000000" if kode2 != "000000" else "111111"
for i in range(5):
    r = q(RESET, {"e": email, "k": salah, "p": "x12345678", "c": "x12345678"})
cek("percobaan ke-5 menghanguskan kode", "terlalu banyak" in str(r.get("errors")), r)
r = q(RESET, {"e": email, "k": kode2, "p": "x12345678", "c": "x12345678"})
cek("kode benar pun ditolak setelah hangus", "kedaluwarsa" in str(r.get("errors")), r)

print(f"\n{'SEMUA LULUS' if not GAGAL else f'{len(GAGAL)} GAGAL: ' + ', '.join(GAGAL)}")
sys.exit(1 if GAGAL else 0)
