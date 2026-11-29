import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/theme.dart';
import '../state/app_state.dart';
import 'parent_corner_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isParentUnlocked(ref)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => context.go('/parent'));
      return const Scaffold(backgroundColor: AppColors.parentBg);
    }
    final s = ref.watch(appProvider).settings;
    final ctrl = ref.read(appProvider.notifier);

    Widget toggle(IconData icon, String label, String sub, bool value, ValueChanged<bool> onChanged) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: const Color(0xFFE3F3FB), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: AppColors.navy),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: AppText.bodyText(19, weight: FontWeight.w800)),
                Text(sub, style: AppText.bodyText(14, color: AppColors.navySoft, weight: FontWeight.w600)),
              ]),
            ),
            Transform.scale(scale: 1.3, child: Switch(value: value, onChanged: onChanged)),
          ]),
        );

    Widget group(List<Widget> children) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.parentLine),
          ),
          child: Column(children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: Color(0xFFEEF1F5)),
              children[i],
            ],
          ]),
        );

    Widget label(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(6, 18, 6, 8),
          child: Text(t, style: AppText.bodyText(14, color: AppColors.navySoft, weight: FontWeight.w800)),
        );

    return Scaffold(
      backgroundColor: AppColors.parentBg,
      body: SafeArea(
        child: Column(children: [
          ParentHeader(title: 'Pengaturan', onBack: () => context.go('/parent')),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
              label('SUARA'),
              group([
                toggle(Icons.music_note_rounded, 'Musik latar', 'Lagu lembut di peta dan menu', s.music,
                    (v) => ctrl.updateSettings(s.copyWith(music: v))),
                toggle(Icons.volume_up_rounded, 'Efek suara', 'Bunyi saat mengetuk dan mendapat bintang', s.sfx,
                    (v) => ctrl.updateSettings(s.copyWith(sfx: v))),
                toggle(Icons.record_voice_over_rounded, 'Instruksi suara',
                    'Soal dibacakan otomatis. Disarankan tetap nyala', s.voice,
                    (v) => ctrl.updateSettings(s.copyWith(voice: v))),
              ]),
              label('UMUM'),
              group([
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                  title: Text('Bahasa', style: AppText.bodyText(19, weight: FontWeight.w800)),
                  subtitle: const Text('Bahasa lain menyusul di versi berikutnya'),
                  trailing: Text('Bahasa Indonesia', style: AppText.bodyText(16, weight: FontWeight.w800)),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                  title: Text('Tentang Math Adventure', style: AppText.bodyText(19, weight: FontWeight.w800)),
                  trailing: Text('Versi 1.0 · offline', style: AppText.bodyText(15, color: AppColors.navySoft)),
                ),
              ]),
              const SizedBox(height: 24),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  side: const BorderSide(color: Color(0xFFE8C4BC), width: 2),
                  foregroundColor: const Color(0xFF9A3B2C),
                ),
                onPressed: () => confirmReset(context, ref),
                child: const Text('Reset progres…'),
              ),
              const SizedBox(height: 10),
              Text(
                'Reset menghapus bintang, stiker, dan riwayat belajar di tablet ini. Ada konfirmasi dua langkah sebelum data dihapus.',
                style: AppText.bodyText(14, color: AppColors.navySoft, weight: FontWeight.w600),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
