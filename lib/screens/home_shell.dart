import 'package:flutter/material.dart';
import '../app_state.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'browse_screen.dart';
import 'detail_screen.dart';
import 'profile_screen.dart';
import 'saved_screen.dart';
import 'schemes_screen.dart';
import 'settings_screen.dart';

/// The hub. Before this, the app was a one-way funnel that ended on a list and
/// left the user nowhere to return to; now there is somewhere to come back to.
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
        final c = AppColors.of(context);
        return Scaffold(
          body: SafeArea(
            bottom: false,
            // IndexedStack, so switching tabs keeps your scroll position and
            // your half-typed search instead of throwing them away.
            child: IndexedStack(
              index: _tab,
              children: [
                _HomeTab(onSeeAll: () => setState(() => _tab = 1)),
                const BrowseScreen(),
                const SavedScreen(),
                const SettingsScreen(),
              ],
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            backgroundColor: c.card,
            indicatorColor: c.coralDeep.withValues(alpha: 0.16),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home),
                label: app.t('Home', 'मुख्य'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.search),
                selectedIcon: const Icon(Icons.search),
                label: app.t('Browse', 'शोधा'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.bookmark_border),
                selectedIcon: const Icon(Icons.bookmark),
                label: app.t('Saved', 'जतन'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.settings_outlined),
                selectedIcon: const Icon(Icons.settings),
                label: app.t('Settings', 'सेटिंग्ज'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HomeTab extends StatelessWidget {
  final VoidCallback onSeeAll;
  const _HomeTab({required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final top = app.eligible.take(3).toList();
    final nearMisses = app.nearMisses.take(2).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(app.t('Namaskar', 'नमस्कार'),
                      style: AppText.label(context)),
                  const SizedBox(height: 2),
                  Text(app.profileName(app.active),
                      style: AppText.title(context)),
                ],
              ),
            ),
            const LangToggle(),
          ],
        ),
        const SizedBox(height: 20),
        _TotalCard(onTap: onSeeAll),
        if (app.eligible.isEmpty) ...[
          const SizedBox(height: 20),
          _Nudge(
            icon: Icons.assignment_outlined,
            title: app.t('Finish your answers',
                'तुमची उत्तरं पूर्ण करा'),
            body: app.t(
                'A few more questions and we can tell you what you qualify for.',
                'आणखी काही प्रश्न, मग तुम्ही कशासाठी पात्र आहात ते सांगता येईल.'),
            actionLabel: app.t('Continue', 'पुढे चालू ठेवा'),
            onAction: () => Navigator.of(context)
                .push(Motion.route(const ProfileScreen())),
          ),
        ],
        if (top.isNotEmpty) ...[
          const SizedBox(height: 26),
          SectionLabel(
            app.t('Your schemes', 'तुमच्या योजना'),
            trailing: TextButton(
              onPressed: () => Navigator.of(context)
                  .push(Motion.route(const SchemesScreen())),
              child: Text(app.t('See all', 'सर्व बघा'),
                  style: AppText.label(context, color: c.coralDeep)),
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < top.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: StaggerIn(
                index: i,
                child: SchemeCard(
                  scheme: top[i],
                  showEligible: true,
                  onTap: () => Navigator.of(context)
                      .push(Motion.route(DetailScreen(scheme: top[i]))),
                ),
              ),
            ),
        ],
        if (nearMisses.isNotEmpty) ...[
          const SizedBox(height: 14),
          SectionLabel(app.t('Close, but not quite', 'थोडक्यात हुकलं')),
          const SizedBox(height: 4),
          Text(
            app.t(
                'You miss these by one thing. Criteria change, so it is worth checking.',
                'या योजना एका गोष्टीमुळे हुकल्या. नियम बदलत असतात, त्यामुळे तपासणं फायद्याचं.'),
            style: AppText.label(context),
          ),
          const SizedBox(height: 12),
          for (final s in nearMisses)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SchemeCard(
                scheme: s,
                onTap: () => Navigator.of(context)
                    .push(Motion.route(DetailScreen(scheme: s))),
              ),
            ),
        ],
        const SizedBox(height: 14),
        _PapersCard(),
      ],
    );
  }
}

/// The headline figure, and the way back into the full list.
class _TotalCard extends StatelessWidget {
  final VoidCallback onTap;
  const _TotalCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final total = app.yearlyTotal;
    return PressResponse(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
        decoration: BoxDecoration(
          gradient: c.chip('coral'),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              app.t('You could receive every year',
                  'तुम्हाला दरवर्षी मिळू शकतात'),
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: c.chipInkFaint),
            ),
            const SizedBox(height: 8),
            Text(app.rupees(total),
                style: TextStyle(
                    fontFamily: AppText.display,
                    fontSize: 40,
                    height: 1.05,
                    fontWeight: FontWeight.w600,
                    color: c.chipInk)),
            const SizedBox(height: 6),
            Text(
              app.t(
                  'from ${app.eligible.length} schemes you qualify for',
                  'तुम्ही पात्र असलेल्या ${app.digits('${app.eligible.length}')} योजनांमधून'),
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: c.chipInkSoft),
            ),
          ],
        ),
      ),
    );
  }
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
            Icon(Icons.folder_open_outlined, color: c.sageDeep, size: 26),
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
          Icon(icon, color: c.coralDeep),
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
