import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'onboarding_screen.dart';

/// "Your details" — the front door, asked once before the question flow.
///
/// This is deliberately *not* a login. There is no account, no password, no
/// phone number and no OTP: nothing here leaves the phone, so there is nothing
/// for an account to protect. What it does instead is the useful half of what a
/// sign-up screen is for — say who is being checked, and gather the couple of
/// facts a person knows without having to think.
///
/// Which questions appear here is a content decision: anything marked
/// `"step": "details"` in questions.json. They are ordinary questions to the
/// eligibility engine, so a scheme can filter on `district` the same way it
/// filters on `ageBand`.
class DetailsScreen extends StatefulWidget {
  const DetailsScreen({super.key});
  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  late final TextEditingController _name =
      TextEditingController(text: app.active.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _continue() {
    // A name is a courtesy, not a requirement — an empty one leaves the
    // profile called "My details", which is what it is called today.
    final typed = _name.text.trim();
    if (typed.isNotEmpty) app.renameProfile(app.activeProfileId, typed);
    Navigator.of(context)
        .pushReplacement(Motion.route(const OnboardingScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final c = AppColors.of(context);
        final questions = app.detailQuestions;
        final ready = app.detailsComplete;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: c.screen,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: c.ink),
              tooltip: app.t('Back', 'मागे'),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            actions: const [LangToggle()],
          ),
          body: SafeArea(
            child: PagePad(
              scrollable: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(app.t('Your details', 'तुमची माहिती'),
                      style: AppText.title(context, size: 26)),
                  const SizedBox(height: 8),
                  Text(
                    app.t(
                        'A few things about you, so we only show schemes you can actually claim.',
                        'तुमच्याबद्दल थोडी माहिती, म्हणजे तुम्हाला खरोखर मिळू शकतील त्याच योजना आम्ही दाखवू.'),
                    style: AppText.bodyText(context, size: 17),
                  ),
                  const SizedBox(height: 18),
                  const _PrivacyNote(),
                  const SizedBox(height: 26),

                  Text(app.t('What should we call you?', 'तुम्हाला काय म्हणू?'),
                      style: AppText.heading(context, size: 17)),
                  const SizedBox(height: 4),
                  Text(app.t('Optional', 'ऐच्छिक'),
                      style: AppText.label(context)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    style: AppText.bodyText(context, size: 17),
                    decoration: InputDecoration(
                      hintText: app.t('Your name', 'तुमचं नाव'),
                      hintStyle: AppText.bodyText(context, size: 17, color: c.inkSoft),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 15),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide(color: c.line2),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide(color: c.fill, width: 2),
                      ),
                    ),
                  ),

                  for (final q in questions) ...[
                    const SizedBox(height: 26),
                    _DetailField(question: q),
                  ],

                  const SizedBox(height: 30),
                  AnimatedOpacity(
                    opacity: ready ? 1 : 0.4,
                    duration: Motion.duration(context, Motion.fast),
                    child: IgnorePointer(
                      ignoring: !ready,
                      child: SizedBox(
                        width: double.infinity,
                        child: PillButton(
                          label: app.t('Continue', 'पुढे'),
                          onTap: _continue,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The trust beat this screen exists to earn.
///
/// A form asking about caste and income is the moment someone decides whether
/// to keep going, so the promise is made here rather than buried in settings —
/// including the promise about what we will *never* ask for, because that is
/// what tells a phishing app apart from a real one.
class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.sageDeep.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.sageDeep.withValues(alpha: 0.28)),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline, size: 18, color: c.sageDeep),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.t('This stays on your phone.',
                      'ही माहिती तुमच्या फोनवरच राहते.'),
                  style: AppText.heading(context, size: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  app.t(
                      'Nothing is sent anywhere. We never ask for your Aadhaar number, your bank details, or an OTP — no genuine helper app needs them.',
                      'काहीही कुठेही पाठवलं जात नाही. आम्ही तुमचा आधार क्रमांक, बँक तपशील किंवा OTP कधीच विचारत नाही — खऱ्या मदत अ‍ॅपला त्यांची गरज नसते.'),
                  style: AppText.label(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One detail question. A short option set is laid out as tappable chips; a
/// long one (the 36 districts) opens a searchable picker instead, because
/// scrolling a list that long to find your own district is miserable.
class _DetailField extends StatelessWidget {
  final Question question;
  const _DetailField({required this.question});

  String? get _selectedLabel {
    final value = app.profile[question.field];
    for (final o in question.options) {
      if (o.value == value) return app.tr(o.label);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final chosen = _selectedLabel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(app.tr(question.text),
            style: AppText.heading(context, size: 17)),
        const SizedBox(height: 12),
        if (question.isLongList)
          PressResponse(
            onTap: () async {
              final picked = await Navigator.of(context).push<String>(
                  Motion.route(_OptionPicker(question: question)));
              if (picked != null) app.answer(question.field, picked);
            },
            borderRadius: BorderRadius.circular(15),
            child: Container(
              constraints: const BoxConstraints(minHeight: kTapTarget),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: chosen == null ? c.line2 : c.fill),
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      chosen ?? app.t('Choose', 'निवडा'),
                      style: AppText.bodyText(context,
                          size: 17, color: chosen == null ? c.inkSoft : c.ink),
                    ),
                  ),
                  Icon(Icons.expand_more, size: 22, color: c.inkSoft),
                ],
              ),
            ),
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final o in question.options)
                _Choice(
                  label: app.tr(o.label),
                  selected: app.profile[question.field] == o.value,
                  onTap: () => app.answer(question.field, o.value),
                ),
            ],
          ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Choice(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      child: PressResponse(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: AnimatedContainer(
          duration: Motion.duration(context, Motion.fast),
          constraints: const BoxConstraints(minHeight: kTapTarget),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.fill : Colors.transparent,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: selected ? c.fill : c.line2),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Text(label,
              style: AppText.bodyText(context,
                  size: 17, color: selected ? c.onFill : c.ink2)),
        ),
      ),
    );
  }
}

/// A full-screen searchable list. Typing is a shortcut, never the only way in:
/// the whole list is there to scroll for anyone who would rather recognise
/// their district than spell it.
class _OptionPicker extends StatefulWidget {
  final Question question;
  const _OptionPicker({required this.question});
  @override
  State<_OptionPicker> createState() => _OptionPickerState();
}

class _OptionPickerState extends State<_OptionPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final q = _query.trim().toLowerCase();
    // Matched against both languages, so someone typing "Pune" on a Marathi
    // phone still finds पुणे.
    final options = widget.question.options.where((o) {
      if (q.isEmpty) return true;
      return '${o.label['en']} ${o.label['mr']}'.toLowerCase().contains(q);
    }).toList();
    final current = app.profile[widget.question.field];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: c.screen,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: c.ink),
          tooltip: app.t('Back', 'मागे'),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(app.tr(widget.question.text),
            style: AppText.heading(context, size: 17)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 4, 22, 12),
              child: TextField(
                autofocus: false,
                style: AppText.bodyText(context, size: 17),
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search, color: c.inkSoft),
                  hintText: app.t('Search', 'शोधा'),
                  hintStyle:
                      AppText.bodyText(context, size: 17, color: c.inkSoft),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide(color: c.line2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide(color: c.fill, width: 2),
                  ),
                ),
              ),
            ),
            Expanded(
              child: options.isEmpty
                  ? EmptyState(
                      icon: Icons.search_off,
                      title: app.t('Nothing matched', 'काहीही सापडलं नाही'),
                      body: app.t('Try a shorter spelling, or scroll the list.',
                          'थोडं कमी अक्षरं लिहून बघा, किंवा यादी खाली पहा.'),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
                      itemCount: options.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final o = options[i];
                        return _Choice(
                          label: app.tr(o.label),
                          selected: current == o.value,
                          onTap: () => Navigator.of(context).pop(o.value),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
