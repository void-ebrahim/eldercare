import 'package:flutter/material.dart';

import '../../../core/care/care_models.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/platform/device_actions.dart';
import '../widgets/elder_widgets.dart';
import '../widgets/real_data_widgets.dart';

class QuickCallScreen extends StatelessWidget {
  const QuickCallScreen({super.key});
  Future<void> _edit(BuildContext context, [CareContact? contact]) async {
    final care = CareScope.of(context);
    await showElderEditor(
      context,
      title: trf('جهة اتصال', 'Contact'),
      fields: [
        ElderField(
          'name',
          trf('الاسم', 'Name'),
          initial: contact?.name ?? '',
          required: true,
        ),
        ElderField(
          'phone',
          trf('رقم الهاتف', 'Phone number'),
          initial: contact?.phone ?? '',
          required: true,
          keyboardType: TextInputType.phone,
          validate: (v) => RegExp(r'^\+?[\d\s()\-]{5,25}$').hasMatch(v)
              ? null
              : trf('أدخل رقم هاتف صحيحًا', 'Enter a valid phone number'),
        ),
        ElderField(
          'relation',
          trf('صلة القرابة أو الوصف', 'Relationship or description'),
          initial: contact?.relationship ?? '',
        ),
      ],
      onSave: (v) => care.saveContact(
        CareContact(
          id: contact?.id ?? '',
          name: v['name']!,
          phone: v['phone']!,
          relationship: v['relation']!,
          priority: contact?.priority ?? care.snapshot.contacts.length,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    final contacts = [...care.snapshot.contacts]
      ..sort((a, b) => a.priority.compareTo(b.priority));
    return ElderContentPage(
      title: trf('اتصال سريع', 'Quick call'),
      bottomIndex: 1,
      loading: care.loading,
      error: care.error,
      onRefresh: care.refresh,
      children: [
        ElderActionButton(
          label: trf('إضافة جهة اتصال', 'Add contact'),
          icon: Icons.add,
          onPressed: () => _edit(context),
        ),
        if (contacts.isEmpty)
          ElderEmpty(
            trf(
              'أضف أرقام الأشخاص الذين تريد الاتصال بهم بسرعة.',
              'Add the people you want to call quickly.',
            ),
          ),
        for (final contact in contacts)
          ElderCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  contact.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(contact.relationship),
                Text(contact.phone, textDirection: TextDirection.ltr),
                Wrap(
                  spacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => runElderAction(
                        context,
                        () => DeviceActions.dial(contact.phone),
                      ),
                      icon: const Icon(Icons.call),
                      label: Text(trf('اتصال', 'Call')),
                    ),
                    TextButton(
                      onPressed: () => _edit(context, contact),
                      child: Text(trf('تعديل', 'Edit')),
                    ),
                    IconButton(
                      tooltip: trf('حذف', 'Delete'),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (await confirmElderAction(
                              context,
                              trf('حذف جهة الاتصال', 'Delete contact'),
                              contact.name,
                            ) &&
                            context.mounted) {
                          await runElderAction(
                            context,
                            () => care.deleteContact(contact.id),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        Text(
          trf(
            'يفتح زر الاتصال تطبيق الهاتف؛ تبدأ المكالمة بعد تأكيدك فيه.',
            'Call opens the phone app; you confirm the call there.',
          ),
        ),
      ],
    );
  }
}
