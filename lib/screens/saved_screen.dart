import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail_screen.dart';
import 'home_shell.dart' show kNavInset;

/// The shortlist. The thing a user comes back for: the four schemes they
/// actually intend to chase, with what they are worth and where each one stands.
class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final saved = app.savedSchemes;

    if (saved.isEmpty) {
      return EmptyState(
        icon: Icons.bookmark_border,
        title: app.t('Nothing saved yet', 'अजून काही जतन केलेलं नाही'),
        body: app.t(
            'Tap the bookmark on any scheme to keep it here, so you can find it again when you go to apply.',
            'कोणत्याही योजनेवरील बुकमार्कवर टॅप करा म्हणजे ती इथे राहील, आणि अर्ज करताना पुन्हा सापडेल.'),
      );
    }

    // Group by where the user says they have got to, so "applied" doesn't sit
    // mixed in with "haven't started".
    final byStatus = <ApplicationStatus, List<Scheme>>{};
    for (final s in saved) {
      byStatus.putIfAbsent(app.statusOf(s.id), () => []).add(s);
    }
    const order = [
      ApplicationStatus.none,
      ApplicationStatus.interested,
      ApplicationStatus.applied,
      ApplicationStatus.received,
      ApplicationStatus.rejected,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, kNavInset),
      children: [
        Text(app.t('Saved', 'जतन केलेल्या'), style: AppText.title(context)),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: c.chip('sage'),
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                app.t('Your saved schemes are worth',
                    'तुमच्या जतन केलेल्या योजनांचं मूल्य'),
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: c.chipInkFaint),
              ),
              const SizedBox(height: 6),
              Text(
                app.t('${app.rupees(app.savedYearlyTotal)} a year',
                    'दरवर्षी ${app.rupees(app.savedYearlyTotal)}'),
                style: TextStyle(
                    fontFamily: AppText.display,
                    fontSize: 30,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                    color: c.chipInk),
              ),
              const SizedBox(height: 4),
              Text(
                app.t('Recurring cash only. One-time and cover benefits are extra.',
                    'फक्त नियमित रोख. एकवेळचे व संरक्षण लाभ यात धरलेले नाहीत.'),
                style: TextStyle(
                    fontSize: 13, height: 1.4, color: c.chipInkSoft),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        for (final status in order)
          if (byStatus[status] != null) ...[
            SectionLabel(status == ApplicationStatus.none
                ? app.t('To look at', 'बघायच्या')
                : statusLabel(status)),
            const SizedBox(height: 10),
            for (int i = 0; i < byStatus[status]!.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: StaggerIn(
                  index: i,
                  child: SchemeCard(
                    scheme: byStatus[status]![i],
                    showEligible: app.onboardingComplete &&
                        app.isEligible(byStatus[status]![i]),
                    onTap: () => Navigator.of(context).push(Motion.route(
                        DetailScreen(scheme: byStatus[status]![i]))),
                  ),
                ),
              ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}
