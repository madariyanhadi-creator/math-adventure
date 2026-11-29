import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/assets.dart';
import '../app/theme.dart';
import '../core/widgets.dart';
import '../state/app_state.dart';

class CharacterSelectScreen extends ConsumerStatefulWidget {
  const CharacterSelectScreen({super.key});
  @override
  ConsumerState<CharacterSelectScreen> createState() => _CharacterSelectScreenState();
}

class _CharacterSelectScreenState extends ConsumerState<CharacterSelectScreen> {
  late String _pick = ref.read(appProvider).avatar;
  late final TextEditingController _nick =
      TextEditingController(text: ref.read(appProvider).profile?.nickname ?? '');
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => ref.read(voiceProvider).speak('Pilih karakter petualanganmu!'));
  }

  @override
  void dispose() {
    _nick.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await ref.read(appProvider.notifier).saveProfile(_nick.text, _pick);
    if (mounted) context.go('/home');
  }

  Widget _card(String id, String label) {
    final on = _pick == id;
    return Expanded(
      child: Semantics(
        button: true,
        selected: on,
        label: label,
        child: GestureDetector(
          onTap: () => setState(() => _pick = id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.fromLTRB(8, 20, 8, 16),
            decoration: BoxDecoration(
              color: on ? Colors.white : Colors.white.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(36),
              border: Border.all(color: on ? AppColors.coral : Colors.transparent, width: 6),
              boxShadow: [
                BoxShadow(color: on ? AppColors.coralDeep : const Color(0xFFD8E3EC), offset: const Offset(0, 7)),
              ],
            ),
            child: Stack(clipBehavior: Clip.none, children: [
              Column(children: [
                SizedBox(height: 330, child: Image.asset(Assets.poseMain(id), fit: BoxFit.contain)),
                const SizedBox(height: 10),
                Text(label, style: AppText.title(21)),
              ]),
              if (on) Positioned(right: -14, top: -24, child: Image.asset(Assets.star, width: 60)),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppColors.skyBlue, AppColors.cream]),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Pilih Karakter\nPetualanganmu!', textAlign: TextAlign.center, style: AppText.title(36)),
              const SizedBox(height: 28),
              Row(children: [_card('boy', 'Anak Laki-laki'), const SizedBox(width: 20), _card('girl', 'Anak Perempuan')]),
              const SizedBox(height: 32),
              Text('Nama panggilan (diisi orang tua)', style: AppText.bodyText(16, color: AppColors.navySoft)),
              const SizedBox(height: 8),
              TextField(
                controller: _nick,
                maxLength: 16,
                textCapitalization: TextCapitalization.words,
                style: AppText.bodyText(22),
                decoration: InputDecoration(
                  hintText: 'Contoh: Adik',
                  counterText: '',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: const BorderSide(color: AppColors.skyBlue, width: 3)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: const BorderSide(color: AppColors.skyBlue, width: 3)),
                ),
              ),
              const SizedBox(height: 28),
              BigButton(label: 'Pilih Karakter Ini', onPressed: _saving ? null : _save),
            ]),
          ),
        ),
      ),
    );
  }
}
