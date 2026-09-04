import 'package:flutter/material.dart';
import '../app_state.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'browse_screen.dart';
import 'detail_screen.dart';
import 'profile_screen.dart';
import 'saved_screen.dart';
import 'settings_screen.dart';

/// The hub. Before this, the app was a one-way funnel that ended on a list and
/// left the user nowhere to return to; now there is somewhere to come back to.
///
/// Four tabs, in the order the design fixes them: what you are owed, everything
/// that exists, what you kept, and the switches. The nav floats over the
/// content rather than sitting under it, so a list of two hundred schemes
/// scrolls behind the bar instead of stopping dead at it.
class HomeShell extends StatefulWidget {
  final int initialTab;
  const HomeShell({super.key, this.initialTab = 0});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Stack(
              children: [
                // IndexedStack, so switching tabs keeps your scroll position
                // and your half-typed search instead of throwing them away.
                IndexedStack(
                  index: _tab,
                  children: [
                    _HomeTab(onSeeAll: () => setState(() => _tab = 1)),
                    const BrowseScreen(),
                    const SavedScreen(),
                    const SettingsScreen(),
                  ],
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: SafeArea(
                    top: false,
                    child: PillNav(
                      index: _tab,
                      onSelect: (i) => setState(() => _tab = i),
                      tabs: [
                        (Icons.home_outlined, app.t('Home', 'मुख्य')),
                        (Icons.grid_view_outlined, app.t('Schemes', 'योजना')),
                        (Icons.bookmark_border, app.t('Saved', 'जतन')),
                        (Icons.settings_outlined, app.t('Settings', 'सेटिंग्ज')),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Height the floating nav needs at the bottom of every scrolling tab, so the
/// last card is not permanently parked underneath it.
const double kNavInset = 104;

class _HomeTab extends StatelessWidget {
  final VoidCallback onSeeAll;
  const _HomeTab({required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final mine = app.eligible;
    final nearMisses = app.nearMisses.take(2).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, kNavInset),
      children: [
        const _HomeHeader(),
        const SizedBox(height: 4),
        const EntitlementCard(),
        if (app.eligible.isEmpty) ...[
          const SizedBox(height: 16),
          _Nudge(
            icon: Icons.assignment_outlined,
            title: app.t('Finish your answers', 'तुमची उत्तरं पूर्ण करा'),
            body: app.t(
                'A few more questions and we can tell you what you qualify for.',
                'आणखी काही प्रश्न, मग तुम्ही कशासाठी पात्र आहात ते सांगता येईल.'),
            actionLabel: app.t('Continue', 'पुढे चालू ठेवा'),
            onAction: () =>
                Navigator.of(context).push(Motion.route(const ProfileScreen())),
          ),
        ],
        if (mine.isNotEmpty) ...[
          SectionHead(
            app.t('Your schemes', 'तुमच्या योजना'),
            count: app.t('${mine.length}', app.digits('${mine.length}')),
          ),
          for (int i = 0; i < mine.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: StaggerIn(
                index: i,
                child: SchemeCard(
                  scheme: mine[i],
                  showEligible: true,
                  onTap: () => Navigator.of(context)
                      .push(Motion.route(DetailScreen(scheme: mine[i]))),
                ),
              ),
            ),
        ],
        if (nearMisses.isNotEmpty) ...[
          SectionHead(app.t('Close, but not quite', 'थोडक्यात हुकलं')),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
            child: Text(
              app.t(
                  'You miss these by one thing. Criteria change, so it is worth checking.',
                  'या योजना एका गोष्टीमुळे हुकल्या. नियम बदलत असतात, त्यामुळे तपासणं फायद्याचं.'),
              style: AppText.label(context),
            ),
          ),
          for (final s in nearMisses)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: SchemeCard(
                scheme: s,
                showNearMiss: true,
                onTap: () => Navigator.of(context)
                    .push(Motion.route(DetailScreen(scheme: s))),
              ),
            ),
        ],
        const SizedBox(height: 6),
        _PapersCard(),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: onSeeAll,
            child: Text(
              app.t('Browse all ${app.schemes.length} schemes',
                  'सर्व ${app.digits('${app.schemes.length}')} योजना पहा'),
              style: AppText.label(context, color: AppColors.of(context).ink),
            ),
          ),
        ),
      ],
    );
  }
}

/// Wordmark, language, and whose results are on screen. The profile pill is
/// deliberately at the top of every visit: on a shared household phone, the
/// worst failure this app has is quietly showing a father his daughter's money.
class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 0, 14),
      // Wordmark and profile only. The language toggle used to sit here too,
      // but three rigid children on a 360dp phone at 200% text scale is an
      // overflow, not a header — and language already has a permanent home in
      // Settings and on every intro slide.
      child: Row(
        children: [
          Expanded(
            child: Text(app.t('MajhaLabh', 'माझा लाभ'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.serif(context, size: 20)),
          ),
          const SizedBox(width: 12),
          Flexible(
              child: PressResponse(
            onTap: () =>
                Navigator.of(context).push(Motion.route(const ProfileScreen())),
            borderRadius: BorderRadius.circular(30),
            child: Container(
              constraints: const BoxConstraints(minHeight: kTapTarget),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: c.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(app.profileName(app.active),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: c.ink)),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.expand_more, size: 18, color: c.inkSoft),
                ],
              ),
            ),
          )),
        ],
      ),
    );
  }
}

/// The headline figure and what stands behind it.
///
/// The three rows are the point of this card. A single total that silently
/// added ₹5 lakh of insurance cover to a ₹30,000 pension would be the most
/// consequential lie the app could tell, so the kinds of money are named,
/// listed apart, and the reason they are not summed is written underneath —
/// not tucked into an info icon nobody taps.
class EntitlementCard extends StatefulWidget {
  const EntitlementCard({super.key});
  @override
  State<EntitlementCard> createState() => _EntitlementCardState();
}

class _EntitlementCardState extends State<EntitlementCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final count = app.eligible.length;
    final rows = app.moneyBreakdown;
    final gradients = [c.chip('coral'), c.chip('sage'), c.chip('blue')];

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: c.line),
      ),
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (app.eligibleTotalIsUnverified) ...[
            const HedgeStrip(),
            const SizedBox(height: 14),
          ],
          Text(app.t('You may be entitled to', 'तुम्हाला मिळू शकतात'),
              style: AppText.label(context)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(app.rupees(app.yearlyTotal),
                maxLines: 1, style: AppText.money(context, size: 52)),
          ),
          const SizedBox(height: 2),
          Text(
            app.t('this year · across $count schemes',
                'या वर्षी · ${app.digits('$count')} योजनांमधून'),
            style: AppText.bodyText(context, size: 16),
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: c.line2),
          const SizedBox(height: 12),
          for (int i = 0; i < rows.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: _BreakdownRow(
                dot: gradients[i],
                label: _breakdownLabel(rows[i].$1),
                value: app.rupees(rows[i].$2),
              ),
            ),
          Text(
            app.t(
                'Insurance cover is not added into the total — it only pays when you use it.',
                'विमा कवच रकमेत जोडलेले नाही — ते खर्च झाल्यावरच मिळते.'),
            style: AppText.micro(context),
          ),
          if (count > 0) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: PillButton(
                label: _expanded
                    ? app.t('Hide the schemes', 'योजना लपवा')
                    : app.t('See the schemes behind this',
                        'या रकमेतील योजना पहा'),
                trailing: _expanded ? Icons.expand_less : Icons.expand_more,
                onTap: () => setState(() => _expanded = !_expanded),
              ),
            ),
          ],
          if (_expanded)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                children: [
                  for (final s in app.eligible)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 26,
                            decoration: BoxDecoration(
                              gradient: c.chip(s.chipColor),
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(app.tr(s.short),
                                style: AppText.bodyText(context, size: 16)),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            schemeValue(s) == null
                                ? app.t('in kind', 'वस्तूरूप')
                                : app.rupees(schemeValue(s)!),
                            style: AppText.money(context, size: 17),
                          ),
                        ],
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

String _breakdownLabel(String key) => switch (key) {
      'recurring' => app.t('Recurring cash', 'नियमित रोख'),
      'oneTime' => app.t('One-time grants', 'एकवेळ अनुदान'),
      _ => app.t('Insurance cover', 'विमा कवच'),
    };

class _BreakdownRow extends StatelessWidget {
  final Gradient dot;
  final String label, value;
  const _BreakdownRow(
      {required this.dot, required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.only(top: 7),
            decoration: BoxDecoration(gradient: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: AppText.bodyText(context))),
          const SizedBox(width: 8),
          // Loose, and scaling down inside that: at 200% text a six-figure
          // cover amount beside "विमा कवच" is wider than the card, and the
          // figure shrinking is better than the row bleeding off the edge.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(value,
                  maxLines: 1, style: AppText.money(context, size: 19)),
            ),
          ),
        ],
      );
}

/// Paperwork progress. Missing papers is the single biggest reason people are
/// turned away at the counter, so the app counts them once and reuses the
/// answer everywhere.
class _PapersCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final needed = <String>{
      for (final s in app.eligible) ...s.documentsRequired,
    };
    if (needed.isEmpty) return const SizedBox.shrink();
    final held = needed.where(app.hasDocument).length;

    return PressResponse(
      onTap: () => Navigator.of(context)
          .push(Motion.route(const ProfileScreen(startAtDocuments: true))),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.line),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.folder_open_outlined, color: c.ink, size: 26),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.t('You have $held of ${needed.length} papers',
                        '${app.digits('${needed.length}')} पैकी ${app.digits('$held')} कागदपत्रं तुमच्याकडे आहेत'),
                    style: AppText.heading(context, size: 16),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    app.t('Tick what you already have.',
                        'तुमच्याकडे जे आहे ते खूण करा.'),
                    style: AppText.label(context),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: c.inkSoft),
          ],
        ),
      ),
    );
  }
}

class _Nudge extends StatelessWidget {
  final IconData icon;
  final String title, body, actionLabel;
  final VoidCallback onAction;
  const _Nudge({
    required this.icon,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.line),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: c.ink),
          const SizedBox(height: 10),
          Text(title, style: AppText.heading(context, size: 17)),
          const SizedBox(height: 6),
          Text(body, style: AppText.bodyText(context)),
          const SizedBox(height: 14),
          PillButton(label: actionLabel, onTap: onAction),
        ],
      ),
    );
  }
}
