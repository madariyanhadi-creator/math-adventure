import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/assets.dart';
import '../app/theme.dart';
import '../domain/adaptive.dart';
import '../domain/models.dart';
import '../state/app_state.dart';

/// Gerbang orang tua tetap terbuka 5 menit agar pindah ke Pengaturan dan kembali tidak perlu kode lagi.
final parentUnlockedAtProvider = StateProvider<DateTime?>((ref) => null);

bool isParentUnlocked(WidgetRef ref) {
  final t = ref.watch(parentUnlockedAtProvider);
  return t != null && DateTime.now().difference(t).inMinutes < 5;
}

class ParentCornerScreen extends ConsumerWidget {
  const ParentCornerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unlocked = isParentUnlocked(ref);
    return Scaffold(
      backgroundColor: AppColors.parentBg,
      body: SafeArea(
        child: Column(children: [
          ParentHeader(
            title: 'Pojok Orang Tua',
            onBack: () => context.go('/home'),
            trailing: unlocked
                ? IconButton(
                    tooltip: 'Pengaturan',
                    iconSize: 28,
                    onPressed: () => context.go('/parent/settings'),
                    icon: const Icon(Icons.settings_rounded, color: AppColors.navy),
                  )
                : null,
          ),
          Expanded(child: unlocked ? const _Dashboard() : const _Gate()),
        ]),
      ),
    );
  }
}

class ParentHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final Widget? trailing;
  const ParentHeader({super.key, required this.title, required this.onBack, this.trailing});

  @override
  Widget build(BuildContext context) => Container(
        height: 88,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: AppColors.parentLine)),
        ),
        child: Row(children: [
          IconButton.outlined(
            tooltip: 'Kembali',
            iconSize: 26,
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.navy),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: AppText.bodyText(22, weight: FontWeight.w800))),
          if (trailing != null) trailing!,
        ]),
      );
}

// ---------------------------------------------------------------- gerbang

class _Gate extends ConsumerStatefulWidget {
  const _Gate();
  @override
  ConsumerState<_Gate> createState() => _GateState();
}

class _GateState extends ConsumerState<_Gate> {
  late List<int> _code = _newCode();
  final List<int> _entered = [];
  String _msg = '';

  static List<int> _newCode() {
    final r = Random();
    return [for (var i = 0; i < 3; i++) 1 + r.nextInt(9)];
  }

  void _tap(int n) {
    setState(() {
      _entered.add(n);
      _msg = '';
    });
    if (_entered.length < 3) return;
    if (_entered.join() == _code.join()) {
      ref.read(parentUnlockedAtProvider.notifier).state = DateTime.now();
    } else {
      setState(() {
        _entered.clear();
        _code = _newCode();
        _msg = 'Belum cocok. Coba kode yang baru.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Angka ditulis dalam kata dan tidak dibacakan, supaya sulit dibuka anak yang belum lancar membaca.
    final words = _code.map((n) => numberWords[n]).join(', ');
    return ListView(padding: const EdgeInsets.fromLTRB(40, 32, 40, 24), children: [
      Text('Khusus orang tua', textAlign: TextAlign.center, style: AppText.bodyText(22, weight: FontWeight.w800)),
      const SizedBox(height: 8),
      Text('Ketuk angka berikut secara berurutan:',
          textAlign: TextAlign.center, style: AppText.bodyText(17, color: AppColors.navySoft, weight: FontWeight.w600)),
      const SizedBox(height: 12),
      Text(words, textAlign: TextAlign.center, style: AppText.bodyText(28, weight: FontWeight.w800)),
      const SizedBox(height: 20),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < 3; i++)
          Container(
            width: 56,
            height: 64,
            margin: const EdgeInsets.symmetric(horizontal: 7),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFD5DCE6), width: 2),
            ),
            child: Text(i < _entered.length ? '•' : '', style: AppText.bodyText(28, weight: FontWeight.w800)),
          ),
      ]),
      SizedBox(
        height: 30,
        child: Center(child: Text(_msg, style: AppText.bodyText(15, color: AppColors.navySoft))),
      ),
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.9,
        children: [
          for (final n in [1, 2, 3, 4, 5, 6, 7, 8, 9])
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFD5DCE6), width: 2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
              onPressed: () => _tap(n),
              child: Text('$n', style: AppText.bodyText(30, weight: FontWeight.w800)),
            ),
        ],
      ),
    ]);
  }
}

// ---------------------------------------------------------------- dasbor

class _Dashboard extends ConsumerWidget {
  const _Dashboard();

  static const _statusLabel = {
    MasteryStatus.notStarted: 'Belum mulai',
    MasteryStatus.learning: 'Belajar',
    MasteryStatus.practicing: 'Berlatih',
    MasteryStatus.mastered: 'Dikuasai',
  };
  static const _statusColors = {
    MasteryStatus.notStarted: (Color(0xFFEEF1F5), Color(0xFF5E6B80)),
    MasteryStatus.learning: (Color(0xFFFFF1D6), Color(0xFF7A5212)),
    MasteryStatus.practicing: (Color(0xFFE3F0FB), Color(0xFF1F5E92)),
    MasteryStatus.mastered: (Color(0xFFE3F4E7), Color(0xFF22663A)),
  };

  Widget _card(Widget child) => Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.parentLine),
        ),
        child: child,
      );

  Widget _title(String t) =>
      Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(t, style: AppText.bodyText(17, weight: FontWeight.w800)));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appProvider);
    final repo = ref.watch(repositoryProvider);
    final childId = s.profile?.id ?? 0;
    final practice = [
      for (final t in Topics.all)
        if ((s.mastery[t]?.window.length ?? 0) >= 3 &&
            (s.mastery[t]?.status == MasteryStatus.learning ||
                (s.mastery[t]?.window.where((w) => w.outcome != Outcome.independent).length ?? 0) >= 3))
          t,
    ];

    return ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 32), children: [
      _card(Row(children: [
        CircleAvatar(radius: 32, backgroundColor: AppColors.cream, backgroundImage: AssetImage(Assets.face(s.avatar))),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.nickname, style: AppText.bodyText(19, weight: FontWeight.w800)),
            Text(
              '${s.avatar == 'girl' ? 'Penjelajah perempuan' : 'Penjelajah laki-laki'}'
              '${s.profile != null ? ' · mulai ${s.profile!.createdAt.day}/${s.profile!.createdAt.month}/${s.profile!.createdAt.year}' : ''}',
              style: AppText.bodyText(14, color: AppColors.navySoft, weight: FontWeight.w600),
            ),
          ]),
        ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(72, 48)),
          onPressed: () => _editName(context, ref, s.nickname),
          child: const Text('Ubah'),
        ),
      ])),
      const SizedBox(height: 14),
      FutureBuilder<List<int>>(
        future: repo.minutesLast7Days(childId),
        builder: (context, snap) {
          final mins = snap.data ?? List<int>.filled(7, 0);
          final week = mins.fold<int>(0, (a, b) => a + b);
          return Column(children: [
            Row(children: [
              Expanded(child: _stat('${s.completed.length}/10', 'Dunia selesai')),
              const SizedBox(width: 12),
              Expanded(child: _stat('${s.rewards.length}', 'Stamp terkumpul')),
              const SizedBox(width: 12),
              Expanded(child: _stat('$week mnt', 'Main 7 hari')),
            ]),
            const SizedBox(height: 14),
            _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _title('Durasi bermain, 7 hari terakhir (menit)'),
              SizedBox(height: 130, child: _MinutesChart(mins)),
            ])),
          ]);
        },
      ),
      const SizedBox(height: 14),
      _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _title('Progres belajar per topik'),
        for (final t in Topics.all) _topicRow(t, s.mastery[t]),
      ])),
      const SizedBox(height: 14),
      _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _title('Perlu latihan lagi'),
        Text(
          practice.isEmpty
              ? 'Belum ada topik yang perlu perhatian khusus. Hebat!'
              : practice.map((t) => '• ${Topics.labels[t]}: beberapa jawaban terakhir masih dibantu petunjuk.').join('\n'),
          style: AppText.bodyText(15, weight: FontWeight.w600),
        ),
      ])),
      const SizedBox(height: 14),
      _card(Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Sertifikat', style: AppText.bodyText(17, weight: FontWeight.w800)),
            Text(s.certificate != null ? 'Sudah terbuka' : 'Terbuka setelah 10 dunia selesai',
                style: AppText.bodyText(14, color: AppColors.navySoft, weight: FontWeight.w600)),
          ]),
        ),
        TextButton(onPressed: () => context.go('/certificate'), child: const Text('Lihat')),
      ])),
      const SizedBox(height: 22),
      OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          side: const BorderSide(color: Color(0xFFE8C4BC), width: 2),
          foregroundColor: const Color(0xFF9A3B2C),
        ),
        onPressed: () => confirmReset(context, ref),
        child: const Text('Reset progres…'),
      ),
    ]);
  }

  Widget _stat(String value, String label) => _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: AppText.bodyText(24, weight: FontWeight.w800)),
        Text(label, style: AppText.bodyText(13, color: AppColors.navySoft)),
      ]));

  Widget _topicRow(String topic, TopicMastery? m) {
    final status = m?.status ?? MasteryStatus.notStarted;
    final colors = _statusColors[status]!;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFEEF1F5)))),
      child: Row(children: [
        Expanded(child: Text(Topics.labels[topic]!, style: AppText.bodyText(15))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: colors.$1, borderRadius: BorderRadius.circular(999)),
          child: Text(_statusLabel[status]!, style: AppText.bodyText(13, color: colors.$2, weight: FontWeight.w800)),
        ),
      ]),
    );
  }

  Future<void> _editName(BuildContext context, WidgetRef ref, String current) async {
    final c = TextEditingController(text: current);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nama panggilan'),
        content: TextField(controller: c, maxLength: 16, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Simpan')),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    final app = ref.read(appProvider.notifier);
    await app.saveProfile(name, ref.read(appProvider).avatar);
    await app.updateCertificateName(name.trim());
  }
}

/// Reset dengan konfirmasi dua langkah (dipakai juga di Pengaturan).
Future<void> confirmReset(BuildContext context, WidgetRef ref) async {
  final first = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Reset progres?'),
      content: const Text('Semua bintang, stiker, sertifikat, dan riwayat belajar di tablet ini akan dihapus.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Lanjut')),
      ],
    ),
  );
  if (first != true || !context.mounted) return;
  final second = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Yakin?'),
      content: const Text('Data yang sudah dihapus tidak bisa dikembalikan.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF9A3B2C)),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus progres'),
        ),
      ],
    ),
  );
  if (second == true) await ref.read(appProvider.notifier).resetProgress();
}

class _MinutesChart extends StatelessWidget {
  final List<int> mins;
  const _MinutesChart(this.mins);
  static const _days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  @override
  Widget build(BuildContext context) {
    final maxV = max(10, mins.fold<int>(0, (a, b) => a > b ? a : b));
    final today = DateTime.now();
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (var i = 0; i < 7; i++)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text('${mins[i]}', style: AppText.bodyText(12, color: AppColors.navySoft)),
              const SizedBox(height: 4),
              Container(
                height: 4 + 70 * mins[i] / maxV,
                decoration: BoxDecoration(
                  color: AppColors.adventureBlue,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8), bottom: Radius.circular(4)),
                ),
              ),
              const SizedBox(height: 4),
              Text(_days[today.subtract(Duration(days: 6 - i)).weekday - 1],
                  style: AppText.bodyText(12, color: AppColors.navySoft)),
            ]),
          ),
        ),
    ]);
  }
}
