import 'package:flutter/material.dart';

import '../app_state.dart';
import '../auth.dart';
import '../logo.dart';
import '../models.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail_screen.dart';
import 'reveal_screen.dart';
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
  final _answersKey = GlobalKey();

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

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(ctx,
        duration: Motion.duration(context, Motion.slow),
        curve: Curves.easeOutCubic,
        alignment: 0.05);
  }

  /// Runs the matching again and replays the reveal, so a changed answer
  /// gets its own moment instead of a silently different number.
  void _recheck() {
    app.computeEligible();
    Navigator.of(context)
        .push(Motion.route(const RevealScreen(reentry: true)));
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
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            title: Text(app.t('Your profile', 'तुमचं प्रोफाइल'),
                style: AppText.heading(context, size: 17, color: c.onFill)),
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: c.onFill),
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
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _QuickActions(
                      onRecheck: _recheck,
                      onPapers: () => _scrollTo(_documentsKey),
                      onAnswers: () => _scrollTo(_answersKey),
                      onAddPerson: () => showAddProfileDialog(context),
                    ),
                    const SizedBox(height: 18),
                    _Section(
                      key: _answersKey,
                      icon: Icons.tune_rounded,
                      tint: 'coral',
                      title: app.t('Your answers', 'तुमची उत्तरं'),
                      subtitle: app.t(
                          'Tap any answer to change it.',
                          'बदलण्यासाठी उत्तरावर टॅप करा.'),
                      trailing: '$answered/${app.questions.length}',
                      child: Column(
                        children: [
                          for (final (i, q) in app.questions.indexed)
                            _AnswerRow(
                                question: q, index: i, first: i == 0),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _Section(
                      key: _documentsKey,
                      icon: Icons.folder_copy_outlined,
                      tint: 'sage',
                      title: app.t('Your papers', 'तुमची कागदपत्रं'),
                      subtitle: app.t(
                          'Tick what you already have.',
                          'तुमच्याकडे जे आहे ते खूण करा.'),
                      trailing: '$heldDocs/${allDocs.length}',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: allDocs.isEmpty
                                  ? 0
                                  : heldDocs / allDocs.length,
                              minHeight: 6,
                              backgroundColor: c.line2,
                              color: c.good,
                            ),
                          ),
                          const SizedBox(height: 14),
                          for (final d in allDocs) DocumentTile(doc: d),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _Section(
                      icon: Icons.translate_rounded,
                      tint: 'blue',
                      title: app.t('Language', 'भाषा'),
                      child: const LanguageChoices(),
                    ),
                    const SizedBox(height: 16),
                    _Section(
                      icon: Icons.groups_2_outlined,
                      tint: 'sage',
                      title: app.t('Family on this phone', 'या फोनवरचं कुटुंब'),
                      subtitle: app.t(
                          'Each person keeps their own answers and saved schemes.',
                          'प्रत्येकाची उत्तरं व जतन केलेल्या योजना वेगळ्या राहतात.'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const HouseholdChoices(),
                          const SizedBox(height: 10),
                          SettingsCard(children: [
                            ActionRow(
                              icon: Icons.person_add_alt,
                              tint: 'sage',
                              label: app.t(
                                  'Add another person', 'आणखी एक व्यक्ती जोडा'),
                              onTap: () => showAddProfileDialog(context),
                            ),
                          ]),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _Section(
                      icon: Icons.manage_accounts_outlined,
                      tint: 'coral',
                      title: app.t('Account', 'खातं'),
                      child: SettingsCard(children: [
                        ActionRow(
                          icon: auth.isSignedIn
                              ? Icons.logout
                              : Icons.account_circle_outlined,
                          tint: 'blue',
                          label: auth.isSignedIn
                              ? app.t('Sign out', 'साइन आउट करा')
                              : app.t('Sign in with Google',
                                  'Google ने साइन इन करा'),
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
                    ),
                    const SizedBox(height: 18),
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

/// The dark block at the top: a ringed avatar, the name, and three glowing
/// figures — what this person is owed, how many schemes, how complete the
/// picture is — with a bar showing how much is still missing.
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
    final parts = totalQuestions + totalDocs;
    final complete =
        parts == 0 ? 0.0 : (answered + heldDocs) / parts.toDouble();
    final pct = (complete * 100).round();

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1C1912), Color(0xFF3A2F22)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Stack(
        children: [
          _Glow(color: c.coralA, size: 260, right: -90, top: -60),
          _Glow(color: c.sageA, size: 220, left: -100, bottom: -80),
          _Glow(color: c.blueA, size: 160, right: -40, bottom: 40),
          Padding(
            padding: EdgeInsets.fromLTRB(20, topInset + 4, 20, 22),
            child: Column(
              children: [
                Semantics(
                  button: true,
                  label: account == null
                      ? app.t('Sign in with Google', 'Google ने साइन इन करा')
                      : app.t('Signed in', 'साइन इन केलं आहे'),
                  child: GestureDetector(
                    onTap: onAvatarTap,
                    child: _Avatar(account: account),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _capitalised(account?.name ?? app.profileName(app.active)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppText.serif(context, size: 25, color: c.onFill),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(30),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                          account == null
                              ? Icons.login_rounded
                              : Icons.verified_rounded,
                          size: 14,
                          color: account == null ? c.onFillSoft : c.sageA),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          account?.email ??
                              app.t('Tap the photo to sign in',
                                  'साइन इनसाठी फोटोवर टॅप करा'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.micro(context, color: c.onFillSoft),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        icon: Icons.currency_rupee_rounded,
                        tint: c.coralA,
                        value: app.onboardingComplete
                            ? app.rupees(app.yearlyTotal)
                            : '—',
                        label: app.t('a year', 'दर वर्षी'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatTile(
                        icon: Icons.verified_outlined,
                        tint: c.sageA,
                        value: app.t('${app.eligible.length}',
                            app.digits('${app.eligible.length}')),
                        label: app.t('schemes', 'योजना'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatTile(
                        icon: Icons.bookmark_outline_rounded,
                        tint: c.blueA,
                        value: app.t('${app.savedSchemes.length}',
                            app.digits('${app.savedSchemes.length}')),
                        label: app.t('saved', 'जतन'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Text(app.t('Profile complete', 'प्रोफाइल पूर्ण'),
                        style: AppText.micro(context, color: c.onFillSoft)),
                    const Spacer(),
                    Text(app.t('$pct%', '${app.digits('$pct')}%'),
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: c.onFill)),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: complete),
                    duration: Motion.duration(
                        context, const Duration(milliseconds: 900)),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Stack(
                      children: [
                        Container(
                            height: 8,
                            color: Colors.white.withValues(alpha: 0.1)),
                        FractionallySizedBox(
                          widthFactor: v.clamp(0.0, 1.0),
                          child: Container(
                            height: 8,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              gradient: LinearGradient(
                                  colors: [c.coralA, c.warn, c.sageA]),
                            ),
                          ),
                        ),
                      ],
                    ),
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

String _capitalised(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// A soft blurred circle of colour, the header's only decoration.
class _Glow extends StatelessWidget {
  final Color color;
  final double size;
  final double? left, right, top, bottom;
  const _Glow({
    required this.color,
    required this.size,
    this.left,
    this.right,
    this.top,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) => Positioned(
        left: left,
        right: right,
        top: top,
        bottom: bottom,
        child: IgnorePointer(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                color.withValues(alpha: 0.38),
                color.withValues(alpha: 0),
              ]),
            ),
          ),
        ),
      );
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final String value, label;
  const _StatTile({
    required this.icon,
    required this.tint,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: tint),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                maxLines: 1,
                style: AppText.money(context, size: 20, color: c.onFill)),
          ),
          const SizedBox(height: 2),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.micro(context, color: c.onFillSoft)),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final GoogleAccount? account;
  const _Avatar({required this.account});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    const size = 96.0;
    final name = app.active.name.trim();

    Widget letter(String l) => Center(
          child: Text(l,
              style: AppText.serif(context, size: 38, color: c.ink)),
        );

    Widget face() {
      if (account == null) {
        if (name.isNotEmpty) {
          return letter(String.fromCharCode(name.runes.first).toUpperCase());
        }
        return const Padding(
          padding: EdgeInsets.all(14),
          child: MajhaLabhLogo(size - 28),
        );
      }
      final photo = account!.photoUrl;
      if (photo == null) return letter(account!.initial);
      return Image.network(
        photo,
        fit: BoxFit.cover,
        // A picture that will not load must not leave a broken box on a
        // shared phone: fall back to the same initial.
        errorBuilder: (context, _, __) => letter(account!.initial),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // A ring in the three category colours around the face.
        Container(
          width: size + 8,
          height: size + 8,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: SweepGradient(
              colors: [c.coralA, c.warn, c.sageA, c.blueA, c.coralA],
            ),
            boxShadow: [
              BoxShadow(
                color: c.coralA.withValues(alpha: 0.35),
                blurRadius: 24,
              ),
            ],
          ),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1C1912),
              border: Border.all(color: const Color(0xFF1C1912), width: 3),
            ),
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [c.card, const Color(0xFFF3E3C6)],
                ),
              ),
              child: face(),
            ),
          ),
        ),
        Positioned(
          right: 2,
          bottom: 2,
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: account == null ? c.card : c.good,
              border: Border.all(color: const Color(0xFF1C1912), width: 3),
            ),
            child: Icon(
                account == null ? Icons.add_rounded : Icons.check_rounded,
                size: 16,
                color: account == null ? c.ink : c.onGood),
          ),
        ),
      ],
    );
  }
}

/// Four coloured shortcuts under the header — the things people come to this
/// page to do.
class _QuickActions extends StatelessWidget {
  final VoidCallback onRecheck, onPapers, onAnswers, onAddPerson;
  const _QuickActions({
    required this.onRecheck,
    required this.onPapers,
    required this.onAnswers,
    required this.onAddPerson,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.auto_awesome_rounded, 'coral',
          app.t('Check again', 'पुन्हा तपासा'), onRecheck),
      (Icons.edit_note_rounded, 'blue',
          app.t('Answers', 'उत्तरं'), onAnswers),
      (Icons.folder_open_rounded, 'sage',
          app.t('Papers', 'कागदपत्रं'), onPapers),
      (Icons.translate_rounded, 'coral',
          app.lang == 'en' ? 'मराठी' : 'English', app.toggleLang),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: StaggerIn(
              index: i,
              child: _QuickAction(
                icon: items[i].$1,
                tint: items[i].$2,
                label: items[i].$3,
                onTap: items[i].$4,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String tint, label;
  final VoidCallback onTap;
  const _QuickAction({
    required this.icon,
    required this.tint,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      label: label,
      child: PressResponse(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 14, 6, 12),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: c.line),
            boxShadow: [
              BoxShadow(
                color: c.ink.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: c.chip(tint),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 21, color: c.chipInk),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label,
                    maxLines: 1,
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: c.ink)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A white card holding one part of the profile, with a coloured icon, a
/// title, an optional count on the right and an optional line underneath.
class _Section extends StatelessWidget {
  final IconData icon;
  final String tint, title;
  final String? subtitle, trailing;
  final Widget child;
  const _Section({
    super.key,
    required this.icon,
    required this.tint,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.line),
        boxShadow: [
          BoxShadow(
            color: c.ink.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: c.chip(tint),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 19, color: c.chipInk),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.serif(context, size: 17)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 1),
                      Text(subtitle!, style: AppText.micro(context)),
                    ],
                  ],
                ),
              ),
              if (trailing != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: c.screen,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(trailing!,
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: c.ink)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

/// One question, its current answer, and a sheet to change it. Changing an
/// answer recomputes eligibility straight away.
class _AnswerRow extends StatelessWidget {
  final Question question;

  /// Position in the list, used only to pick which of the three chip
  /// gradients this row's icon wears.
  final int index;

  /// The first row has no divider above it.
  final bool first;
  const _AnswerRow(
      {required this.question, required this.index, this.first = false});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final current = answerLabel(question);
    final answered = current.isNotEmpty;
    const tints = ['coral', 'sage', 'blue'];

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _edit(context),
      child: Container(
        decoration: BoxDecoration(
          border: first ? null : Border(top: BorderSide(color: c.line)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: c.chip(tints[index % tints.length]),
              ),
              child: Icon(iconForQuestionField(question.field),
                  size: 17, color: c.chipInk),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(app.tr(question.text), style: AppText.micro(context)),
                  const SizedBox(height: 2),
                  Text(
                    answered
                        ? current
                        : app.t('Not answered', 'उत्तर दिलेलं नाही'),
                    style: AppText.bodyText(context, size: 15).copyWith(
                      color: answered ? c.ink : c.coralDeep,
                      fontWeight: answered ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, size: 22, color: c.inkSoft),
          ],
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
