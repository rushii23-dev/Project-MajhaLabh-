import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// The pieces that both the Settings tab and the profile screen are built
/// from.
///
/// They used to live as private classes inside `settings_screen.dart`. The
/// profile screen now carries its own settings — language, the household, the
/// erase control — because that is where people look for them, and two copies
/// of a delete-everything dialog is exactly the kind of duplication that ends
/// with one of them quietly not deleting everything.

/// A rounded card that groups rows, with the dividers clipped to its corners.
class SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const SettingsCard({super.key, required this.children});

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

/// One option in a mutually exclusive group, with a radio on the right.
class ChoiceRow extends StatelessWidget {
  final String label;
  final String? sub;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget? trailing;
  const ChoiceRow({
    super.key,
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
          // A selected row carries a wash of the accent, so the choice reads
          // before the radio button does.
          color: selected ? c.coralDeep.withValues(alpha: 0.07) : null,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 21, color: selected ? c.coralDeep : c.inkSoft),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppText.bodyText(context, color: c.ink)),
                    if (sub != null) Text(sub!, style: AppText.label(context)),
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

/// A tappable row with a coloured icon tile. The tile is the colour in this
/// app's settings: a column of identical grey glyphs is the thing that made
/// the old screen hard to scan.
class ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? sub;
  final VoidCallback onTap;

  /// One of the chip gradient keys — `coral`, `sage`, `blue`. Ignored when
  /// [danger] is set, which has a colour of its own and means it.
  final String tint;
  final bool danger;

  const ActionRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.sub,
    this.tint = 'coral',
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fg = danger ? c.coralDeep : c.ink;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: kTapTarget + 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                gradient: danger ? null : c.chip(tint),
                color: danger ? c.coralDeep.withValues(alpha: 0.13) : null,
              ),
              child:
                  Icon(icon, size: 19, color: danger ? c.coralDeep : c.chipInk),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: AppText.bodyText(context, color: fg)),
                  if (sub != null) ...[
                    const SizedBox(height: 2),
                    Text(sub!, style: AppText.micro(context)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: c.inkSoft),
          ],
        ),
      ),
    );
  }
}

/// English / मराठी, as a card of two choices.
class LanguageChoices extends StatelessWidget {
  const LanguageChoices({super.key});

  @override
  Widget build(BuildContext context) => SettingsCard(
        children: [
          ChoiceRow(
            label: 'English',
            sub: 'इंग्रजी',
            selected: app.lang == 'en',
            onTap: () => app.setLang('en'),
          ),
          ChoiceRow(
            label: 'मराठी',
            sub: 'Marathi',
            selected: app.lang == 'mr',
            onTap: () => app.setLang('mr'),
          ),
        ],
      );
}

/// The household: every profile on this phone, with the active one selected.
class HouseholdChoices extends StatelessWidget {
  const HouseholdChoices({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return SettingsCard(
      children: [
        for (final p in app.profiles)
          ChoiceRow(
            label: app.profileName(p),
            icon: Icons.person_outline,
            selected: p.id == app.activeProfileId,
            onTap: () => app.switchProfile(p.id),
            onLongPress: () =>
                showRenameProfileDialog(context, p.id, app.profileName(p)),
            trailing: app.canDeleteProfile
                ? IconButton(
                    icon: Icon(Icons.delete_outline, color: c.inkSoft),
                    tooltip: app.t('Remove ${app.profileName(p)}',
                        '${app.profileName(p)} काढा'),
                    onPressed: () =>
                        confirmRemoveProfile(context, p.id, app.profileName(p)),
                  )
                : null,
          ),
      ],
    );
  }
}

/// The promise the whole app rests on, repeated where someone checking their
/// settings will see it.
class PrivacyNote extends StatelessWidget {
  const PrivacyNote({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: c.sageDeep.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.sageDeep.withValues(alpha: 0.30)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_outline, size: 17, color: c.sageDeep),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  app.t('Everything stays on this phone',
                      'सर्व काही याच फोनवर राहतं'),
                  style: AppText.heading(context, size: 16),
                ),
              ),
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
    );
  }
}

// ---- dialogs ----
//
// Shared on purpose. Two copies of "delete everything" is how one of them ends
// up not deleting everything.

void showAddProfileDialog(BuildContext context) {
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

void showRenameProfileDialog(BuildContext context, String id, String current) {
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

void confirmRemoveProfile(BuildContext context, String id, String name) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.of(dialogContext).card,
      title: Text(app.t('Remove $name?', '$name काढायचं?'),
          style: AppText.heading(dialogContext, size: 18)),
      content: Text(
        app.t(
            'Their answers and saved schemes will be deleted from this phone.',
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
void confirmDeleteAllData(BuildContext context) {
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

/// A recognisable icon per onboarding question, so a list of answers can be
/// scanned by shape instead of read line by line.
IconData iconForQuestionField(String field) => switch (field) {
      'district' => Icons.place_outlined,
      'areaType' => Icons.holiday_village_outlined,
      'ageBand' => Icons.cake_outlined,
      'gender' => Icons.person_outline,
      'incomeBand' => Icons.payments_outlined,
      'socialCategory' => Icons.groups_outlined,
      'occupation' => Icons.work_outline,
      'ownsFarmLand' => Icons.agriculture_outlined,
      'situations' => Icons.flag_outlined,
      _ => Icons.help_outline,
    };

/// The answer a profile currently holds for [question], already translated,
/// or an empty string when it has not been answered.
String answerLabel(Question question) {
  String labelFor(String value) {
    for (final o in question.options) {
      if (o.value == value) return app.tr(o.label);
    }
    return value;
  }

  final v = app.profile[question.field];
  if (question.isMulti) {
    final selected = (v as List?)?.cast<String>() ?? const [];
    return selected.isEmpty ? '' : selected.map(labelFor).join(', ');
  }
  return v is String ? labelFor(v) : '';
}
