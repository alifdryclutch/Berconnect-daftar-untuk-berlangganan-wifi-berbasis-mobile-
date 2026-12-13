"""Tes end-to-end seluruh alur bisnis lewat API (server harus jalan & DB baru).

    docker compose down -v && docker compose up -d --build
    python3 backend/tests/e2e_test.py

Hanya memakai library standar Python. Memakai tanggal simulasi (mode demo).
"""
import json
import sys
import urllib.request
import uuid
from datetime import date, timedelta

BASE = "http://localhost:8000"
GAGAL: list[str] = []


def _post(query: str, variables: dict | None, token: str | None) -> dict:
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(f"{BASE}/graphql", json.dumps(
        {"query": query, "variables": variables or {}}).encode(), headers)
    return json.load(urllib.request.urlopen(req))


def ok(query: str, variables: dict | None = None, token: str | None = None) -> dict:
    r = _post(query, variables, token)
    if r.get("errors"):
        raise AssertionError(f"Error tak terduga: {r['errors'][0]['message']}\n  query: {query[:120]}")
    return r["data"]


def err(potongan: str, query: str, variables: dict | None = None, token: str | None = None) -> None:
    r = _post(query, variables, token)
    pesan = (r.get("errors") or [{}])[0].get("message", "")
    cek(f"ditolak: '{potongan}'", potongan.lower() in pesan.lower(), pesan or "tidak ada error")


def cek(nama: str, kondisi: bool, detail: object = "") -> None:
    print(("  PASS " if kondisi else "  FAIL ") + nama + ("" if kondisi else f"  -> {detail}"))
    if not kondisi:
        GAGAL.append(nama)


def bagian(judul: str) -> None:
    print(f"\n== {judul}")


def upload_png(token: str) -> str:
    batas = uuid.uuid4().hex
    isi = b"\x89PNG\r\n\x1a\n" + b"\x00" * 64
    body = (f"--{batas}\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a.png\"\r\n"
            f"Content-Type: image/png\r\n\r\n").encode() + isi + f"\r\n--{batas}--\r\n".encode()
    req = urllib.request.Request(f"{BASE}/upload", body, {
        "Content-Type": f"multipart/form-data; boundary={batas}", "Authorization": f"Bearer {token}"})
    return json.load(urllib.request.urlopen(req))["url"]


def login(email: str, pw: str) -> str:
    return ok("mutation($e:String!,$p:String!){login(email:$e,password:$p){token}}",
              {"e": email, "p": pw})["login"]["token"]


def simulasi(admin: str, tgl: date | None) -> dict:
    return ok("mutation($t:Date){aturTanggalSimulasi(tanggal:$t){tagihanTerbit isolir pauseMulai pauseSelesai berhenti}}",
              {"t": tgl.isoformat() if tgl else None}, admin)["aturTanggalSimulasi"]


ME = "{me{pelanggan{userId kode statusJaringan jatuhTempo sisaHari odp statusVerifikasiLokasi berhentiPada paket{nama} paketBerikutnya{nama}}}}"
TAGIHAN_AKTIF = "{tagihanAktif{id nomor jumlah status jatuhTempo paket{nama}}}"
UNGGAH = "mutation($t:Int!,$u:String!){unggahBuktiBayar(tagihanId:$t,buktiUrl:$u){status}}"
SETUJUI = "mutation($t:Int!){setujuiPembayaran(tagihanId:$t){status}}"
AJUKAN = "mutation($i:AjukanInput!){ajukanPerubahan(input:$i){id jenis status validH3 batasH3}}"


def me(tok: str) -> dict:
    return ok(ME, token=tok)["me"]["pelanggan"]


def bayar_lunas(rani: str, admin: str) -> None:
    t = ok(TAGIHAN_AKTIF, token=rani)["tagihanAktif"]
    ok(UNGGAH, {"t": t["id"], "u": upload_png(rani)}, rani)
    ok(SETUJUI, {"t": t["id"]}, admin)


def main() -> None:
    admin = login("admin@berconnect.id", "admin12345")
    budi = login("budi@berconnect.id", "teknisi123")
    ahmad = login("ahmad@berconnect.id", "teknisi123")
    simulasi(admin, None)
    hari_ini = date.fromisoformat(ok("{pengaturan{hariIni}}")["pengaturan"]["hariIni"])
    paket = ok("{daftarPaket{id nama harga}}")["daftarPaket"]
    p20, p50 = paket[0], paket[1]

    bagian("1. Registrasi -> pemasangan -> aktivasi")
    rani = ok("mutation($i:RegisterInput!){register(input:$i){token}}", {"i": dict(
        nama="Rani Anggraini", noWa="081234567890", email="rani@gmail.com", password="rahasia123",
        konfirmasiPassword="rahasia123", alamatJalan="Jl. Mawar No. 12", rt="2", rw="5",
        kelurahan="Sukamaju", patokan="Depan Warung Bu Sri", paketId=p20["id"], setujuSyarat=True)}
    )["register"]["token"]
    p = me(rani)
    rid = p["userId"]
    cek("status awal MENUNGGU_PEMASANGAN", p["statusJaringan"] == "MENUNGGU_PEMASANGAN", p)
    cek("form H-3 terkunci sebelum aktif", ok("{statusPengajuan{terkunci}}", token=rani)["statusPengajuan"]["terkunci"])
    err("hanya untuk langganan berstatus aktif",
        "mutation{buatTiket(input:{jenisKendala:LOS_MERAH,deskripsi:\"x\",teknisiId:1}){id}}", token=rani)
    baru = ok("{cariPelanggan(statusJaringan:MENUNGGU_PEMASANGAN){data{userId}}}", token=admin)["cariPelanggan"]
    cek("admin melihat pendaftar baru", any(x["data"]["userId"] == rid for x in baru))
    err("pemasangan belum selesai", "mutation($p:Int!){aktivasiPelanggan(pelangganId:$p){nama}}", {"p": rid}, admin)

    budi_id = ok("{me{id}}", token=budi)["me"]["id"]
    tk = ok("mutation($p:Int!,$t:Int!){tugaskanPemasangan(pelangganId:$p,teknisiId:$t){id jenis status}}",
            {"p": rid, "t": budi_id}, admin)["tugaskanPemasangan"]
    cek("tiket PEMASANGAN dibuat (MENUNGGU)", tk["jenis"] == "PEMASANGAN" and tk["status"] == "MENUNGGU", tk)
    ok("mutation($i:Int!){terimaTiket(id:$i){status}}", {"i": tk["id"]}, budi)
    foto = upload_png(budi)
    lap = {"jenisTindakan": "Pemasangan baru", "catatanPerbaikan": "Tarik kabel dari ODP",
           "fotoPerangkatUrl": foto, "material": [{"nama": "Kabel Dropcore", "jumlah": 25, "satuan": "m"}]}
    SELESAI = "mutation($i:Int!,$l:LaporanPengerjaanInput!){selesaikanTiket(id:$i,input:$l){status material{nama}}}"
    err("wajib mengisi odp", SELESAI, {"i": tk["id"], "l": lap}, budi)
    err("tidak valid", SELESAI, {"i": tk["id"], "l": {**lap, "fotoPerangkatUrl": "/uploads/palsu.png",
        "odp": "ODP-MWR-01", "port": 3, "router": "ZTE F660", "serialNumber": "ZTEG123"}}, budi)
    r = ok(SELESAI, {"i": tk["id"], "l": {**lap, "odp": "ODP-MWR-01", "port": 3,
                                             "router": "ZTE F660", "serialNumber": "ZTEG12345678"}}, budi)
    cek("pemasangan SELESAI + material tercatat", r["selesaikanTiket"]["status"] == "SELESAI"
        and r["selesaikanTiket"]["material"][0]["nama"] == "Kabel Dropcore", r)
    p = me(rani)
    cek("data ODP terisi & lokasi TERVERIFIKASI", p["odp"] == "ODP-MWR-01"
        and p["statusVerifikasiLokasi"] == "TERVERIFIKASI", p)
    jt = hari_ini + timedelta(days=10)
    ok("mutation($p:Int!,$j:Date){aktivasiPelanggan(pelangganId:$p,jatuhTempoPertama:$j){nama}}",
       {"p": rid, "j": jt.isoformat()}, admin)
    p = me(rani)
    cek("pelanggan AKTIF, countdown 10 hari", p["statusJaringan"] == "AKTIF" and p["sisaHari"] == 10, p)

    bagian("2. Tagihan H-7, tolak & setujui bukti bayar")
    cek("belum ada tagihan sebelum H-7", ok(TAGIHAN_AKTIF, token=rani)["tagihanAktif"] is None)
    h = simulasi(admin, jt - timedelta(days=7))
    cek("tagihan terbit di H-7", h["tagihanTerbit"] == 1, h)
    t = ok(TAGIHAN_AKTIF, token=rani)["tagihanAktif"]
    cek("nomor INV & jumlah Rp150.000", t["nomor"].startswith(f"INV-{jt:%Y%m}") and t["jumlah"] == 150000, t)
    err("tidak valid", UNGGAH, {"t": t["id"], "u": "http://evil/x.png"}, rani)
    ok(UNGGAH, {"t": t["id"], "u": upload_png(rani)}, rani)
    err("sedang diverifikasi", UNGGAH, {"t": t["id"], "u": upload_png(rani)}, rani)
    antre = ok("{daftarTagihan(status:MENUNGGU_VERIFIKASI){id}}", token=admin)["daftarTagihan"]
    cek("muncul di antrean verifikasi admin", any(x["id"] == t["id"] for x in antre))
    err("alasan", "mutation($t:Int!){tolakPembayaran(tagihanId:$t,alasan:\" \"){status}}", {"t": t["id"]}, admin)
    r = ok("mutation($t:Int!){tolakPembayaran(tagihanId:$t,alasan:\"Nominal tidak terbaca\"){status alasanTolak}}",
           {"t": t["id"]}, admin)["tolakPembayaran"]
    cek("status DITOLAK + alasan", r["status"] == "DITOLAK" and "Nominal" in r["alasanTolak"], r)
    ok(UNGGAH, {"t": t["id"], "u": upload_png(rani)}, rani)
    cek("approve -> LUNAS", ok(SETUJUI, {"t": t["id"]}, admin)["setujuiPembayaran"]["status"] == "LUNAS")
    jt2 = date.fromisoformat(me(rani)["jatuhTempo"])
    cek("jatuh tempo maju 1 bulan", jt2.month != jt.month and jt2.day == jt.day, (jt, jt2))

    bagian("3. Isolir otomatis & buka isolir")
    simulasi(admin, jt2 - timedelta(days=7))
    h = simulasi(admin, jt2 + timedelta(days=1))
    cek("H+1 belum bayar -> isolir", h["isolir"] == 1 and me(rani)["statusJaringan"] == "ISOLIR", h)
    err("hanya untuk langganan berstatus aktif",
        "mutation($t:Int!){buatTiket(input:{jenisKendala:LOS_MERAH,deskripsi:\"x\",teknisiId:$t}){id}}",
        {"t": budi_id}, rani)
    bayar_lunas(rani, admin)
    p = me(rani)
    jt3 = date.fromisoformat(p["jatuhTempo"])
    cek("bayar saat isolir -> AKTIF lagi", p["statusJaringan"] == "AKTIF", p)

    bagian("4. Tenggang verifikasi (bukti sudah diunggah)")
    simulasi(admin, jt3 - timedelta(days=7))
    t = ok(TAGIHAN_AKTIF, token=rani)["tagihanAktif"]
    ok(UNGGAH, {"t": t["id"], "u": upload_png(rani)}, rani)
    h = simulasi(admin, jt3 + timedelta(days=2))
    cek("H+2 menunggu verifikasi -> belum diisolir", h["isolir"] == 0, h)
    h = simulasi(admin, jt3 + timedelta(days=3))
    cek("H+3 masih menunggu -> diisolir", h["isolir"] == 1, h)
    ok(SETUJUI, {"t": t["id"]}, admin)
    jt4 = date.fromisoformat(me(rani)["jatuhTempo"])

    bagian("5. Aturan H-3 & ganti paket")
    simulasi(admin, jt4 - timedelta(days=2))
    s = ok("{statusPengajuan{terkunci batasPengajuan}}", token=rani)["statusPengajuan"]
    cek("H-2 -> form terkunci", s["terkunci"] and s["batasPengajuan"] == (jt4 - timedelta(days=3)).isoformat(), s)
    err("sudah lewat", AJUKAN, {"i": {"jenis": "GANTI_PAKET", "paketTujuanId": p50["id"]}}, rani)
    simulasi(admin, jt4 - timedelta(days=5))  # tagihan periode ini sudah terbit
    err("sama dengan paket saat ini", AJUKAN, {"i": {"jenis": "GANTI_PAKET", "paketTujuanId": p20["id"]}}, rani)
    pg = ok(AJUKAN, {"i": {"jenis": "GANTI_PAKET", "paketTujuanId": p50["id"]}}, rani)["ajukanPerubahan"]
    cek("pengajuan valid H-3", pg["status"] == "MENUNGGU" and pg["validH3"], pg)
    err("menunggu persetujuan", AJUKAN, {"i": {"jenis": "GANTI_PAKET", "paketTujuanId": p50["id"]}}, rani)
    ok("mutation($i:Int!){setujuiPengajuan(id:$i){status}}", {"i": pg["id"]}, admin)
    p, t = me(rani), ok(TAGIHAN_AKTIF, token=rani)["tagihanAktif"]
    cek("paket berlaku periode berikutnya", p["paket"]["nama"] == p20["nama"]
        and p["paketBerikutnya"]["nama"] == p50["nama"], p)
    cek("tagihan belum dibayar ikut jadi Rp170.000", t["jumlah"] == 170000, t)
    bayar_lunas(rani, admin)
    p = me(rani)
    cek("setelah lunas paket jadi 50 Mbps", p["paket"]["nama"] == p50["nama"] and p["paketBerikutnya"] is None, p)
    jt5 = date.fromisoformat(p["jatuhTempo"])

    bagian("6. Pause / libur")
    d0 = jt5 - timedelta(days=12)
    simulasi(admin, d0)
    mulai, selesai = d0 + timedelta(days=1), d0 + timedelta(days=10)
    err("durasi pause", AJUKAN, {"i": {"jenis": "PAUSE", "alasan": "mudik", "tanggalMulai": mulai.isoformat(),
                                     "tanggalSelesai": (mulai + timedelta(days=2)).isoformat()}}, rani)
    pg = ok(AJUKAN, {"i": {"jenis": "PAUSE", "alasan": "Mudik lebaran", "tanggalMulai": mulai.isoformat(),
                           "tanggalSelesai": selesai.isoformat()}}, rani)["ajukanPerubahan"]
    ok("mutation($i:Int!){setujuiPengajuan(id:$i){status}}", {"i": pg["id"]}, admin)
    h = simulasi(admin, mulai)
    p = me(rani)
    cek("pause dimulai -> status PAUSE", h["pauseMulai"] == 1 and p["statusJaringan"] == "PAUSE", (h, p))
    cek("jatuh tempo digeser 10 hari", p["jatuhTempo"] == (jt5 + timedelta(days=10)).isoformat(), p)
    h = simulasi(admin, selesai + timedelta(days=1))
    cek("pause selesai -> AKTIF", h["pauseSelesai"] == 1 and me(rani)["statusJaringan"] == "AKTIF", h)

    bagian("7. Tiket perbaikan, chat, ulasan")
    ok("mutation{ubahStatusTeknisi(status:ONLINE){status}}", token=budi)
    online = ok("{teknisiOnline{userId nama}}", token=rani)["teknisiOnline"]
    cek("teknisi online tampil", [x["nama"] for x in online] == ["Budi Santoso"], online)
    ahmad_id = ok("{me{id}}", token=ahmad)["me"]["id"]
    BUAT = "mutation($t:Int!){buatTiket(input:{jenisKendala:LOS_MERAH,deskripsi:\"Lampu LOS merah\",teknisiId:$t}){id nomor status}}"
    err("sedang offline", BUAT, {"t": ahmad_id}, rani)
    tk = ok(BUAT, {"t": budi_id}, rani)["buatTiket"]
    cek("tiket MENUNGGU", tk["status"] == "MENUNGGU" and tk["nomor"].startswith("TKT-"), tk)
    err("masih punya tiket", BUAT, {"t": budi_id}, rani)
    err("tidak ditemukan", "query($i:Int!){tiket(id:$i){id}}", {"i": tk["id"]}, ahmad)
    ok("mutation($i:Int!){kirimPesan(tiketId:$i,isi:\"Pak, WiFi LOS merah\"){id}}", {"i": tk["id"]}, rani)
    ok("mutation($i:Int!){kirimPesan(tiketId:$i,isi:\"Baik Bu, saya cek\"){id}}", {"i": tk["id"]}, budi)
    chat = ok("query($i:Int!){pesanTiket(tiketId:$i){isi rolePengirim}}", {"i": tk["id"]}, rani)["pesanTiket"]
    cek("chat 2 arah tersimpan", [c["rolePengirim"] for c in chat] == ["PELANGGAN", "TEKNISI"], chat)
    ok("mutation($i:Int!){terimaTiket(id:$i){status}}", {"i": tk["id"]}, budi)
    cek("ringkasan tugas teknisi", ok("{ringkasanTugas{tiketAktif}}", token=budi)["ringkasanTugas"]["tiketAktif"] == 1)
    ok(SELESAI, {"i": tk["id"], "l": {**lap, "jenisTindakan": "Perbaikan kabel", "fotoPerangkatUrl": upload_png(budi)}}, budi)
    err("1 sampai 5", "mutation($i:Int!){beriUlasan(id:$i,rating:9){rating}}", {"i": tk["id"]}, rani)
    ok("mutation($i:Int!){beriUlasan(id:$i,rating:4,ulasan:\"Cepat\"){rating}}", {"i": tk["id"]}, rani)
    err("sudah dikirim", "mutation($i:Int!){beriUlasan(id:$i,rating:5){rating}}", {"i": tk["id"]}, rani)
    cek("rating teknisi diperbarui", ok("{me{teknisi{rating}}}", token=budi)["me"]["teknisi"]["rating"] == 4.0)

    bagian("8. Pencarian & hak akses")
    q = "{cariPelanggan(kata:\"mawar\"){nama data{odp router} tagihanBerjalan{id} riwayatTagihan{id} riwayatPerbaikan{nomor}}}"
    tek = ok(q, token=budi)["cariPelanggan"][0]
    adm = ok(q, token=admin)["cariPelanggan"][0]
    cek("teknisi lihat data teknis + riwayat perbaikan", tek["data"]["router"] == "ZTE F660"
        and len(tek["riwayatPerbaikan"]) == 2, tek)
    cek("teknisi TIDAK lihat data finansial", tek["riwayatTagihan"] == [], tek)
    cek("admin lihat riwayat tagihan", len(adm["riwayatTagihan"]) >= 4, adm)
    err("tidak memiliki akses", "{ringkasanAdmin{totalPelanggan}}", token=rani)
    err("tidak memiliki akses", "{cariPelanggan{nama}}", token=rani)
    err("sesi tidak valid", "{tagihanSaya{id}}")

    bagian("9. Dashboard admin, laporan, broadcast, notifikasi")
    k = ok("{ringkasanAdmin{totalPelanggan aktif lunas isolir pendingVerifikasi tiketTerbuka}}", token=admin)["ringkasanAdmin"]
    cek("KPI admin", k["totalPelanggan"] == 1 and k["aktif"] == 1, k)
    lk = ok("{laporanKeuangan{totalDitagih totalLunas bulanan{bulan}}}", token=admin)["laporanKeuangan"]
    cek("laporan keuangan terisi", lk["totalLunas"] > 0, lk)
    err("wajib mencantumkan jadwal", "mutation{kirimBroadcast(input:{judul:\"M\",isi:\"x\",kategori:MAINTENANCE,targetOdp:\"ODP-MWR-01\"}){id}}", token=admin)
    b = ok("mutation{kirimBroadcast(input:{judul:\"Maintenance ODP Mawar\",isi:\"Mati 13.00-15.00\",kategori:MAINTENANCE,"
           "targetOdp:\"ODP-MWR-01\",jadwalMulai:\"2026-12-20T13:00:00+07:00\"}){jumlahPenerima}}", token=admin)
    cek("broadcast ke ODP", b["kirimBroadcast"]["jumlahPenerima"] == 1, b)
    n = ok("{jumlahNotifikasiBelumDibaca notifikasiSaya(limit:1){judul broadcast{jadwalMulai}}}", token=rani)
    cek("notifikasi masuk + jadwal tercantum", n["jumlahNotifikasiBelumDibaca"] > 0
        and n["notifikasiSaya"][0]["broadcast"]["jadwalMulai"] is not None, n)
    ok("mutation{tandaiDibaca}", token=rani)
    cek("tandai semua dibaca", ok("{jumlahNotifikasiBelumDibaca}", token=rani)["jumlahNotifikasiBelumDibaca"] == 0)
    ok("mutation($u:String){simpanBanner(input:{judul:\"Promo Hari Raya\",deskripsi:\"Upgrade 50 Mbps\",gambarUrl:$u}){id}}",
       {"u": upload_png(admin)}, admin)
    cek("banner tampil di beranda", len(ok("{daftarBanner{judul}}")["daftarBanner"]) == 1)
    ok("mutation{ubahPengaturan(input:{bankNama:\"BRI\",bankNoRekening:\"0001\"}){rekening{bank}}}", token=admin)
    cek("pengaturan rekening berubah", ok("{pengaturan{rekening{bank}}}")["pengaturan"]["rekening"]["bank"] == "BRI")
    ok("mutation{simpanPaket(input:{nama:\"Home 100 Mbps\",kecepatanMbps:100,harga:250000}){id}}", token=admin)
    cek("paket baru tersedia", len(ok("{daftarPaket{id}}")["daftarPaket"]) == 3)

    bagian("10. Kelola akun teknisi")
    u = ok("mutation{tambahTeknisi(input:{nama:\"Citra\",email:\"citra@berconnect.id\",noWa:\"081299990000\","
           "password:\"citra12345\",sektor:\"Sektor 3\"}){id role}}", token=admin)["tambahTeknisi"]
    cek("teknisi baru bisa login", login("citra@berconnect.id", "citra12345") is not None)
    ok("mutation($u:Int!){ubahStatusAkun(userId:$u,aktif:false){aktif}}", {"u": u["id"]}, admin)
    err("dinonaktifkan", "mutation{login(email:\"citra@berconnect.id\",password:\"citra12345\"){token}}")

    bagian("11. Berhenti berlangganan")
    jt6 = date.fromisoformat(me(rani)["jatuhTempo"])
    simulasi(admin, jt6 - timedelta(days=5))
    err("konsekuensi", AJUKAN, {"i": {"jenis": "BERHENTI", "alasan": "Pindah rumah"}}, rani)
    pg = ok(AJUKAN, {"i": {"jenis": "BERHENTI", "alasan": "Pindah rumah", "setujuKonsekuensi": True}}, rani)["ajukanPerubahan"]
    ok("mutation($i:Int!){setujuiPengajuan(id:$i){status}}", {"i": pg["id"]}, admin)
    cek("berhenti dijadwalkan di jatuh tempo", me(rani)["berhentiPada"] == jt6.isoformat())
    cek("tagihan periode itu dibatalkan", ok(TAGIHAN_AKTIF, token=rani)["tagihanAktif"] is None)
    h = simulasi(admin, jt6)
    cek("status BERHENTI saat jatuh tempo", h["berhenti"] == 1 and me(rani)["statusJaringan"] == "BERHENTI", h)

    simulasi(admin, None)
    print(f"\n{'SEMUA LULUS' if not GAGAL else f'{len(GAGAL)} GAGAL: ' + ', '.join(GAGAL)}")
    sys.exit(1 if GAGAL else 0)


if __name__ == "__main__":
    main()
