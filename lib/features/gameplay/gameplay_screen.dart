import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/assets.dart';
import '../../app/theme.dart';
import '../../core/voice.dart';
import '../../core/widgets.dart';
import '../../data/progress_repository.dart';
import '../../domain/models.dart';
import '../../domain/session.dart';
import '../../state/app_state.dart';
import '../level_complete_screen.dart';
import 'interactions.dart';
import 'visuals.dart';

class GameplayScreen extends ConsumerStatefulWidget {
  final int levelId;
  const GameplayScreen({super.key, required this.levelId});
  @override
  ConsumerState<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends ConsumerState<GameplayScreen> {
  late final LevelSession _session;
  late Question _q;
  AnswerFeedback? _feedback;
  bool _hint = false;
  int _attemptKey = 0;
  int? _playSessionId;
  bool _finishing = false;
  late final ProgressRepository _repo;
  late final VoiceService _voice;

  @override
  void initState() {
    super.initState();
    final app = ref.read(appProvider);
    final content = ref.read(contentProvider);
    final repo = ref.read(repositoryProvider);
    _repo = repo;
    _voice = ref.read(voiceProvider);
    final childId = app.profile?.id ?? 0;
    final sessionId = 's${DateTime.now().millisecondsSinceEpoch}';
    _session = LevelSession(
      level: content.level(widget.levelId),
      templatesByLevel: content.templatesByLevel,
      initialMastery: app.mastery,
      sessionId: sessionId,
      seed: Random().nextInt(1 << 30),
      onAnswer: (log) => repo.logAnswer(childId, sessionId, log),
      onMastery: (m) => ref.read(appProvider.notifier).updateMastery(m),
    );
    _q = _session.current;
    repo.startPlaySession(childId, widget.levelId).then((id) => _playSessionId = id);
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakQuestion());
  }

  @override
  void dispose() {
    final id = _playSessionId;
    if (id != null) _repo.endPlaySession(id);
    _voice.stop();
    super.dispose();
  }

  void _speakQuestion() => ref.read(voiceProvider).speak(_q.instruction);

  String get _avatar => ref.read(appProvider).avatar;

  Expr get _expr => switch (_feedback) {
        AnswerFeedback.correct => Expr.happy,
        AnswerFeedback.retry || AnswerFeedback.retryWithHint || AnswerFeedback.demo => Expr.encourage,
        null => _hint ? Expr.thinking : Expr.idle,
      };

  void _onSubmit(AnswerPayload payload) {
    if (_feedback != null) return;
    final r = _session.submit(payload);
    final voice = ref.read(voiceProvider);
    setState(() {
      _feedback = r.feedback;
      if (r.feedback == AnswerFeedback.retryWithHint) _hint = true;
    });
    switch (r.feedback) {
      case AnswerFeedback.correct:
        voice.speak(_praise[Random().nextInt(_praise.length)]);
      case AnswerFeedback.retry:
        voice.speak('Hampir! Yuk, coba sekali lagi.');
      case AnswerFeedback.retryWithHint:
        voice.speak('Lihat petunjuknya, ya. ${_q.hint.text}');
      case AnswerFeedback.demo:
        voice.speak('Ayo kita lihat jawabannya bersama. ${_describeAnswer(_q)}');
    }
  }

  static const _praise = [
    'Hebat! Jawabanmu benar!',
    'Pintar sekali!',
    'Wah, kamu berhasil!',
    'Keren! Benar!',
    'Mantap! Kamu hebat!',
  ];

  void _retry() {
    setState(() {
      _feedback = null;
      _attemptKey++;
    });
  }

  Future<void> _next() async {
    final q = _session.advance();
    if (q == null) {
      await _finish();
      return;
    }
    setState(() {
      _q = q;
      _feedback = null;
      _hint = false;
      _attemptKey++;
    });
    _speakQuestion();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    final completed = _session.isCompleted;
    var isNew = false;
    if (completed) {
      isNew = await ref.read(appProvider.notifier).completeLevel(widget.levelId, _session.slotsCorrect);
    }
    if (!mounted) return;
    context.go('/complete/${widget.levelId}',
        extra: LevelResult(completed: completed, isNewReward: isNew, slotsCorrect: _session.slotsCorrect));
  }

  void _pause() {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Istirahat dulu?', style: AppText.title(30)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: BigButton.secondary(
                  label: 'Ke Peta',
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    context.go('/map');
                  },
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                  child: BigButton(
                      label: 'Lanjut', height: 64, fontSize: 22, onPressed: () => Navigator.of(ctx).pop())),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lv = ref.watch(contentProvider).level(widget.levelId);
    final props = InteractionProps(
      q: _q,
      hint: _hint,
      reveal: _feedback == AnswerFeedback.demo,
      locked: _feedback != null,
      onSubmit: _onSubmit,
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _pause();
      },
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFDFF3E3), AppColors.cream],
              stops: [0, 0.6],
            ),
          ),
          child: SafeArea(
            child: Stack(children: [
              Column(children: [
                _header(lv),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 200),
                    child: Column(children: [
                      _questionCard(),
                      const SizedBox(height: 28),
                      buildInteraction(props, key: ValueKey('${_q.id}-$_attemptKey')),
                    ]),
                  ),
                ),
              ]),
              if (_feedback == null)
                Positioned(
                  left: 24,
                  bottom: 24,
                  child: _HintButton(
                    onPressed: () {
                      _session.requestHint();
                      setState(() => _hint = true);
                      ref.read(voiceProvider).speak(_q.hint.text);
                    },
                  ),
                ),
              if (_feedback != null) ..._feedbackLayer(),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _header(LevelInfo lv) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
        child: Row(children: [
          SquareIconButton(
              icon: Icons.pause_rounded, label: 'Jeda', edge: const Color(0xFFBFDCC6), onPressed: _pause),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(lv.world, style: AppText.title(24), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: ProgressPill(value: _session.slotIndex / SessionConfig.slots)),
                const SizedBox(width: 10),
                Text('${_session.displaySlot} / ${SessionConfig.slots}',
                    style: AppText.bodyText(16, weight: FontWeight.w800)),
              ]),
            ]),
          ),
          const SizedBox(width: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: FaceBadge(key: ValueKey(_expr), asset: Assets.expression(_avatar, _expr), size: 64),
          ),
        ]),
      );

  Widget _questionCard() => SoftCard(
        padding: const EdgeInsets.all(22),
        child: Column(children: [
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Semantics(
              button: true,
              label: 'Dengar instruksi',
              child: GestureDetector(
                onTap: _speakQuestion,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.adventureBlue,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: AppColors.blueDeep, offset: Offset(0, 5))],
                  ),
                  child: const Icon(Icons.volume_up_rounded, color: AppColors.navy, size: 34),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(child: Text(_q.instruction, style: AppText.title(28))),
          ]),
          if (_q.visual is! NoVisual) ...[
            const SizedBox(height: 24),
            QuestionVisualView(question: _q, hint: _hint),
          ],
          if (_hint && _feedback == null)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(color: const Color(0xFFF1ECFC), borderRadius: BorderRadius.circular(18)),
                child: Row(children: [
                  const Icon(Icons.lightbulb_rounded, color: AppColors.lavenderDeep),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_q.hint.text, style: AppText.bodyText(16))),
                ]),
              ),
            ),
        ]),
      );

  List<Widget> _feedbackLayer() {
    final fb = _feedback!;
    final correct = fb == AnswerFeedback.correct;
    final demo = fb == AnswerFeedback.demo;
    final title = switch (fb) {
      AnswerFeedback.correct => 'Hebat! Jawabanmu benar!',
      AnswerFeedback.retry => 'Yuk, coba sekali lagi!',
      AnswerFeedback.retryWithHint => 'Lihat petunjuknya, yuk!',
      AnswerFeedback.demo => 'Ayo lihat jawabannya bersama',
    };
    final sub = switch (fb) {
      AnswerFeedback.correct => null,
      AnswerFeedback.retry => 'Hitung pelan-pelan, ya.',
      AnswerFeedback.retryWithHint => _q.hint.text,
      AnswerFeedback.demo => _describeAnswer(_q),
    };
    return [
      if (correct) Positioned.fill(child: Container(color: const Color(0x5934445D))),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: Container(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
          decoration: BoxDecoration(
            color: correct ? const Color(0xFFFFF3C9) : const Color(0xFFF1ECFC),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
            boxShadow: const [BoxShadow(color: Color(0x2634445D), blurRadius: 24, offset: Offset(0, -6))],
          ),
          child: correct
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  Stack(clipBehavior: Clip.none, children: [
                    FaceBadge(asset: Assets.expression(_avatar, Expr.happy), size: 170),
                    Positioned(right: -34, top: -10, child: Image.asset(Assets.star, width: 96)),
                  ]),
                  const SizedBox(height: 16),
                  Text(title, textAlign: TextAlign.center, style: AppText.title(32)),
                  const SizedBox(height: 20),
                  SizedBox(width: 320, child: BigButton(label: 'Lanjut', onPressed: _next)),
                ])
              : Row(children: [
                  FaceBadge(asset: Assets.expression(_avatar, Expr.encourage), size: 120),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text(title, style: AppText.title(28)),
                      if (sub != null) ...[
                        const SizedBox(height: 4),
                        Text(sub, style: AppText.bodyText(17, color: AppColors.navySoft)),
                      ],
                      const SizedBox(height: 14),
                      demo
                          ? BigButton(label: 'Lanjut', height: 64, fontSize: 24, onPressed: _next)
                          : BigButton.secondary(label: 'Coba Lagi', onPressed: _retry),
                    ]),
                  ),
                ]),
        ),
      ),
    ];
  }

  static String _describeAnswer(Question q) {
    final a = q.answer;
    switch (a) {
      case OptionAnswer():
        final o = q.options.firstWhere((x) => x.id == a.optionId);
        if (o.number != null) return 'Jawabannya ${o.number}.';
        if (o.group != null) return 'Jawabannya kelompok yang berisi ${o.group!.count}.';
        return 'Jawabannya ${shapeNames[o.shape!.kind]} ini.';
      case CountAnswer():
        return 'Jumlahnya ${a.count}. Ayo hitung bersama sampai ${a.count}.';
      case IdSetAnswer():
        return 'Ada ${a.ids.length} yang benar, lihat yang menyala.';
      case OrderAnswer():
        final nums = [for (final id in a.ids) q.items.firstWhere((i) => i.id == id).number];
        return nums.every((n) => n != null) ? 'Urutannya ${nums.join(', ')}.' : 'Dari yang paling kecil ke yang paling besar.';
      case PairsAnswer():
        return 'Setiap angka cocok dengan kelompok yang jumlahnya sama.';
    }
  }
}

class _HintButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _HintButton({required this.onPressed});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 210,
        child: BigButton(
          label: 'Petunjuk',
          icon: Icons.lightbulb_rounded,
          color: AppColors.lavender,
          edge: AppColors.lavenderDeep,
          height: 68,
          fontSize: 22,
          onPressed: onPressed,
        ),
      );
}
