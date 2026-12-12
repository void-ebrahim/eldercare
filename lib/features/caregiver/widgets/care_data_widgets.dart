import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/auth_scope.dart';
import '../../../core/care/care_controller.dart';
import '../../../core/care/care_models.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import 'cg_widgets.dart';

class CareDataPage extends StatelessWidget {
  const CareDataPage({
    super.key,
    required this.title,
    required this.child,
    this.leadingContent,
    this.requireElder = true,
  });
  final String title;
  final Widget child;
  final Widget? leadingContent;
  final bool requireElder;

  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    return RefreshIndicator(
      onRefresh: care.refresh,
      child: CgPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: trf('تحديث', 'Refresh'),
                  onPressed: care.loading ? null : care.refresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            if (care.loading) const LinearProgressIndicator(),
            if (care.error != null)
              CareEmpty(
                message: trf(
                  'تعذّر تحميل البيانات. حاول التحديث.',
                  'Could not load data. Try refreshing.',
                ),
              ),
            const SizedBox(height: 16),
            if (leadingContent != null) ...[
              leadingContent!,
              const SizedBox(height: 16),
            ],
            if (requireElder) ...[
              if (care.snapshot.peers.isEmpty)
                const NoLinkedElder()
              else ...[
                DropdownButtonFormField<String>(
                  initialValue:
                      care.snapshot.peers.any(
                        (p) => p.id == care.selectedElderId,
                      )
                      ? care.selectedElderId
                      : null,
                  decoration: InputDecoration(
                    labelText: trf('كبير السن', 'Elder'),
                  ),
                  items: [
                    for (final p in care.snapshot.peers)
                      DropdownMenuItem(value: p.id, child: Text(p.fullName)),
                  ],
                  onChanged: care.loading
                      ? null
                      : (id) {
                          if (id != null) care.selectElder(id);
                        },
                ),
                const SizedBox(height: 16),
                if (care.selectedPerson != null)
                  child
                else
                  CareEmpty(
                    message: trf(
                      'اختر حسابًا لعرض بياناته.',
                      'Choose an elder to view their records.',
                    ),
                  ),
              ],
            ] else
              child,
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class NoLinkedElder extends StatelessWidget {
  const NoLinkedElder({super.key});
  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      children: [
        const Icon(Icons.people_outline, size: 42, color: AppColors.primary),
        const SizedBox(height: 12),
        Text(
          trf('لا توجد حسابات كبار سن مرتبطة بعد', 'No linked elders yet'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          trf(
            'اطلب رمز الربط من كبير السن، ثم راجع الحساب قبل تأكيد الربط.',
            'Ask the elder for their link code, then review the account before linking.',
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => context.push(Routes.caregiverLinkElder),
          icon: const Icon(Icons.person_add_alt_1),
          label: Text(trf('ربط كبير سن', 'Link an elder')),
        ),
      ],
    ),
  );
}

class CareEmpty extends StatelessWidget {
  const CareEmpty({
    super.key,
    required this.message,
    this.icon = Icons.info_outline,
  });
  final String message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => AppCard(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        children: [
          Icon(icon, size: 32, color: AppColors.primary),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

Future<bool> careAction(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  try {
    await action();
    if (context.mounted && success != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(success)));
    }
    return true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            trf(
              'تعذّر حفظ التغيير. تأكد من الاتصال وحاول مرة أخرى.',
              'Could not save this change. Check your connection and try again.',
            ),
          ),
        ),
      );
    }
    return false;
  }
}

String careDate(DateTime value) {
  final local = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
}

String careNumber(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toStringAsFixed(1);

String readingTitle(CareReadingType type) => switch (type) {
  CareReadingType.bloodPressure => trf('ضغط الدم', 'Blood pressure'),
  CareReadingType.heartRate => trf('نبض القلب', 'Heart rate'),
  CareReadingType.bloodSugar => trf('سكر الدم', 'Blood sugar'),
  CareReadingType.weight => trf('الوزن', 'Weight'),
  CareReadingType.steps => trf('الخطوات', 'Steps'),
  CareReadingType.sleep => trf('النوم', 'Sleep'),
};

String readingValue(CareReading reading) =>
    '${careNumber(reading.value)}${reading.secondaryValue == null ? '' : '/${careNumber(reading.secondaryValue!)}'} ${reading.unit}';

class RecordedReadingTile extends StatelessWidget {
  const RecordedReadingTile({super.key, required this.reading});
  final CareReading reading;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.monitor_heart_outlined, color: AppColors.primary),
    title: Text(readingTitle(reading.type)),
    subtitle: Text(
      '${careDate(reading.measuredAt)} · ${trf('إدخال يدوي', 'Manual entry')}${reading.notes.isEmpty ? '' : '\n${reading.notes}'}',
    ),
    trailing: Text(
      readingValue(reading),
      style: const TextStyle(fontWeight: FontWeight.w700),
    ),
  );
}

Future<void> editOwnProfile(BuildContext context, CareController care) async {
  final auth = AuthScope.of(context);
  final accountId = care.selfId;
  if (accountId == null || auth.profile?.id != accountId) return;
  final saved = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        _OwnProfileEditor(care: care, auth: auth, accountId: accountId),
  );
  if (saved == true && context.mounted && care.selfId == accountId) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(trf('تم حفظ البيانات', 'Details saved'))),
    );
  }
}

class _OwnProfileEditor extends StatefulWidget {
  const _OwnProfileEditor({
    required this.care,
    required this.auth,
    required this.accountId,
  });
  final CareController care;
  final AuthController auth;
  final String accountId;
  @override
  State<_OwnProfileEditor> createState() => _OwnProfileEditorState();
}

class _OwnProfileEditorState extends State<_OwnProfileEditor> {
  late final _name = TextEditingController(
    text: widget.care.profile?.fullName ?? '',
  );
  late final _phone = TextEditingController(
    text: widget.care.snapshot.ownPhone,
  );
  final _form = GlobalKey<FormState>();
  bool _saving = false;
  String? _error;

  bool get _sameAccount =>
      widget.care.selfId == widget.accountId &&
      widget.auth.profile?.id == widget.accountId;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    if (!_sameAccount) {
      Navigator.pop(context, false);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.care.saveOwnProfile(_name.text.trim(), _phone.text.trim());
      if (!_sameAccount) {
        if (mounted) Navigator.pop(context, false);
        return;
      }
      await widget.auth.refreshProfile();
      if (mounted) Navigator.pop(context, _sameAccount);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = trf(
            'تعذّر حفظ البيانات. حاول مرة أخرى.',
            'Could not save your details. Try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: Text(trf('تعديل بياناتي', 'Edit my details')),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                enabled: !_saving,
                maxLength: 120,
                decoration: InputDecoration(
                  labelText: trf('الاسم الكامل', 'Full name'),
                ),
                validator: (v) => (v?.trim().isEmpty ?? true)
                    ? trf('الاسم مطلوب', 'Name is required')
                    : null,
              ),
              TextFormField(
                controller: _phone,
                enabled: !_saving,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: trf('الهاتف (اختياري)', 'Phone (optional)'),
                ),
                validator: (v) =>
                    v != null &&
                        v.trim().isNotEmpty &&
                        !RegExp(r'^\+?[0-9 ()-]{5,25}$').hasMatch(v.trim())
                    ? trf('اكتب رقم هاتف صحيحًا', 'Enter a valid phone number')
                    : null,
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (_saving) const LinearProgressIndicator(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: Text(trf('إلغاء', 'Cancel')),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(trf('حفظ', 'Save')),
        ),
      ],
    ),
  );
}
