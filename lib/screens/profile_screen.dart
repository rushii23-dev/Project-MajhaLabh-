import 'package:flutter/material.dart';

import '../app_state.dart';
import '../auth.dart';
import '../logo.dart';
import '../models.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail_screen.dart';
import 'settings_parts.dart';
import 'welcome_screen.dart';

/// Everything about the person this phone is currently answering for: who they
/// are, what their answers are worth, the answers and papers themselves, and
/// the settings that belong to them.
///
/// This is the fix for the old one-way funnel — an answer given in a hurry
/// during onboarding is no longer locked in forever — and it is also where
/// people actually go looking for settings, so language, the household and the
/// erase control live here as well as on the Settings tab. Both are built from
/// the same widgets in `settings_parts.dart`.
class ProfileScreen extends StatefulWidget {
  final bool startAtDocuments;
  const ProfileScreen({super.key, this.startAtDocuments = false});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _scroll = ScrollController();
  final _documentsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.startAtDocuments) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _documentsKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(ctx,
              duration: Motion.duration(context, Motion.slow),
              curve: Curves.easeOutCubic);
        }
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _toggleSignIn() async {
    final messenger = ScaffoldMessenger.of(context);

    void say(String message) => messenger.showSnackBar(
          SnackBar(
            content: Text(message),
            behavior: SnackBarBehavior.floating,
          ),
        );

    if (auth.isSignedIn) {
      await auth.signOut();
      if (!mounted) return;
      app.rememberAccount();
      // Worth saying plainly: people expect signing out of an app to take
      // their data with it, and here it deliberately does not.
      say(app.t('Signed out. Your answers are still on this phone.',
          'साइन आउट झालं. तुमची उत्तरं अजूनही याच फोनवर आहेत.'));
      return;
    }

    try {
      final signedIn = await auth.signInWithGoogle();
      if (!mounted || !signedIn) return;
      app.rememberAccount();
    } on AuthUnavailable {
      if (!mounted) return;
      say(app.t('Google sign-in is not set up in this build.',
          'या आवृत्तीत Google साइन इन सुरू केलेलं नाही.'));
    } catch (_) {
      if (!mounted) return;
      say(app.t('Could not sign in.', 'साइन इन होऊ शकलं नाही.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([app, auth]),
      builder: (context, _) {
        final c = AppColors.of(context);
        // Every paper any scheme in the catalogue asks for, so a tick made here
        // is ready before the user ever opens that scheme.
        final allDocs = app.documents.values.toList();
        final heldDocs = allDocs.where((d) => app.hasDocument(d.id)).length;
        final answered = app.questions.where(app.isAnswered).length;

        return Scaffold(
          backgroundColor: c.screen,
          // The header runs up behind the bar, so the gradient reaches the top
          // of the screen rather than starting under a strip of sand.
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(app.t('Your details', 'तुमची माहिती'),
                style: AppText.heading(context, size: 19, color: c.chipInk)),
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: c.chipInk),
              tooltip: app.t('Back', 'मागे'),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          body: ListView(
            controller: _scroll,
            padding: EdgeInsets.zero,
            children: [
              _Header(
                answered: answered,
                totalQuestions: app.questions.length,
                heldDocs: heldDocs,
                totalDocs: allDocs.length,
                onAvatarTap: _toggleSignIn,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionLabel(app.t('Your answers', 'तुमची उत्तरं'),
                        accent: c.chip('coral')),
                    const SizedBox(height: 4),
                    Text(
                      app.t(
                          'These decide what you are shown. They never leave this phone.',
                          'यावरून तुम्हाला काय दाखवायचं ते ठरतं. ती हा फोन सोडून कुठेही जात नाहीत.'),
                      style: AppText.label(context),
                    ),
                    const SizedBox(height: 12),
                    for (final (i, q) in app.questions.indexed)
                      _AnswerRow(question: q, index: i),
                    const SizedBox(height: 26),
                    SectionLabel(
                      app.t('Your papers', 'तुमची कागदपत्रं'),
                      key: _documentsKey,
                      accent: c.chip('sage'),
                      trailing: Text('$heldDocs / ${allDocs.length}',
                          style: AppText.micro(context)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      app.t(
                          'Tick what you already have. We will count it for every scheme that asks for it.',
                          'तुमच्याकडे जे आहे ते खूण करा. जिथे जिथे ते लागतं तिथे आम्ही ते धरू.'),
                      style: AppText.label(context),
                    ),
                    const SizedBox(height: 12),
                    for (final d in allDocs) DocumentTile(doc: d),
                    const SizedBox(height: 28),
                    SectionLabel(app.t('Language', 'भाषा'),
                        accent: c.chip('blue')),
                    const SizedBox(height: 10),
                    const LanguageChoices(),
                    const SizedBox(height: 26),
                    SectionLabel(
                        app.t('Who are we checking for?', 'कोणासाठी तपासतोय?'),
                        accent: c.chip('sage')),
                    const SizedBox(height: 4),
                    Text(
                      app.t(
                          'One phone often serves a whole household. Each person keeps their own answers and saved schemes.',
                          'एकच फोन अख्ख्या घरासाठी वापरला जातो. प्रत्येकाची उत्तरं व जतन केलेल्या योजना वेगळ्या राहतात.'),
                      style: AppText.label(context),
                    ),
                    const SizedBox(height: 10),
                    const HouseholdChoices(),
                    const SizedBox(height: 10),
                    SettingsCard(children: [
                      ActionRow(
                        icon: Icons.person_add_alt,
                        tint: 'sage',
                        label:
                            app.t('Add another person', 'आणखी एक व्यक्ती जोडा'),
                        onTap: () => showAddProfileDialog(context),
                      ),
                    ]),
                    const SizedBox(height: 26),
                    SectionLabel(app.t('Account', 'खातं'),
                        accent: c.chip('coral')),
                    const SizedBox(height: 10),
                    SettingsCard(children: [
                      ActionRow(
                        icon: auth.isSignedIn
                            ? Icons.logout
                            : Icons.account_circle_outlined,
                        tint: 'blue',
                        label: auth.isSignedIn
                            ? app.t('Sign out', 'साइन आउट करा')
                            : app.t(
                                'Sign in with Google', 'Google ने साइन इन करा'),
                        sub: auth.isSignedIn
                            ? auth.account!.email
                            : app.t('Optional. Nothing here needs it.',
                                'ऐच्छिक. इथे कशालाही त्याची गरज नाही.'),
                        onTap: _toggleSignIn,
                      ),
                      ActionRow(
                        icon: Icons.replay_outlined,
                        tint: 'coral',
                        label: app.t('Show the welcome screen again',
                            'सुरुवातीचं पान पुन्हा बघा'),
                        onTap: () => Navigator.of(context)
                            .push(Motion.route(const WelcomeScreen())),
                      ),
                      ActionRow(
                        icon: Icons.delete_forever_outlined,
                        label: app.t(
                            'Delete all my data', 'माझी सर्व माहिती हटवा'),
                        danger: true,
                        onTap: () => confirmDeleteAllData(context),
                      ),
                    ]),
                    const SizedBox(height: 22),
                    const PrivacyNote(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The coloured block at the top: who this is, what their answers add up to,
/// and how much of the picture is still missing.
///
/// Modelled on the profile pages people already know — a full-bleed tinted
/// header with the identity in it and a strip of figures underneath, with the
/// plain cards starting below. The avatar is the signed-in Google picture when
/// there is one and the app's own mark when there is not, never a grey
/// silhouette: on a shared family phone that reads as "no-one" rather than
/// "you".
class _Header extends StatelessWidget {
  final int answered, totalQuestions, heldDocs, totalDocs;
  final VoidCallback onAvatarTap;

  const _Header({
    required this.answered,
    required this.totalQuestions,
    required this.heldDocs,
    required this.totalDocs,
    required this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final account = auth.account;
    final topInset = MediaQuery.of(context).padding.top + kToolbarHeight;

    return Container(
      padding: EdgeInsets.fromLTRB(20, topInset + 8, 20, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.coralA, c.coralB],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: onAvatarTap,
                child: _Avatar(account: account),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      account?.name ?? app.profileName(app.active),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.serif(context, size: 21, color: c.chipInk),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      account?.email ??
                          app.t('Not signed in · tap to sign in',
                              'साइन इन केलेलं नाही · साइन इन करण्यासाठी टॅप करा'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.micro(context, color: c.chipInkFaint),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _StatStrip(
            answered: answered,
            totalQuestions: totalQuestions,
            heldDocs: heldDocs,
            totalDocs: totalDocs,
          ),
        ],
      ),
    );
  }
}

/// Three figures across the bottom of the header, hairlines between them.
class _StatStrip extends StatelessWidget {
  final int answered, totalQuestions, heldDocs, totalDocs;
  const _StatStrip({
    required this.answered,
    required this.totalQuestions,
    required this.heldDocs,
    required this.totalDocs,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final complete = app.onboardingComplete;

    Widget cell(String value, String label) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // The yearly figure can be six digits; at a large text size it
              // scales down rather than pushing the next cell off the strip.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value,
                    maxLines: 1,
                    style: AppText.money(context, size: 22, color: c.chipInk)),
              ),
              const SizedBox(height: 2),
              Text(label, style: AppText.micro(context, color: c.chipInkSoft)),
            ],
          ),
        );

    Widget rule() => Container(
          width: 1,
          height: 34,
          margin: const EdgeInsets.symmetric(horizontal: 12),
          color: c.chipInk.withValues(alpha: 0.16),
        );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        cell(
          complete ? app.rupees(app.yearlyTotal) : '—',
          app.t('a year', 'दर वर्षी'),
        ),
        rule(),
        cell(
          '$answered/$totalQuestions',
          app.t('answers', 'उत्तरं'),
        ),
        rule(),
        cell(
          '$heldDocs/$totalDocs',
          app.t('papers', 'कागदपत्रं'),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  final GoogleAccount? account;
  const _Avatar({required this.account});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    const size = 62.0;

    Widget face() {
      if (account == null) {
        return Padding(
          padding: const EdgeInsets.all(7),
          child: const MajhaLabhLogo(size - 14),
        );
      }
      final photo = account!.photoUrl;
      if (photo == null) {
        return Center(
          child: Text(account!.initial,
              style: AppText.heading(context, size: 26, color: c.ink)),
        );
      }
      return Image.network(
        photo,
        fit: BoxFit.cover,
        // A picture that will not load must not leave a broken box on a
        // shared phone: fall back to the same initial.
        errorBuilder: (context, _, __) => Center(
          child: Text(account!.initial,
              style: AppText.heading(context, size: 26, color: c.ink)),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.card,
        shape: BoxShape.circle,
        border: Border.all(color: c.chipInk.withValues(alpha: 0.18), width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: face(),
    );
  }
}

/// One question, its current answer, and a sheet to change it. Changing an
/// answer recomputes eligibility straight away.
class _AnswerRow extends StatelessWidget {
  final Question question;

  /// Position in the list, used only to pick which of the three chip
  /// gradients this row's icon wears. Colour here is for telling rows apart
  /// at a glance, so it rotates rather than meaning anything.
  final int index;
  const _AnswerRow({required this.question, required this.index});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final current = answerLabel(question);
    final answered = current.isNotEmpty;
    const tints = ['coral', 'sage', 'blue'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PressResponse(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _edit(context),
        child: Container(
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              // An unanswered row is the one thing on this screen worth
              // chasing, so it carries the warning colour on its edge rather
              // than only in its text.
              color: answered ? c.line : c.coralDeep.withValues(alpha: 0.45),
            ),
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: c.chip(tints[index % tints.length]),
                ),
                child: Icon(iconForQuestionField(question.field),
                    size: 19, color: c.chipInk),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(app.tr(question.text), style: AppText.micro(context)),
                    const SizedBox(height: 3),
                    Text(
                      answered
                          ? current
                          : app.t('Not answered', 'उत्तर दिलेलं नाही'),
                      style: AppText.bodyText(context, size: 15).copyWith(
                        color: answered ? c.ink : c.coralDeep,
                        fontWeight:
                            answered ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.edit_outlined, size: 19, color: c.inkSoft),
            ],
          ),
        ),
      ),
    );
  }

  void _edit(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.of(context).screen,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _EditSheet(question: question),
    );
  }
}

class _EditSheet extends StatefulWidget {
  final Question question;
  const _EditSheet({required this.question});
  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  String _query = '';

  /// Matched against both languages, so someone typing "Pune" on a Marathi
  /// phone still finds पुणे.
  List<Option> get _visible {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.question.options;
    return widget.question.options
        .where((o) =>
            '${o.label['en']} ${o.label['mr']}'.toLowerCase().contains(q))
        .toList();
  }

  void _pickSingle(String value) {
    app.answer(widget.question.field, value);
    app.computeEligible();
    Navigator.of(context).pop();
  }

  void _toggleMulti(String value) {
    final current =
        (app.profile[widget.question.field] as List?)?.cast<String>() ?? [];
    final next = [...current];
    if (value == 'none') {
      next
        ..clear()
        ..add('none');
    } else {
      next.remove('none');
      next.contains(value) ? next.remove(value) : next.add(value);
    }
    app.answer(widget.question.field, next);
    app.computeEligible();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final q = widget.question;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(app.tr(q.text), style: AppText.heading(context, size: 19)),
            const SizedBox(height: 16),
            // Scrolling 36 districts to find your own is miserable. Typing is a
            // shortcut, never the only way in — the whole list is still there.
            if (q.isLongList) ...[
              TextField(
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
              const SizedBox(height: 14),
            ],
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final o in _visible)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _Option(
                          label: app.tr(o.label),
                          selected: q.isMulti
                              ? ((app.profile[q.field] as List?)
                                      ?.contains(o.value) ??
                                  false)
                              : app.profile[q.field] == o.value,
                          onTap: () => q.isMulti
                              ? _toggleMulti(o.value)
                              : _pickSingle(o.value),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (q.isMulti) ...[
              const SizedBox(height: 12),
              PillButton(
                label: app.t('Done', 'झालं'),
                trailing: null,
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Option(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return PressResponse(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: kTapTarget),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? c.fill : c.card,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: selected ? c.fill : c.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: AppText.bodyText(context,
                      size: 16, color: selected ? c.onFill : c.ink)),
            ),
            if (selected) Icon(Icons.check, size: 20, color: c.onFill),
          ],
        ),
      ),
    );
  }
}
