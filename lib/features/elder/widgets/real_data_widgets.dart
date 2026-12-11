import 'package:flutter/material.dart';

import '../../../core/l10n/translations.dart';
import '../../../core/theme/app_colors.dart';
import 'elder_widgets.dart';

class ElderContentPage extends StatelessWidget {
  const ElderContentPage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.bottomIndex,
    this.loading = false,
    this.error,
    this.onRefresh,
    this.back = true,
  });
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final int? bottomIndex;
  final bool loading;
  final String? error;
  final Future<void> Function()? onRefresh;
  final bool back;
  @override
  Widget build(BuildContext context) {
    final content = ListView(
      padding: const EdgeInsets.all(20),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        if (back)
          ElderTopBar(title: title, subtitle: subtitle)
        else ...[
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          if (subtitle != null) Text(subtitle!),
        ],
        const SizedBox(height: 20),
        if (loading) const LinearProgressIndicator(),
        if (error != null) ...[
          Text(error!, style: const TextStyle(color: AppColors.danger)),
          if (onRefresh != null)
            TextButton(
              onPressed: onRefresh,
              child: Text(trf('إعادة المحاولة', 'Retry')),
            ),
          const SizedBox(height: 12),
        ],
        for (final child in children) ...[child, const SizedBox(height: 12)],
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: onRefresh == null
            ? content
            : RefreshIndicator(onRefresh: onRefresh!, child: content),
      ),
      bottomNavigationBar: bottomIndex == null
          ? null
          : ElderBottomNav(current: bottomIndex!),
    );
  }
}

class ElderEmpty extends StatelessWidget {
  const ElderEmpty(this.message, {super.key, this.icon = Icons.inbox_outlined});
  final String message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => ElderCard(
    child: Column(
      children: [
        Icon(icon, size: 42, color: AppColors.primary),
        const SizedBox(height: 12),
        Text(message, textAlign: TextAlign.center),
      ],
    ),
  );
}

Future<bool> runElderAction(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    if (context.mounted && success != null) {
      messenger.showSnackBar(SnackBar(content: Text(success)));
    }
    return true;
  } catch (error) {
    final message = error is StateError || error is ArgumentError
        ? error.toString().replaceFirst(RegExp(r'^[^:]+: '), '')
        : trf(
            'تعذّر إتمام الطلب. راجع الاتصال وحاول مرة أخرى.',
            'Could not complete the request. Check your connection and try again.',
          );
    if (context.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
    return false;
  }
}

Future<bool> confirmElderAction(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(trf('إلغاء', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(trf('تأكيد', 'Confirm')),
          ),
        ],
      ),
    ) ??
    false;
String elderDateTime(DateTime date) {
  final d = date.toLocal();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

InputDecoration elderInput(String label) => InputDecoration(
  labelText: label,
  filled: true,
  fillColor: AppColors.surface,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
);

class ElderField {
  const ElderField(
    this.key,
    this.label, {
    this.initial = '',
    this.required = false,
    this.lines = 1,
    this.keyboardType,
    this.validate,
  });
  final String key, label, initial;
  final bool required;
  final int lines;
  final TextInputType? keyboardType;
  final String? Function(String)? validate;
}

Future<bool> showElderEditor(
  BuildContext context, {
  required String title,
  required List<ElderField> fields,
  required Future<void> Function(Map<String, String>) onSave,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _ElderEditor(title: title, fields: fields, onSave: onSave),
    ) ??
    false;

class _ElderEditor extends StatefulWidget {
  const _ElderEditor({
    required this.title,
    required this.fields,
    required this.onSave,
  });
  final String title;
  final List<ElderField> fields;
  final Future<void> Function(Map<String, String>) onSave;
  @override
  State<_ElderEditor> createState() => _ElderEditorState();
}

class _ElderEditorState extends State<_ElderEditor> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers;
  bool _saving = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _controllers = {
      for (final field in widget.fields)
        field.key: TextEditingController(text: field.initial),
    };
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave({
        for (final field in widget.fields)
          field.key: _controllers[field.key]!.text.trim(),
      });
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error is ArgumentError
              ? error.message?.toString() ??
                    trf('البيانات غير صحيحة', 'Invalid details')
              : trf(
                  'تعذّر الحفظ. حاول مرة أخرى.',
                  'Could not save. Please try again.',
                );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final field in widget.fields)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: TextFormField(
                      controller: _controllers[field.key],
                      enabled: !_saving,
                      decoration: elderInput(field.label),
                      maxLines: field.lines,
                      keyboardType: field.keyboardType,
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (field.required && text.isEmpty) {
                          return trf(
                            'هذا الحقل مطلوب',
                            'This field is required',
                          );
                        }
                        return field.validate?.call(text);
                      },
                    ),
                  ),
                if (_error != null)
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
              ],
            ),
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
          child: Text(
            _saving ? trf('جارٍ الحفظ...', 'Saving...') : trf('حفظ', 'Save'),
          ),
        ),
      ],
    ),
  );
}
