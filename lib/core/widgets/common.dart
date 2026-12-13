import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../app/theme.dart';
import '../../data/models/status.dart';
import '../base_controller.dart';
import 'feedback.dart';

/// Kartu putih bergaris tepi (gaya kartu di semua mockup).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.warna = AppColors.surface,
    this.garis = AppColors.border,
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color warna;
  final Color garis;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: warna,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: garis),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Badge status berbentuk pil: "• AKTIF".
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.info, {super.key});

  final InfoStatus info;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: info.latar,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: info.warna,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            info.label.toUpperCase(),
            style: TextStyle(
              color: info.warna,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

enum Nada { info, sukses, peringatan, bahaya }

/// Kotak keterangan berwarna (mis. "Pastikan nominal terbaca jelas...").
class InfoBox extends StatelessWidget {
  const InfoBox({
    super.key,
    required this.pesan,
    this.judul,
    this.nada = Nada.info,
    this.ikon,
  });

  final String? judul;
  final String pesan;
  final Nada nada;
  final IconData? ikon;

  @override
  Widget build(BuildContext context) {
    final (warna, latar, ikonDefault) = switch (nada) {
      Nada.info => (AppColors.info, AppColors.infoSoft, Icons.info_outline),
      Nada.sukses => (
        AppColors.success,
        AppColors.successSoft,
        Icons.check_circle_outline,
      ),
      Nada.peringatan => (
        AppColors.warning,
        AppColors.warningSoft,
        Icons.warning_amber_rounded,
      ),
      Nada.bahaya => (
        AppColors.danger,
        AppColors.dangerSoft,
        Icons.error_outline,
      ),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon ?? ikonDefault, color: warna, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (judul != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      judul!,
                      style: TextStyle(
                        color: warna,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                Text(
                  pesan,
                  style: TextStyle(
                    color: judul == null ? warna : AppColors.text,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Baris "Label ...... Nilai" di dalam kartu detail.
class BarisInfo extends StatelessWidget {
  const BarisInfo(this.label, this.nilai, {super.key, this.tebal = false});

  final String label;
  final String nilai;
  final bool tebal;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              nilai,
              style: TextStyle(
                fontWeight: tebal ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class JudulBagian extends StatelessWidget {
  const JudulBagian(this.teks, {super.key, this.aksi});

  final String teks;
  final Widget? aksi;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(teks, style: Theme.of(context).textTheme.titleMedium),
          ),
          ?aksi,
        ],
      ),
    );
  }
}

/// Label di atas input form.
class Kolom extends StatelessWidget {
  const Kolom({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class AvatarInisial extends StatelessWidget {
  const AvatarInisial(this.inisial, {super.key, this.radius = 26});

  final String inisial;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primarySoft,
      child: Text(
        inisial,
        style: TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
          fontSize: radius * 0.6,
        ),
      ),
    );
  }
}

class KosongView extends StatelessWidget {
  const KosongView({
    super.key,
    required this.ikon,
    required this.judul,
    required this.pesan,
    this.aksi,
  });

  final IconData ikon;
  final String judul;
  final String pesan;
  final Widget? aksi;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          Icon(ikon, size: 36, color: AppColors.textMuted),
          const SizedBox(height: 10),
          Text(
            judul,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            pesan,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          if (aksi != null) ...[const SizedBox(height: 14), aksi!],
        ],
      ),
    );
  }
}

/// Menampilkan loading / error (+ tombol coba lagi) / isi, sesuai status controller.
class Muat extends StatelessWidget {
  const Muat({super.key, required this.controller, required this.builder});

  final BaseController controller;
  final Widget Function() builder;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.loading.value) {
        return const Center(child: CircularProgressIndicator());
      }
      final err = controller.error.value;
      if (err != null) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off,
                  size: 40,
                  color: AppColors.textMuted,
                ),
                const SizedBox(height: 12),
                Text(err, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: controller.muat,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        );
      }
      return builder();
    });
  }
}

/// Tombol utama dengan indikator loading.
class TombolUtama extends StatelessWidget {
  const TombolUtama({
    super.key,
    required this.label,
    required this.onPressed,
    this.sibuk = false,
    this.ikon,
    this.warna,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool sibuk;
  final IconData? ikon;
  final Color? warna;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: warna == null
          ? null
          : FilledButton.styleFrom(backgroundColor: warna),
      onPressed: sibuk ? null : onPressed,
      child: sibuk
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (ikon != null) ...[
                  Icon(ikon, size: 20),
                  const SizedBox(width: 8),
                ],
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
              ],
            ),
    );
  }
}

/// Area tombol di bagian bawah layar (mockup: tombol aksi menempel di bawah).
class AreaTombolBawah extends StatelessWidget {
  const AreaTombolBawah({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Bagian isi layar yang bisa di-scroll dan ditarik untuk refresh.
/// `form: true` membangun semua kolom sekaligus agar validasi tidak melewatkan
/// kolom yang sedang di luar layar.
class IsiLayar extends StatelessWidget {
  const IsiLayar({
    super.key,
    required this.children,
    this.onRefresh,
    this.form = false,
  });

  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final bool form;

  @override
  Widget build(BuildContext context) {
    if (form) {
      return FormGulir(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: children,
      );
    }
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: children,
    );
    return onRefresh == null
        ? list
        : RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}

String? wajibDiisi(String? v, String nama) =>
    (v == null || v.trim().isEmpty) ? '$nama wajib diisi' : null;

extension GetSafe on GetInterface {
  /// Argumen rute dengan tipe tertentu.
  T arg<T>() => Get.arguments as T;
}

/// Isi form yang bisa di-scroll; semua kolom dibangun (beda dengan ListView yang malas).
class FormGulir extends StatelessWidget {
  const FormGulir({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.all(16),
  });

  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: padding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// Validasi form. Jika ada yang salah: tampilkan pesan & gulir ke kolom pertama yang salah.
bool validasiForm(GlobalKey<FormState> key) {
  final state = key.currentState;
  if (state == null) return false;
  if (state.validate()) return true;
  tampilError('Ada isian yang belum benar. Periksa kolom bertanda merah.');
  BuildContext? target;
  void cari(Element e) {
    if (target != null) return;
    if (e is StatefulElement &&
        e.state is FormFieldState &&
        (e.state as FormFieldState).hasError) {
      target = e;
      return;
    }
    e.visitChildren(cari);
  }

  (key.currentContext as Element?)?.visitChildren(cari);
  final t = target;
  if (t != null && t.mounted) {
    Scrollable.ensureVisible(
      t,
      duration: const Duration(milliseconds: 300),
      alignment: 0.2,
    );
  }
  return false;
}

// ---------- pembatas input ----------

/// Hanya angka 0-9 (RT/RW, port, kecepatan, harga, urutan).
final hanyaAngka = <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly];

/// Angka desimal (jumlah material): 0-9 dengan satu pemisah "," atau ".".
final angkaDesimal = <TextInputFormatter>[
  FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d*')),
];

/// Nomor HP / WhatsApp: angka dan "+".
final nomorHp = <TextInputFormatter>[
  FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
];

/// Nomor rekening: angka dan "-".
final nomorRekening = <TextInputFormatter>[
  FilteringTextInputFormatter.allow(RegExp(r'[0-9-]')),
];

/// "2,5" atau "2.5" -> 2.5
double? parseDesimal(String s) =>
    double.tryParse(s.trim().replaceAll(',', '.'));
