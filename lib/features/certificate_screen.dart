import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../app/assets.dart';
import '../app/theme.dart';
import '../core/widgets.dart';
import '../state/app_state.dart';

const _months = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

String formatDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// Membuat sertifikat PDF A4 landscape, sepenuhnya offline.
Future<Uint8List> buildCertificatePdf({
  required String name,
  required DateTime date,
  required String avatar,
}) async {
  final title = pw.Font.ttf(await rootBundle.load('assets/fonts/Baloo2-ExtraBold.ttf'));
  final body = pw.Font.ttf(await rootBundle.load('assets/fonts/Nunito-Bold.ttf'));
  Future<pw.MemoryImage> img(String path) async =>
      pw.MemoryImage((await rootBundle.load(path)).buffer.asUint8List());
  final logo = await img(Assets.logo);
  final medal = await img(Assets.medal);
  final hero = await img(Assets.poseCelebrate(avatar));

  const gold = PdfColor.fromInt(0xFFE8B83E);
  const navy = PdfColor.fromInt(0xFF34445D);
  const brown = PdfColor.fromInt(0xFF8A5A3B);
  const coral = PdfColor.fromInt(0xFFD9643A);

  final doc = pw.Document(title: 'Sertifikat Math Adventure');
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4.landscape,
    margin: const pw.EdgeInsets.all(24),
    build: (ctx) => pw.Container(
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFFFFF8E6),
        border: pw.Border.all(color: gold, width: 10),
        borderRadius: pw.BorderRadius.circular(16),
      ),
      padding: const pw.EdgeInsets.fromLTRB(40, 28, 40, 28),
      child: pw.Stack(children: [
        pw.Positioned(left: 0, bottom: 0, child: pw.Image(hero, height: 170)),
        pw.Positioned(right: 0, bottom: 0, child: pw.Image(medal, height: 110)),
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
          pw.Image(logo, height: 70),
          pw.SizedBox(height: 10),
          pw.Text('Sertifikat Petualangan', style: pw.TextStyle(font: title, fontSize: 40, color: brown)),
          pw.SizedBox(height: 10),
          pw.Text('Diberikan dengan bangga kepada', style: pw.TextStyle(font: body, fontSize: 16, color: navy)),
          pw.SizedBox(height: 6),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 30),
            decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: gold, width: 3))),
            child: pw.Text(name, style: pw.TextStyle(font: title, fontSize: 48, color: coral)),
          ),
          pw.SizedBox(height: 14),
          pw.SizedBox(
            width: 460,
            child: pw.Text(
              'karena telah menjelajahi 10 dunia ajaib di Math Adventure dan menjadi Juara Mathland!',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(font: body, fontSize: 16, color: navy, lineSpacing: 4),
            ),
          ),
          pw.SizedBox(height: 40),
          pw.Text(formatDate(date), style: pw.TextStyle(font: body, fontSize: 14, color: navy)),
        ]),
      ]),
    ),
  ));
  return doc.save();
}

class CertificateScreen extends ConsumerWidget {
  const CertificateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appProvider);
    final cert = s.certificate;
    final unlocked = cert != null;
    final name = cert?.displayedName ?? s.nickname;
    final date = cert?.completionDate ?? DateTime.now();

    Future<void> printIt() async {
      await Printing.layoutPdf(
        name: 'Sertifikat Math Adventure',
        onLayout: (_) => buildCertificatePdf(name: name, date: date, avatar: s.avatar),
      );
    }

    Future<void> share() async {
      final bytes = await buildCertificatePdf(name: name, date: date, avatar: s.avatar);
      await Printing.sharePdf(bytes: bytes, filename: 'sertifikat-math-adventure.pdf');
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE9B8), AppColors.cream]),
        ),
        child: SafeArea(
          child: Column(children: [
            ScreenHeader(title: 'Sertifikat', onBack: () => context.go('/achievements')),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
                Text(unlocked ? 'Selamat, Juara Mathland!' : 'Sertifikat terbuka setelah 10 dunia selesai',
                    textAlign: TextAlign.center, style: AppText.title(28)),
                const SizedBox(height: 16),
                Opacity(opacity: unlocked ? 1 : 0.45, child: _CertificatePreview(name: name, date: date, avatar: s.avatar)),
                const SizedBox(height: 24),
                BigButton(label: 'Cetak Sertifikat', icon: Icons.print_rounded, onPressed: unlocked ? printIt : null),
                const SizedBox(height: 14),
                BigButton.secondary(label: 'Simpan atau Bagikan PDF', onPressed: unlocked ? share : null),
                const SizedBox(height: 18),
                Text(
                  'Nama di sertifikat bisa diubah di Pojok Orang Tua. Sertifikat ini kenang-kenangan permainan, bukan ijazah resmi.',
                  textAlign: TextAlign.center,
                  style: AppText.bodyText(15, color: AppColors.navySoft),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _CertificatePreview extends StatelessWidget {
  final String name;
  final DateTime date;
  final String avatar;
  const _CertificatePreview({required this.name, required this.date, required this.avatar});

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 1.414,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8E6),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.sunshineDeep, width: 7),
            boxShadow: const [BoxShadow(color: Color(0x2E34445D), blurRadius: 24, offset: Offset(0, 10))],
          ),
          padding: const EdgeInsets.all(14),
          child: Stack(children: [
            Positioned(left: 0, bottom: 0, child: Image.asset(Assets.poseCelebrate(avatar), height: 110)),
            Positioned(right: 0, bottom: 0, child: Image.asset(Assets.medal, height: 70)),
            Align(
              alignment: Alignment.topCenter,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(children: [
                  Image.asset(Assets.logo, height: 54),
                  Text('Sertifikat Petualangan', style: AppText.title(28, color: const Color(0xFF8A5A3B))),
                  Text('Diberikan dengan bangga kepada', style: AppText.bodyText(14)),
                  Text(name, style: AppText.title(36, color: AppColors.coralDeep)),
                  SizedBox(
                    width: 360,
                    child: Text('karena telah menjelajahi 10 dunia ajaib di Math Adventure dan menjadi Juara Mathland!',
                        textAlign: TextAlign.center, style: AppText.bodyText(14)),
                  ),
                  const SizedBox(height: 6),
                  Text(formatDate(date), style: AppText.bodyText(12, color: AppColors.navySoft)),
                ]),
              ),
            ),
          ]),
        ),
      );
}
