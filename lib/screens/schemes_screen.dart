import 'package:flutter/material.dart';
import '../app_state.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail_screen.dart';
import 'profile_screen.dart';

/// Every scheme this person qualifies for, ranked by value.
class SchemesScreen extends StatelessWidget {
  const SchemesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final c = AppColors.of(context);
        final schemes = app.eligible;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: c.screen,
            elevation: 0,
            title: Text(app.t('Your schemes', 'तुमच्या योजना'),
                style: AppText.heading(context, size: 19)),
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: c.ink),
              tooltip: app.t('Back', 'मागे'),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            actions: const [LangToggle()],
          ),
          body: SafeArea(
            child: schemes.isEmpty
                ? EmptyState(
                    icon: Icons.search_off,
                    title: app.t('Nothing matched your answers',
                        'तुमच्या उत्तरांशी काही जुळलं नाही'),
                    body: app.t(
                        'That may mean we have not added the right scheme yet — we only have ${app.schemes.length} so far. Check your answers, or browse everything.',
                        'याचा अर्थ योग्य योजना अजून जोडलेली नसेल — आमच्याकडे सध्या ${app.digits('${app.schemes.length}')} योजना आहेत. तुमची उत्तरं तपासा, किंवा सर्व योजना बघा.'),
                    actionLabel: app.t('Check my answers', 'माझी उत्तरं तपासा'),
                    onAction: () => Navigator.of(context)
                        .push(Motion.route(const ProfileScreen())),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    itemCount: schemes.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => StaggerIn(
                      index: i,
                      child: SchemeCard(
                        scheme: schemes[i],
                        showEligible: true,
                        onTap: () => Navigator.of(context)
                            .push(Motion.route(DetailScreen(scheme: schemes[i]))),
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }
}
