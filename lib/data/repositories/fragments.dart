/// Potongan query GraphQL yang dipakai bersama.
const paketF = 'id nama kecepatanMbps harga';

const userF =
    '''
id email nama noWa role
pelanggan {
  kode alamatJalan rt rw kelurahan patokan latitude longitude odp port router statusVerifikasiLokasi
  statusJaringan jatuhTempo berhentiPada sisaHari
  paket { $paketF } paketBerikutnya { $paketF }
}
teknisi { userId nama noWa sektor status rating }
''';

const tagihanF =
    '''
id nomor periode jumlah jatuhTempo sisaHari status buktiUrl alasanTolak diunggahAt diverifikasiAt
paket { $paketF }
''';

const teknisiF = 'userId nama noWa sektor status rating';

const tiketF =
    '''
id nomor jenis jenisKendala deskripsi status
pelanggan { userId kode nama noWa alamat patokan latitude longitude odp port }
teknisi { $teknisiF }
jenisTindakan catatanPerbaikan fotoRedamanUrl fotoPerangkatUrl
material { nama jumlah satuan }
rating ulasan createdAt diterimaAt selesaiAt bisaDiubahSampai
''';

const pesanF = 'id pengirimId namaPengirim rolePengirim isi createdAt';

const pengajuanF =
    '''
id jenis status tanggalPengajuan tanggalMulai tanggalSelesai alasan alasanTolak
paketTujuan { $paketF }
''';

// ---------- khusus admin ----------
const pelangganRingkasF =
    'userId kode nama noWa alamat patokan latitude longitude odp port statusJaringan';

const pelangganDataF =
    '''
userId kode alamatJalan rt rw kelurahan patokan latitude longitude odp port router serialNumber statusVerifikasiLokasi
statusJaringan jatuhTempo berhentiPada sisaHari
paket { $paketF } paketBerikutnya { $paketF }
''';

const tagihanAdminF =
    '''
$tagihanF
pelanggan { $pelangganRingkasF }
''';

const tiketAdminF =
    '''
id nomor jenis jenisKendala deskripsi status
pelanggan { userId nama alamat patokan latitude longitude }
teknisi { $teknisiF }
jenisTindakan catatanPerbaikan fotoRedamanUrl fotoPerangkatUrl
material { nama jumlah satuan }
rating ulasan createdAt diterimaAt selesaiAt bisaDiubahSampai
''';

const pengajuanAdminF =
    '''
$pengajuanF
jatuhTempoSaatPengajuan batasH3 validH3
pelanggan { $pelangganRingkasF }
paketSaatIni { $paketF }
''';
