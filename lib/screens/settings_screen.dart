import 'package:flutter/material.dart';
import '../app_state.dart';
import '../motion.dart';
import '../theme.dart';
import '../widgets.dart';
import 'intro_screen.dart';
import 'profile_screen.dart';

/// Language, appearance, the household's profiles, and the erase control.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        Text(app.t('Settings', 'सेटिंग्ज'), style: AppText.title(context)),
        const SizedBox(height: 22),

        SectionLabel(app.t('Language', 'भाषा')),
        const SizedBox(height: 10),
        _Card(children: [
          _Choice(
            label: 'मराठी',
            sub: 'Marathi',
            selected: app.lang == 'mr',
            onTap: () => app.setLang('mr'),
          ),
          _Choice(
            label: 'English',
            sub: 'इंग्रजी',
            selected: app.lang == 'en',
            onTap: () => app.setLang('en'),
          ),
        ]),

        const SizedBox(height: 26),
        SectionLabel(app.t('Appearance', 'दिसणं')),
        const SizedBox(height: 10),
        _Card(children: [
          _Choice(
            label: app.t('Light', 'उजळ'),
            icon: Icons.light_mode_outlined,
            selected: app.themeMode == ThemeMode.light,
            onTap: () => app.setThemeMode(ThemeMode.light),
          ),
          _Choice(
            label: app.t('Dark', 'गडद'),
            icon: Icons.dark_mode_outlined,
            selected: app.themeMode == ThemeMode.dark,
            onTap: () => app.setThemeMode(ThemeMode.dark),
          ),
          _Choice(
            label: app.t('Same as my phone', 'फोनप्रमाणे'),
            icon: Icons.phone_android_outlined,
            selected: app.themeMode == ThemeMode.system,
            onTap: () => app.setThemeMode(ThemeMode.system),
          ),
        ]),

        const SizedBox(height: 26),
        SectionLabel(app.t('Who are we checking for?', 'कोणासाठी तपासतोय?')),
        const SizedBox(height: 4),
        Text(
          app.t(
              'One phone often serves a whole household. Add your mother, your son — each keeps their own answers and saved schemes.',
              'एकच फोन अख्ख्या घरासाठी वापरला जातो. आई, मुलगा — प्रत्येकाची उत्तरं व जतन केलेल्या योजना वेगळ्या राहतात.'),
          style: AppText.label(context),
        ),
        const SizedBox(height: 10),
        _Card(children: [
          for (final p in app.profiles)
            _Choice(
              label: app.profileName(p),
              icon: Icons.person_outline,
              selected: p.id == app.activeProfileId,
              onTap: () => app.switchProfile(p.id),
              onLongPress: () => _rename(context, p.id, app.profileName(p)),
              trailing: app.canDeleteProfile
                  ? IconButton(
                      icon: Icon(Icons.delete_outline, color: c.inkSoft),
                      tooltip: app.t('Remove ${app.profileName(p)}',
                          '${app.profileName(p)} काढा'),
                      onPressed: () => _confirmDeleteProfile(
                          context, p.id, app.profileName(p)),
                    )
                  : null,
            ),
        ]),
        const SizedBox(height: 10),
        _Action(
          icon: Icons.person_add_alt,
          label: app.t('Add another person', 'आणखी एक व्यक्ती जोडा'),
          onTap: () => _addProfile(context),
        ),
        _Action(
          icon: Icons.edit_outlined,
          label: app.t('Edit answers and papers', 'उत्तरं व कागदपत्रं बदला'),
          onTap: () =>
              Navigator.of(context).push(Motion.route(const ProfileScreen())),
        ),

        const SizedBox(height: 26),
        SectionLabel(app.t('About', 'माहिती')),
        const SizedBox(height: 10),
        _Action(
          icon: Icons.replay_outlined,
          label: app.t('Show the introduction again', 'ओळख पुन्हा बघा'),
          onTap: () =>
              Navigator.of(context).push(Motion.route(const IntroScreen())),
        ),
        _Action(
          icon: Icons.delete_forever_outlined,
          label: app.t('Delete all my data', 'माझी सर्व माहिती हटवा'),
          danger: true,
          onTap: () => _confirmDeleteAll(context),
        ),

        const SizedBox(height: 22),
        Container(
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.line),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.lock_outline, size: 17, color: c.sageDeep),
                  const SizedBox(width: 8),
                  Text(app.t('Everything stays on this phone',
                      'सर्व काही याच फोनवर राहतं'),
                      style: AppText.heading(context, size: 16)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                app.t(
                    'Your answers are worked out on this device and are never sent anywhere. MajhaLabh is an independent app — it is not run by any government department, and it will never ask you for an Aadhaar number, bank details or an OTP.',
                    'तुमची उत्तरं याच फोनवर तपासली जातात आणि कुठेही पाठवली जात नाहीत. MajhaLabh हे स्वतंत्र अ‍ॅप आहे — कोणताही सरकारी विभाग ते चालवत नाही, आणि ते तुम्हाला आधार क्रमांक, बँक तपशील किंवा ओटीपी कधीही विचारणार नाही.'),
                style: AppText.label(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _addProfile(BuildContext context) {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.of(dialogContext).card,
        title: Text(app.t('Who is this for?', 'ही कोणासाठी?'),
            style: AppText.heading(dialogContext, size: 18)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: AppText.bodyText(dialogContext),
          decoration: InputDecoration(
            hintText: app.t('Name, e.g. Aai', 'नाव, उदा. आई'),
            hintStyle: AppText.bodyText(dialogContext,
                color: AppColors.of(dialogContext).inkSoft),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(app.t('Cancel', 'रद्द करा')),
          ),
          TextButton(
            onPressed: () {
              app.addProfile(controller.text);
              Navigator.of(dialogContext).pop();
            },
            child: Text(app.t('Add', 'जोडा')),
          ),
        ],
      ),
    );
  }

  void _rename(BuildContext context, String id, String current) {
    final controller = TextEditingController(text: current);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.of(dialogContext).card,
        title: Text(app.t('Rename', 'नाव बदला'),
            style: AppText.heading(dialogContext, size: 18)),
        content: TextField(
            controller: controller,
            autofocus: true,
            style: AppText.bodyText(dialogContext)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(app.t('Cancel', 'रद्द करा')),
          ),
          TextButton(
            onPressed: () {
              app.renameProfile(id, controller.text);
              Navigator.of(dialogContext).pop();
            },
            child: Text(app.t('Save', 'जतन करा')),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteProfile(BuildContext context, String id, String name) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.of(dialogContext).card,
        title: Text(app.t('Remove $name?', '$name काढायचं?'),
            style: AppText.heading(dialogContext, size: 18)),
        content: Text(
          app.t('Their answers and saved schemes will be deleted from this phone.',
              'त्यांची उत्तरं व जतन केलेल्या योजना या फोनवरून हटवल्या जातील.'),
          style: AppText.bodyText(dialogContext),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(app.t('Keep', 'ठेवा')),
          ),
          TextButton(
            onPressed: () {
              app.deleteProfile(id);
              Navigator.of(dialogContext).pop();
            },
            child: Text(app.t('Remove', 'काढा'),
                style: TextStyle(color: AppColors.of(dialogContext).coralDeep)),
          ),
        ],
      ),
    );
  }

  /// Under the DPDP Act erasure is the user's right, and this app is asking a
  /// lot of trust — caste, income, disability, widowhood. So the control is
  /// plain, reachable, and does exactly what it says.
  void _confirmDeleteAll(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.of(dialogContext).card,
        title: Text(app.t('Delete everything?', 'सर्व काही हटवायचं?'),
            style: AppText.heading(dialogContext, size: 18)),
        content: Text(
          app.t(
              'Every answer, saved scheme and person will be erased from this phone. This cannot be undone.',
              'प्रत्येक उत्तर, जतन केलेली योजना आणि व्यक्ती या फोनवरून पुसली जाईल. हे पूर्ववत करता येणार नाही.'),
          style: AppText.bodyText(dialogContext),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(app.t('Cancel', 'रद्द करा')),
          ),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(dialogContext);
              await app.clearAllData();
              navigator.pop();
            },
            child: Text(app.t('Delete everything', 'सर्व हटवा'),
                style: TextStyle(color: AppColors.of(dialogContext).coralDeep)),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _Choice extends StatelessWidget {
  final String label;
  final String? sub;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget? trailing;
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
    this.sub,
    this.icon,
    this.onLongPress,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          constraints: const BoxConstraints(minHeight: kTapTarget + 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 21, color: c.inkSoft),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppText.bodyText(context, color: c.ink)),
                    if (sub != null)
                      Text(sub!, style: AppText.label(context)),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 21,
                color: selected ? c.coralDeep : c.inkSoft,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fg = danger ? c.coralDeep : c.ink;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: kTapTarget),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 21, color: fg),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label, style: AppText.bodyText(context, color: fg)),
            ),
            Icon(Icons.chevron_right, color: c.inkSoft),
          ],
        ),
      ),
    );
  }
}
