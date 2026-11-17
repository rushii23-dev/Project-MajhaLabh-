import 'package:flutter/material.dart';

import '../app_state.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'home_shell.dart' show kNavInset;
import 'profile_screen.dart';
import 'settings_parts.dart';
import 'welcome_screen.dart';

/// Language, the household's profiles, and the erase control.
///
/// No appearance section: the app has one theme by design, so there is nothing
/// here to choose between.
///
/// Everything on this screen also appears on the profile screen, built from
/// the same widgets in `settings_parts.dart`. That is deliberate rather than
/// sloppy — this tab is where someone goes looking for "settings", and the
/// profile screen is where they end up when they want to change an answer and
/// find they also want to switch the language.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, kNavInset),
      children: [
        Text(app.t('Settings', 'सेटिंग्ज'), style: AppText.title(context)),
        const SizedBox(height: 22),
        SectionLabel(app.t('Language', 'भाषा'), accent: c.chip('blue')),
        const SizedBox(height: 10),
        const LanguageChoices(),
        const SizedBox(height: 26),
        SectionLabel(app.t('Who are we checking for?', 'कोणासाठी तपासतोय?'),
            accent: c.chip('sage')),
        const SizedBox(height: 4),
        Text(
          app.t(
              'One phone often serves a whole household. Add your mother, your son — each keeps their own answers and saved schemes.',
              'एकच फोन अख्ख्या घरासाठी वापरला जातो. आई, मुलगा — प्रत्येकाची उत्तरं व जतन केलेल्या योजना वेगळ्या राहतात.'),
          style: AppText.label(context),
        ),
        const SizedBox(height: 10),
        const HouseholdChoices(),
        const SizedBox(height: 10),
        SettingsCard(children: [
          ActionRow(
            icon: Icons.person_add_alt,
            tint: 'sage',
            label: app.t('Add another person', 'आणखी एक व्यक्ती जोडा'),
            onTap: () => showAddProfileDialog(context),
          ),
          ActionRow(
            icon: Icons.edit_outlined,
            tint: 'coral',
            label: app.t('Edit answers and papers', 'उत्तरं व कागदपत्रं बदला'),
            onTap: () =>
                Navigator.of(context).push(Motion.route(const ProfileScreen())),
          ),
        ]),
        const SizedBox(height: 26),
        SectionLabel(app.t('About', 'माहिती'), accent: c.chip('coral')),
        const SizedBox(height: 10),
        SettingsCard(children: [
          ActionRow(
            icon: Icons.replay_outlined,
            tint: 'blue',
            label: app.t(
                'Show the welcome screen again', 'सुरुवातीचं पान पुन्हा बघा'),
            onTap: () =>
                Navigator.of(context).push(Motion.route(const WelcomeScreen())),
          ),
          ActionRow(
            icon: Icons.delete_forever_outlined,
            label: app.t('Delete all my data', 'माझी सर्व माहिती हटवा'),
            danger: true,
            onTap: () => confirmDeleteAllData(context),
          ),
        ]),
        const SizedBox(height: 22),
        const PrivacyNote(),
      ],
    );
  }
}
