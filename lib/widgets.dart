import 'package:flutter/material.dart';
import 'app_state.dart';
import 'models.dart';
import 'motion.dart';
import 'theme.dart';

/// Smallest comfortable tap target. Below this, people with unsteady hands or
/// large fingers miss — and a missed tap on a cheap phone reads as "broken".
const double kTapTarget = 48;

/// The single strong pill button — one per screen.
class PillButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  /// Defaults to the theme's strong fill. Pass a colour only for a button that
  /// carries its own meaning (a WhatsApp share, say).
  final Color? color;
  final Color? labelColor;
  final IconData? trailing;
  const PillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color,
    this.labelColor,
    this.trailing = Icons.arrow_forward,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fg = labelColor ?? c.onFill;
    return Material(
      color: color ?? c.fill,
      borderRadius: BorderRadius.circular(40),
      child: InkWell(
        borderRadius: BorderRadius.circular(40),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 22),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Flexible, not a bare Text: at a large system text size the
              // label has to wrap onto a second line rather than overflow the
              // button and take the arrow off-screen with it.
              Flexible(
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: fg, fontSize: 16, fontWeight: FontWeight.w500)),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                Icon(trailing, size: 18, color: fg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Small English | मराठी toggle for the app bar.
class LangToggle extends StatelessWidget {
  const LangToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    Widget seg(String code, String text, String semantic) {
      final on = app.lang == code;
      return Semantics(
        label: semantic,
        selected: on,
        button: true,
        child: GestureDetector(
          onTap: () => app.setLang(code),
          child: AnimatedContainer(
            duration: Motion.duration(context, Motion.fast),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: on ? c.fill : Colors.transparent,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(text,
                style: TextStyle(
                    fontSize: 14, color: on ? c.onFill : c.inkSoft)),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.track,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        seg('en', 'EN', 'English'),
        seg('mr', 'मर', 'मराठी'),
      ]),
    );
  }
}

/// Keeps content readable on tablets / web by capping its width.
class PagePad extends StatelessWidget {
  final Widget child;

  /// Lets the page scroll once its content no longer fits — which it will the
  /// moment someone turns their system text size up, and a lot of this app's
  /// users have. Without it the layout simply overflows and the button at the
  /// bottom becomes unreachable.
  ///
  /// Leave it off for a screen whose child already owns a scrolling area (a
  /// ListView inside an Expanded): that ListView needs a bounded height, which
  /// a scroll view cannot give it.
  final bool scrollable;

  const PagePad({super.key, required this.child, this.scrollable = false});

  @override
  Widget build(BuildContext context) {
    final padded = Padding(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
      child: child,
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: !scrollable
            ? padded
            : LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  // Fill the screen when the content is short (so Spacer still
                  // pushes the button down), scroll when it is tall.
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(child: padded),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Maps a scheme's category to a recognisable icon.
IconData iconForCategory(String category) => switch (category) {
      'women' => Icons.person_outline,
      'students' => Icons.school_outlined,
      'support' => Icons.volunteer_activism_outlined,
      'disability' => Icons.accessible_outlined,
      'seniors' => Icons.elderly,
      'health' => Icons.favorite_border,
      'farmers' => Icons.agriculture_outlined,
      'housing' => Icons.home_outlined,
      'essentials' => Icons.local_fire_department_outlined,
      'employment' => Icons.work_outline,
      'children' => Icons.child_care_outlined,
      _ => Icons.card_giftcard_outlined,
    };

String categoryLabel(String category) => switch (category) {
      'women' => app.t('Women', 'महिला'),
      'students' => app.t('Students', 'विद्यार्थी'),
      'support' => app.t('Income support', 'उत्पन्न आधार'),
      'disability' => app.t('Disability', 'दिव्यांग'),
      'seniors' => app.t('Senior citizens', 'ज्येष्ठ नागरिक'),
      'health' => app.t('Health', 'आरोग्य'),
      'farmers' => app.t('Farmers', 'शेतकरी'),
      'housing' => app.t('Housing', 'घर'),
      'essentials' => app.t('Food & fuel', 'अन्न व इंधन'),
      'employment' => app.t('Work & training', 'काम व प्रशिक्षण'),
      'children' => app.t('Children', 'मुलं'),
      _ => category,
    };

/// The bookmark. Present on every card and on the detail screen, because the
/// shortlist is the thing a user comes back for.
class SaveButton extends StatelessWidget {
  final String schemeId;
  final double size;
  const SaveButton({super.key, required this.schemeId, this.size = 22});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final on = app.isSaved(schemeId);
    return IconButton(
      iconSize: size,
      constraints: const BoxConstraints(
          minWidth: kTapTarget, minHeight: kTapTarget),
      tooltip: on
          ? app.t('Remove from saved', 'जतन केलेल्यांमधून काढा')
          : app.t('Save this scheme', 'ही योजना जतन करा'),
      onPressed: () => app.toggleSaved(schemeId),
      icon: AnimatedScale(
        scale: on ? 1.12 : 1,
        duration: Motion.duration(context, Motion.fast),
        child: Icon(on ? Icons.bookmark : Icons.bookmark_border,
            color: on ? c.coralDeep : c.inkSoft),
      ),
    );
  }
}

/// Small state pill — eligible / saved status / deadline.
class Pill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color fg;
  final Color bg;
  const Pill(
      {super.key,
      required this.label,
      required this.fg,
      required this.bg,
      this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(30)),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(label,
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: fg)),
          ),
        ],
      ),
    );
  }
}

String statusLabel(ApplicationStatus s) => switch (s) {
      ApplicationStatus.none => app.t('Not started', 'सुरू केलेलं नाही'),
      ApplicationStatus.interested => app.t('Interested', 'रस आहे'),
      ApplicationStatus.applied => app.t('Applied', 'अर्ज केला'),
      ApplicationStatus.received => app.t('Received', 'लाभ मिळाला'),
      ApplicationStatus.rejected => app.t('Rejected', 'नाकारला'),
    };

/// One scheme in a list. Shared by every list in the app so a card means the
/// same thing everywhere.
///
/// The benefit amount is the loudest thing on it — that is what the user came
/// to find out, and burying it under the scheme's official name is how most
/// government sites lose people.
class SchemeCard extends StatelessWidget {
  final Scheme scheme;
  final VoidCallback onTap;

  /// Shown on the eligibility list, where "you qualify" is the whole point.
  /// Omitted when browsing, where it would be a claim we haven't checked.
  final bool showEligible;
  const SchemeCard({
    super.key,
    required this.scheme,
    required this.onTap,
    this.showEligible = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final status = app.statusOf(scheme.id);
    final deadline = scheme.applicationDeadline;
    final expired = app.isExpired(scheme);

    return PressResponse(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.line),
        ),
        padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: kTapTarget,
              height: kTapTarget,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: c.chip(scheme.chipColor),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(iconForCategory(scheme.category),
                  size: 24, color: c.chipOn(scheme.chipColor)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Money first.
                  Text(app.tr(scheme.benefit),
                      style: AppText.heading(context, size: 17)),
                  const SizedBox(height: 3),
                  Text(app.tr(scheme.short), style: AppText.label(context)),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      // Never "you qualify" on a scheme nobody can apply to
                      // any more — the closed pill below is the honest one.
                      if (showEligible && !expired)
                        Pill(
                          label: app.t('You qualify', 'तुम्ही पात्र'),
                          icon: Icons.check,
                          fg: c.sageDeep,
                          bg: c.sageDeep.withValues(alpha: 0.12),
                        ),
                      if (status != ApplicationStatus.none)
                        Pill(
                          label: statusLabel(status),
                          icon: Icons.flag_outlined,
                          fg: c.ink2,
                          bg: c.line2,
                        ),
                      if (expired)
                        Pill(
                          label: app.t('Applications closed', 'अर्ज बंद'),
                          icon: Icons.event_busy_outlined,
                          fg: c.inkSoft,
                          bg: c.line2,
                        )
                      else if (deadline != null)
                        // Coral is spent only on a date somebody can still act
                        // on. A cut-off ten months out is information, not a
                        // reason to make anyone anxious.
                        Pill(
                          label: app.t('By ${app.formatDate(deadline)}',
                              '${app.formatDate(deadline)} पर्यंत'),
                          icon: Icons.event_outlined,
                          fg: app.isClosingSoon(scheme) ? c.coralDeep : c.inkSoft,
                          bg: app.isClosingSoon(scheme)
                              ? c.coralDeep.withValues(alpha: 0.12)
                              : c.line2,
                        ),
                      if (scheme.valueIsEstimate)
                        Pill(
                          label: app.t('Approx', 'अंदाजे'),
                          fg: c.inkSoft,
                          bg: c.line2,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            SaveButton(schemeId: scheme.id),
          ],
        ),
      ),
    );
  }
}

/// What to say when a list is empty — always with a way forward, never a
/// dead end.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: c.inkSoft),
            const SizedBox(height: 14),
            Text(title,
                textAlign: TextAlign.center,
                style: AppText.heading(context, size: 18)),
            const SizedBox(height: 8),
            Text(body,
                textAlign: TextAlign.center, style: AppText.bodyText(context)),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              PillButton(label: actionLabel!, onTap: onAction!, trailing: null),
            ],
          ],
        ),
      ),
    );
  }
}

/// Section heading inside a scrolling screen.
class SectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionLabel(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(text, style: AppText.heading(context, size: 17))),
          if (trailing != null) trailing!,
        ],
      );
}
