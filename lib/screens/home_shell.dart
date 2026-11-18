import 'package:flutter/material.dart';
import '../app_state.dart';
import '../auth.dart';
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
    final c = AppColors.of(context);
    final mine = app.eligible;
    final nearMisses = app.nearMisses.take(2).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, kNavInset),
      children: [
        const _HomeHeader(),
        const SizedBox(height: 18),
        const EntitlementCard(),
        if (mine.isEmpty) ...[
          const SizedBox(height: 14),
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
        const _PapersCard(),
        if (mine.isNotEmpty) ...[
          _Title(
            app.t('Your schemes', 'तुमच्या योजना'),
            count: app.t('${mine.length}', app.digits('${mine.length}')),
          ),
          for (int i = 0; i < mine.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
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
          _Title(
            app.t('Almost there', 'थोडक्यात हुकलं'),
            subtitle: app.t('You miss these by just one rule.',
                'या योजना फक्त एका अटीने हुकल्या.'),
          ),
          for (final s in nearMisses)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SchemeCard(
                scheme: s,
                showNearMiss: true,
                onTap: () => Navigator.of(context)
                    .push(Motion.route(DetailScreen(scheme: s))),
              ),
            ),
        ],
        const SizedBox(height: 10),
        PressResponse(
          onTap: onSeeAll,
          borderRadius: BorderRadius.circular(40),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              border: Border.all(color: c.line2, width: 1.2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.grid_view_rounded, size: 18, color: c.ink),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    app.t('Browse all ${app.schemes.length} schemes',
                        'सर्व ${app.digits('${app.schemes.length}')} योजना पहा'),
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: c.ink),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A section title on the home tab: the name on the left, the count in a
/// small bubble beside it, and an optional one-line explanation underneath.
class _Title extends StatelessWidget {
  final String title;
  final String? count, subtitle;
  const _Title(this.title, {this.count, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 26, 2, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(title, style: AppText.serif(context, size: 19)),
              ),
              if (count != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                  decoration: BoxDecoration(
                    color: c.fill,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(count!,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.onFill)),
                ),
              ],
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(subtitle!, style: AppText.label(context, size: 13)),
          ],
        ],
      ),
    );
  }
}

/// A greeting and the app's name on the left, the profile avatar pinned to the
/// right corner. The greeting carries the profile's name, so on a shared
/// family phone it is always clear whose results are on screen.
class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    final raw = app.active.name.trim();
    final name = raw.isEmpty ? raw : raw[0].toUpperCase() + raw.substring(1);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty
                      ? app.t('Namaste', 'नमस्कार')
                      : app.t('Namaste, $name', 'नमस्कार, $name'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label(context, size: 14),
                ),
                const SizedBox(height: 2),
                Text(app.t('MajhaLabh', 'माझा लाभ'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.serif(context, size: 24)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            button: true,
            label: app.t('Profile: ${app.profileName(app.active)}',
                'प्रोफाइल: ${app.profileName(app.active)}'),
            child: PressResponse(
              onTap: () => Navigator.of(context)
                  .push(Motion.route(const ProfileScreen())),
              borderRadius: BorderRadius.circular(30),
              child: const ProfileAvatar(size: 46),
            ),
          ),
        ],
      ),
    );
  }
}

/// A round avatar for whoever's results are on screen: their Google photo if
/// there is one, otherwise the first letter of their name, otherwise a plain
/// person mark.
class ProfileAvatar extends StatelessWidget {
  final double size;
  const ProfileAvatar({super.key, this.size = 46});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final name = app.active.name.trim();
    final photo = auth.account?.photoUrl;

    Widget letter() => Center(
          child: name.isEmpty
              ? Icon(Icons.person_outline, color: c.onFill, size: size * 0.5)
              : Text(String.fromCharCode(name.runes.first).toUpperCase(),
                  style: TextStyle(
                      fontSize: size * 0.42,
                      fontWeight: FontWeight.w700,
                      color: c.onFill)),
        );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.fill,
        shape: BoxShape.circle,
        border: Border.all(color: c.card, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: c.ink.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: photo == null
          ? letter()
          : Image.network(photo,
              fit: BoxFit.cover, errorBuilder: (_, __, ___) => letter()),
    );
  }
}

/// A rupee figure that counts up from zero the first time it is shown, and
/// lands exactly on [value]. Under reduced motion it is simply the figure.
class CountUpRupees extends StatelessWidget {
  final int value;
  final TextStyle style;
  final Duration duration;
  const CountUpRupees({
    super.key,
    required this.value,
    required this.style,
    this.duration = const Duration(milliseconds: 1300),
  });

  @override
  Widget build(BuildContext context) {
    final text = Semantics(
      label: app.rupees(value),
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.toDouble()),
        duration: Motion.duration(context, duration),
        curve: Curves.easeOutQuart,
        builder: (context, v, _) => Text(
          app.rupees(v.round()),
          maxLines: 1,
          style: style,
        ),
      ),
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: text,
    );
  }
}

/// The headline figure and what stands behind it.
///
/// The three kinds of money are named and kept apart — a single total that
/// silently added ₹5 lakh of insurance cover to a ₹30,000 pension would be the
/// most consequential lie the app could tell — and the reason they are not
/// summed is written on the card itself.
class EntitlementCard extends StatelessWidget {
  const EntitlementCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final count = app.eligible.length;
    final rows = app.moneyBreakdown;
    final dots = [c.coralA, c.sageA, c.blueA];

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1C1912), Color(0xFF3A2F22)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: c.ink.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // A soft warm sun in the corner, the one piece of decoration.
          Positioned(
            right: -70,
            top: -70,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  c.coralA.withValues(alpha: 0.45),
                  c.coralA.withValues(alpha: 0),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(app.t('You may be entitled to', 'तुम्हाला मिळू शकतात'),
                    style: AppText.label(context,
                        size: 14, color: c.onFillSoft)),
                const SizedBox(height: 6),
                CountUpRupees(
                  value: app.yearlyTotal,
                  style: AppText.money(context, size: 46, color: c.onFill),
                ),
                const SizedBox(height: 4),
                Text(
                  app.t('per year · from $count schemes',
                      'दरवर्षी · ${app.digits('$count')} योजनांमधून'),
                  style: AppText.bodyText(context,
                      size: 14, color: c.onFillSoft),
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < rows.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _MoneyTile(
                          dot: dots[i],
                          label: breakdownLabel(rows[i].$1),
                          value: app.rupees(rows[i].$2),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  app.t('Insurance cover is not added to the total.',
                      'विमा कवच एकूण रकमेत जोडलेले नाही.'),
                  style: AppText.micro(context, color: c.onFillSoft),
                ),
                if (app.eligibleTotalIsUnverified) ...[
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(Icons.info_outline,
                            size: 15, color: c.warn),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          app.t(
                              'Some amounts are not yet verified. Confirm before you count on the money.',
                              'काही रकमा अद्याप पडताळलेल्या नाहीत. पैशांवर भरवसा ठेवण्याआधी तपासा.'),
                          style: AppText.micro(context, color: c.warn),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String breakdownLabel(String key) => switch (key) {
      'recurring' => app.t('Yearly', 'वार्षिक'),
      'oneTime' => app.t('One-time', 'एकवेळ'),
      _ => app.t('Insurance', 'विमा'),
    };

class _MoneyTile extends StatelessWidget {
  final Color dot;
  final String label, value;
  const _MoneyTile(
      {required this.dot, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.micro(context, color: c.onFillSoft)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                maxLines: 1,
                style: AppText.money(context, size: 17, color: c.onFill)),
          ),
        ],
      ),
    );
  }
}

/// Paperwork progress. Missing papers is the single biggest reason people are
/// turned away at the counter, so the app counts them once and reuses the
/// answer everywhere.
class _PapersCard extends StatelessWidget {
  const _PapersCard();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final needed = <String>{
      for (final s in app.eligible) ...s.documentsRequired,
    };
    if (needed.isEmpty) return const SizedBox.shrink();
    final held = needed.where(app.hasDocument).length;
    final done = held == needed.length;

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: PressResponse(
        onTap: () => Navigator.of(context)
            .push(Motion.route(const ProfileScreen(startAtDocuments: true))),
        borderRadius: BorderRadius.circular(22),
        child: Container(
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: c.line),
          ),
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: c.chip(done ? 'sage' : 'blue'),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                    done ? Icons.check_rounded : Icons.folder_open_outlined,
                    color: c.chipInk,
                    size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.t('You have $held of ${needed.length} papers',
                          '${app.digits('${needed.length}')} पैकी ${app.digits('$held')} कागदपत्रं तुमच्याकडे आहेत'),
                      style: AppText.heading(context, size: 15),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: held / needed.length),
                        duration: Motion.duration(context, Motion.slow),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => LinearProgressIndicator(
                          value: v,
                          minHeight: 6,
                          backgroundColor: c.line2,
                          color: c.good,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right, color: c.inkSoft),
            ],
          ),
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
        borderRadius: BorderRadius.circular(22),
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
