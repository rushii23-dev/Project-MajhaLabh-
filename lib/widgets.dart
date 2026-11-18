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

/// What a scheme is worth, as a figure. Null when it pays in kind — grain, a
/// gas connection, a training place — where inventing a rupee value would be
/// the app guessing at the very number it promises never to guess at.
int? schemeValue(Scheme s) {
  final v = switch (s.benefitType) {
    'recurring' => s.annualValue,
    'oneTime' => s.oneTimeValue,
    'cover' => s.coverValue,
    _ => 0,
  };
  return v > 0 ? v : null;
}

/// The word under the figure. Says what *kind* of money it is, because ₹5 lakh
/// of insurance cover and ₹5 lakh in the bank are not the same news.
///
/// A scheme with no rupee figure is described as paying no cash, whatever its
/// benefitType claims. Free grain is filed under "cover" in the content, but
/// captioning it *in kind · cover* invites someone to read a ceiling into a
/// sack of wheat.
String perLabel(Scheme s) => schemeValue(s) == null
    ? app.t('no cash', 'रोख नाही')
    : switch (s.benefitType) {
        'recurring' => app.t('per year', 'दरवर्षी'),
        'oneTime' => app.t('one-time', 'एकवेळ'),
        'cover' => app.t('cover', 'कवच'),
        _ => app.t('no cash', 'रोख नाही'),
      };

/// One scheme in a list. Shared by every list in the app so a card means the
/// same thing everywhere.
///
/// Laid out as the design specifies: a gradient rail down the left edge that
/// names the category before anything is read, the scheme and its benefit in
/// the middle, and the figure alone in its own right-hand column. The figure is
/// what the user came for, and giving it a column of its own means the eye can
/// run down a list of two hundred schemes reading only money.
class SchemeCard extends StatelessWidget {
  final Scheme scheme;
  final VoidCallback onTap;

  /// Shown on the eligibility list, where "you qualify" is the whole point.
  /// Omitted when browsing, where it would be a claim we haven't checked.
  final bool showEligible;

  /// Set on the All Schemes tab, where a scheme the user misses by exactly one
  /// rule is worth saying so about rather than leaving blank.
  final bool showNearMiss;
  const SchemeCard({
    super.key,
    required this.scheme,
    required this.onTap,
    this.showEligible = false,
    this.showNearMiss = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final status = app.statusOf(scheme.id);
    final deadline = scheme.applicationDeadline;
    final expired = app.isExpired(scheme);
    final value = schemeValue(scheme);
    final near = showNearMiss &&
        !expired &&
        !app.isEligible(scheme) &&
        app.onboardingComplete &&
        app.unmetFor(scheme).length == 1;

    return PressResponse(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          // A closed scheme is still findable, but it stops looking like a
          // sheet of paper you can act on.
          color: expired ? c.card.withValues(alpha: 0.55) : c.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: expired ? c.line2 : c.line),
        ),
        // A Stack, not an IntrinsicHeight row. The rail wants to be full
        // height, which used to mean measuring the card's intrinsic height —
        // but the money column contains a FittedBox, whose intrinsic height is
        // its *unscaled* child, so the row was measured a pixel or two shorter
        // than it paints and every card bled past its own bottom edge.
        //
        // Painted behind instead: the content sizes itself normally and the
        // rail stretches to whatever that turns out to be.
        child: Stack(
          children: [
            if (!expired)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 8,
                child: DecoratedBox(
                    decoration:
                        BoxDecoration(gradient: c.chip(scheme.chipColor))),
              ),
            Padding(
                  padding: EdgeInsets.fromLTRB(expired ? 14 : 22, 14, 8, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(app.tr(scheme.short),
                                style: AppText.heading(context, size: 16)
                                    .copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: expired ? c.inkSoft : c.ink)),
                            const SizedBox(height: 3),
                            Text(app.tr(scheme.benefit),
                                style: AppText.label(context, size: 15)),
                            const SizedBox(height: 9),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                // Never "you qualify" on a scheme nobody can
                                // apply to any more — the closed pill is the
                                // honest one.
                                if (showEligible && !expired)
                                  Pill(
                                    label: app.t(
                                        'You qualify', 'तुम्ही पात्र'),
                                    icon: Icons.check_circle_rounded,
                                    fg: c.onGood,
                                    bg: c.good,
                                  ),
                                if (near)
                                  Pill(
                                    label: app.t('Missed by one rule',
                                        'एका अटीने हुकले'),
                                    fg: c.onWarn,
                                    bg: c.warn,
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
                                    label: app.t(
                                        'Applications closed', 'अर्ज बंद'),
                                    icon: Icons.event_busy_outlined,
                                    fg: c.inkSoft,
                                    bg: c.line2,
                                  )
                                else if (deadline != null)
                                  // The solid danger pill is spent only on a
                                  // date somebody can still act on. A cut-off
                                  // ten months out is information, not a reason
                                  // to make anyone anxious.
                                  Pill(
                                    label: app.isClosingSoon(scheme)
                                        ? app.t(
                                            'closes in ${scheme.daysLeftOn(app.today)} days',
                                            '${app.digits('${scheme.daysLeftOn(app.today)}')} दिवसांत बंद')
                                        : app.t(
                                            'By ${app.formatDate(deadline)}',
                                            '${app.formatDate(deadline)} पर्यंत'),
                                    icon: app.isClosingSoon(scheme)
                                        ? null
                                        : Icons.event_outlined,
                                    fg: app.isClosingSoon(scheme)
                                        ? c.onDanger
                                        : c.inkSoft,
                                    bg: app.isClosingSoon(scheme)
                                        ? c.danger
                                        : c.line2,
                                  ),
                                // Turmeric, and worded as an admission rather
                                // than a hedge: nobody has checked this.
                                if (app.freshnessOf(scheme) != Freshness.fresh)
                                  Pill(
                                    label: app.t(
                                        'Not yet checked', 'पडताळणी बाकी'),
                                    fg: c.onWarn,
                                    bg: c.warn,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      // The money column shrinks rather than overflows. At
                      // 200% text scale on a 360dp phone a six-figure amount
                      // is wider than the space left beside a Marathi scheme
                      // name, and the figure scaling down is the right loss —
                      // it stays readable and stays in its column.
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 120),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                value == null
                                    ? app.t('in kind', 'वस्तूरूप')
                                    : app.rupees(value),
                                maxLines: 1,
                                style: value == null
                                    ? AppText.label(context, size: 15)
                                    : AppText.money(context,
                                        size: 20,
                                        color: expired ? c.inkSoft : c.ink),
                              ),
                            ),
                            Text(perLabel(scheme),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.micro(context)),
                            SaveButton(schemeId: scheme.id, size: 20),
                          ],
                        ),
                      ),
                    ],
                  ),
            ),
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

/// A rounded chip that toggles. Used for both filters ("only what I qualify
/// for") and categories, which differ only in whether they carry a colour dot.
class ChipButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// The category's gradient, shown as a dot. Null on a plain filter chip.
  final Gradient? dot;
  const ChipButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.dot,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.fill : c.card,
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: selected ? c.fill : c.line2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dot != null) ...[
                  Container(
                    width: 10,
                    height: 10,
                    decoration:
                        BoxDecoration(gradient: dot, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 7),
                ],
                Text(label,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: selected ? c.onFill : c.ink)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The sticky search field: a paper pill on the sand ground.
class SearchPill extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  const SearchPill({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final has = controller.text.trim().isNotEmpty;
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: c.line),
      ),
      padding: const EdgeInsets.only(left: 18, right: 6),
      child: Row(
        children: [
          Icon(Icons.search, size: 20, color: c.inkSoft),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: AppText.bodyText(context),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isDense: true,
                hintText: hint,
                hintStyle: AppText.bodyText(context, color: c.inkSoft),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          if (has)
            IconButton(
              tooltip: app.t('Clear', 'पुसा'),
              icon: Icon(Icons.close, size: 20, color: c.inkSoft),
              onPressed: () {
                controller.clear();
                onChanged('');
              },
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}

/// A category header: the gradient swatch that ties the section to its cards,
/// the name in the serif, and how many schemes sit under it.
class SectionHead extends StatelessWidget {
  final String title;
  final String? count;
  final Gradient? swatch;
  const SectionHead(this.title, {super.key, this.count, this.swatch});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 14, 6, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (swatch != null) ...[
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                gradient: swatch,
                borderRadius: BorderRadius.circular(7),
              ),
            ),
            const SizedBox(width: 9),
          ],
          Flexible(child: Text(title, style: AppText.serif(context, size: 17))),
          if (count != null) ...[
            const SizedBox(width: 8),
            Text(count!, style: AppText.micro(context)),
          ],
          const SizedBox(width: 10),
          Expanded(child: Container(height: 1, color: c.line2)),
        ],
      ),
    );
  }
}

/// The floating pill navigation. Four tabs, riding above the content on a
/// fade of the ground colour so the list scrolls behind it rather than
/// stopping dead at a bar.
class PillNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final List<(IconData icon, String label)> tabs;
  const PillNav({
    super.key,
    required this.index,
    required this.onSelect,
    required this.tabs,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.screen.withValues(alpha: 0), c.screen],
          stops: const [0, 0.4],
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: c.line),
        ),
        padding: const EdgeInsets.all(6),
        child: Row(
          children: [
            for (int i = 0; i < tabs.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == index,
                  child: Material(
                    color: i == index ? c.fill : Colors.transparent,
                    borderRadius: BorderRadius.circular(30),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(30),
                      onTap: () => onSelect(i),
                      child: Container(
                        // A floor, not a fixed height. At 200% text scale an
                        // icon and a label do not fit in 48dp, and a nav bar
                        // that grows is better than one that clips its own
                        // labels for the people most likely to need them.
                        constraints:
                            const BoxConstraints(minHeight: kTapTarget),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(tabs[i].$1,
                                size: 19,
                                color: i == index ? c.onFill : c.ink),
                            const SizedBox(height: 2),
                            // Marathi labels are longer than the English ones
                            // and this bar has four of them across 412dp, so
                            // the label shrinks rather than clipping.
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(tabs[i].$2,
                                  maxLines: 1,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          i == index ? c.onFill : c.ink)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The turmeric admission, in full sentences.
///
/// It is deliberately not a one-word chip. "Unconfirmed" is a label somebody
/// skims past; the thing that actually stops a wasted morning at a counter is
/// the sentence telling them to check the amount first.
class HedgeStrip extends StatelessWidget {
  const HedgeStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: c.warn,
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            app.t('These figures are unconfirmed',
                'ही आकडेवारी अद्याप पडताळलेली नाही'),
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: c.onWarn),
          ),
          const SizedBox(height: 4),
          Text(
            app.t(
                'Some of these amounts have not been checked against the official sites recently. Confirm each one before you count on the money.',
                'यातील काही रकमा अलीकडे अधिकृत संकेतस्थळांवर तपासलेल्या नाहीत. पैशांवर भरवसा ठेवण्याआधी प्रत्येक योजना तपासा.'),
            style: TextStyle(
                fontSize: 15,
                height: 1.4,
                color: c.onWarn.withValues(alpha: 0.85)),
          ),
        ],
      ),
    );
  }
}

/// Section heading inside a scrolling screen.
class SectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;

  /// A short colour bar before the title. Optional, and used to tell one
  /// section of a long screen from the next at a glance — the settings page
  /// is otherwise a wall of identical grey rows.
  final Gradient? accent;
  const SectionLabel(this.text, {super.key, this.trailing, this.accent});
  @override
  Widget build(BuildContext context) => Row(
        children: [
          if (accent != null) ...[
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                gradient: accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 9),
          ],
          Expanded(child: Text(text, style: AppText.heading(context, size: 17))),
          if (trailing != null) trailing!,
        ],
      );
}
