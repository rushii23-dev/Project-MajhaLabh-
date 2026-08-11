import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'reveal_screen.dart';

/// The onboarding questions, one at a time.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _index = 0;

  /// True while the chosen answer is being shown before the question changes.
  /// Also the guard against a double tap sending someone two questions on.
  bool _advancing = false;

  /// Which way the next question should come in from — so going back looks
  /// like going back.
  bool _forwards = true;

  /// Only the one-at-a-time questions. Anything marked `"step": "details"` in
  /// questions.json was already answered on the details form.
  List<Question> get _questions => app.onboardingQuestions;
  Question get _q => _questions[_index];

  bool get _answered => app.isAnswered(_q);

  /// Long enough to see the tile fill in and register that the tap landed,
  /// short enough that nobody thinks the app has stalled. Under reduced motion
  /// it still pauses — the beat is feedback, not decoration, and jumping
  /// instantly would leave someone unsure what they just picked.
  static const _confirmPause = Duration(milliseconds: 260);

  /// A single-answer question needs no Next button: choosing *is* the answer,
  /// and a second tap to confirm it is a tap that helps nobody. Multi-select
  /// still needs one, because the app cannot know when you have finished
  /// choosing.
  void _pickSingle(String value) {
    if (_advancing) return;
    app.answer(_q.field, value);
    setState(() => _advancing = true);

    Future.delayed(
        Motion.reduced(context)
            ? const Duration(milliseconds: 120)
            : _confirmPause, () {
      if (!mounted) return;
      _advancing = false;
      _next();
    });
  }

  void _toggleMulti(String value) {
    final current = (app.profile[_q.field] as List?)?.cast<String>() ?? [];
    final next = [...current];
    if (value == 'none') {
      next
        ..clear()
        ..add('none');
    } else {
      next.remove('none');
      next.contains(value) ? next.remove(value) : next.add(value);
    }
    app.answer(_q.field, next);
    setState(() {});
  }

  void _next() {
    if (_index < _questions.length - 1) {
      setState(() {
        _forwards = true;
        _index++;
      });
    } else {
      app.computeEligible();
      Navigator.of(context).pushReplacement(Motion.route(const RevealScreen()));
    }
  }

  void _back() {
    if (_index > 0) {
      setState(() {
        _forwards = false;
        _index--;
      });
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final c = AppColors.of(context);
        final total = _questions.length;
        final last = _index == total - 1;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: c.screen,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: c.ink),
              tooltip: app.t('Back', 'मागे'),
              onPressed: _back,
            ),
            actions: const [LangToggle()],
          ),
          body: SafeArea(
            child: PagePad(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Progress(step: _index + 1, total: total),
                  const SizedBox(height: 10),
                  Text(
                    app.t('Question ${_index + 1} of $total',
                        '${app.digits('$total')} पैकी प्रश्न ${app.digits('${_index + 1}')}'),
                    style: AppText.label(context),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: _QuestionIn(
                      index: _index,
                      forwards: _forwards,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(app.tr(_q.text),
                              style: AppText.title(context, size: 23)),
                          const SizedBox(height: 20),
                          Expanded(
                            child: ListView.separated(
                              itemCount: _q.options.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 11),
                              itemBuilder: (context, i) {
                                final opt = _q.options[i];
                                final selected = _q.isMulti
                                    ? ((app.profile[_q.field] as List?)
                                            ?.contains(opt.value) ??
                                        false)
                                    : app.profile[_q.field] == opt.value;
                                return _OptionTile(
                                  label: app.tr(opt.label),
                                  selected: selected,
                                  multi: _q.isMulti,
                                  onTap: () => _q.isMulti
                                      ? _toggleMulti(opt.value)
                                      : _pickSingle(opt.value),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Only multi-select needs a button. On a single-answer
                  // question the tap *is* the answer, so asking for a second
                  // one would be a tap that helps nobody.
                  if (_q.isMulti) ...[
                    const SizedBox(height: 12),
                    AnimatedOpacity(
                      opacity: _answered ? 1 : 0.4,
                      duration: Motion.duration(context, Motion.fast),
                      child: IgnorePointer(
                        ignoring: !_answered,
                        child: SizedBox(
                          width: double.infinity,
                          child: PillButton(
                            label: last
                                ? app.t('See my schemes', 'माझ्या योजना बघा')
                                : app.t('Next', 'पुढे'),
                            onTap: _next,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Carries the next question in from the side it came from — right when moving
/// on, left when going back — so the direction of travel is legible without
/// reading the progress bar.
///
/// Only the arriving question is animated. There is no crossfade with the
/// outgoing one: two overlapping lists of options on a cheap phone is a lot of
/// work for something nobody would notice.
class _QuestionIn extends StatelessWidget {
  final int index;
  final bool forwards;
  final Widget child;
  const _QuestionIn(
      {required this.index, required this.forwards, required this.child});

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return child;
    return TweenAnimationBuilder<double>(
      // Keyed by the question, so each one plays its entrance exactly once.
      key: ValueKey('question-$index'),
      tween: Tween(begin: 0, end: 1),
      duration: Motion.normal,
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset((forwards ? 26 : -26) * (1 - t), 0),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// A single bar that fills smoothly, rather than a row of segments that snap.
/// It has to read at a glance as "nearly done" — that is what keeps someone
/// answering the seventh question.
class _Progress extends StatelessWidget {
  final int step, total;
  const _Progress({required this.step, required this.total});
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      label: app.t('Question $step of $total',
          '${app.digits('$total')} पैकी प्रश्न ${app.digits('$step')}'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Stack(
          children: [
            Container(height: 6, color: c.line2),
            LayoutBuilder(
              builder: (context, constraints) => AnimatedContainer(
                duration: Motion.duration(context, Motion.normal),
                curve: Curves.easeOutCubic,
                height: 6,
                width: constraints.maxWidth * (step / total),
                decoration: BoxDecoration(
                  color: c.fill,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String label;
  final bool selected, multi;
  final VoidCallback onTap;
  const _OptionTile({
    required this.label,
    required this.selected,
    required this.multi,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      // A single-answer question behaves like a radio, a multi like a checkbox.
      // Screen readers announce those differently, and the difference matters
      // on the "does any of this apply to you" question.
      inMutuallyExclusiveGroup: !multi,
      checked: multi ? selected : null,
      selected: multi ? null : selected,
      child: PressResponse(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: AnimatedContainer(
          duration: Motion.duration(context, Motion.fast),
          constraints: const BoxConstraints(minHeight: kTapTarget),
          decoration: BoxDecoration(
            color: selected ? c.fill : Colors.transparent,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: selected ? c.fill : c.line2),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              Expanded(
                child: Text(label,
                    style: AppText.bodyText(context,
                        size: 17, color: selected ? c.onFill : c.ink2)),
              ),
              if (selected) Icon(Icons.check, size: 20, color: c.onFill),
            ],
          ),
        ),
      ),
    );
  }
}
