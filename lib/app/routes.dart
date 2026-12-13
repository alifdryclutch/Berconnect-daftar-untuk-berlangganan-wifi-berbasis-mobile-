import 'package:get/get.dart';

import '../modules/admin/akun_admin_page.dart';
import '../modules/admin/akun_form_page.dart';
import '../modules/admin/admin_shell_page.dart';
import '../modules/admin/banner_form_page.dart';
import '../modules/admin/laporan_keuangan_page.dart';
import '../modules/admin/paket_page.dart';
import '../modules/admin/pengaturan_aplikasi_page.dart';
import '../modules/admin/tiket_admin_page.dart';
import '../modules/admin/bukti_page.dart';
import '../modules/admin/edit_pelanggan_page.dart';
import '../modules/admin/pelanggan_detail_page.dart';
import '../modules/admin/pendaftar_page.dart';
import '../modules/admin/pengajuan_admin_page.dart';
import '../modules/auth/login_page.dart';
import '../modules/auth/lupa_password_page.dart';
import '../modules/auth/register_page.dart';
import '../modules/auth/reset_password_page.dart';
import '../modules/pelanggan/akun/edit_profil_page.dart';
import '../modules/pelanggan/pengajuan/pengajuan_page.dart';
import '../modules/pelanggan/shell_page.dart';
import '../modules/pelanggan/tagihan/pembayaran_page.dart';
import '../modules/pelanggan/tagihan/status_pembayaran_page.dart';
import '../modules/pelanggan/tiket/chat_page.dart';
import '../modules/pelanggan/tiket/detail_tiket_page.dart';
import '../modules/pelanggan/tiket/lapor_kendala_page.dart';
import '../modules/splash/splash_page.dart';
import '../modules/teknisi/laporan_page.dart';
import '../modules/teknisi/riwayat_perbaikan_page.dart';
import '../modules/teknisi/teknisi_shell_page.dart';
import '../modules/teknisi/tiket_teknisi_page.dart';
import '../modules/umum/notifikasi_page.dart';
import '../modules/umum/syarat_page.dart';
import '../modules/umum/ubah_password_page.dart';

GetPage _hal<C extends GetxController>(
  String nama,
  GetPageBuilder page,
  C Function() ctrl,
) => GetPage(
  name: nama,
  page: page,
  binding: BindingsBuilder(() => Get.put<C>(ctrl())),
);

final appPages = <GetPage>[
  _hal('/', () => const SplashPage(), SplashController.new),
  // Auth
  _hal('/login', () => const LoginPage(), LoginController.new),
  _hal('/register', () => const RegisterPage(), RegisterController.new),
  _hal(
    '/lupa-password',
    () => const LupaPasswordPage(),
    LupaPasswordController.new,
  ),
  _hal(
    '/reset-password',
    () => const ResetPasswordPage(),
    ResetPasswordController.new,
  ),
  _hal('/syarat', () => const SyaratPage(), SyaratController.new),
  _hal(
    '/ubah-password',
    () => const UbahPasswordPage(),
    UbahPasswordController.new,
  ),
  // Pelanggan
  GetPage(
    name: '/pelanggan',
    page: () => const PelangganShellPage(),
    binding: PelangganBinding(),
  ),
  _hal('/pembayaran', () => const PembayaranPage(), PembayaranController.new),
  _hal(
    '/status-pembayaran',
    () => const StatusPembayaranPage(),
    StatusPembayaranController.new,
  ),
  _hal(
    '/lapor-kendala',
    () => const LaporKendalaPage(),
    LaporKendalaController.new,
  ),
  _hal('/tiket', () => const DetailTiketPage(), DetailTiketController.new),
  _hal('/chat', () => const ChatPage(), ChatController.new),
  _hal('/ganti-paket', () => const GantiPaketPage(), GantiPaketController.new),
  _hal('/pause', () => const PausePage(), PauseController.new),
  _hal('/berhenti', () => const BerhentiPage(), BerhentiController.new),
  _hal('/notifikasi', () => const NotifikasiPage(), NotifikasiController.new),
  _hal('/edit-profil', () => const EditProfilPage(), EditProfilController.new),
  // Admin
  GetPage(
    name: '/admin',
    page: () => const AdminShellPage(),
    binding: AdminBinding(),
  ),
  _hal(
    '/admin/pelanggan',
    () => const PelangganDetailPage(),
    PelangganDetailController.new,
  ),
  _hal(
    '/admin/pelanggan/edit',
    () => const EditPelangganPage(),
    EditPelangganController.new,
  ),
  _hal(
    '/admin/pengajuan',
    () => const PengajuanAdminPage(),
    PengajuanAdminController.new,
  ),
  _hal(
    '/admin/pendaftar',
    () => const PendaftarPage(),
    PendaftarController.new,
  ),
  GetPage(name: '/admin/bukti', page: () => const BuktiPage()),
  _hal(
    '/admin/teknisi/form',
    () => const AkunFormPage(),
    AkunFormController.new,
  ),
  _hal('/admin/tiket', () => const TiketAdminPage(), TiketAdminController.new),
  _hal('/admin/banner', () => const BannerFormPage(), BannerFormController.new),
  _hal('/admin/paket', () => const PaketPage(), PaketController.new),
  _hal(
    '/admin/laporan',
    () => const LaporanKeuanganPage(),
    LaporanKeuanganController.new,
  ),
  _hal('/admin/akun', () => const AkunAdminPage(), AkunAdminController.new),
  _hal(
    '/admin/pengaturan-aplikasi',
    () => const PengaturanAplikasiPage(),
    PengaturanAplikasiController.new,
  ),
  // Teknisi
  GetPage(
    name: '/teknisi',
    page: () => const TeknisiShellPage(),
    binding: TeknisiBinding(),
  ),
  _hal(
    '/teknisi/tiket',
    () => const TiketTeknisiPage(),
    TiketTeknisiController.new,
  ),
  _hal('/teknisi/laporan', () => const LaporanPage(), LaporanController.new),
  _hal(
    '/teknisi/riwayat',
    () => const RiwayatPerbaikanPage(),
    RiwayatPerbaikanController.new,
  ),
];
