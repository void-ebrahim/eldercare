import 'package:flutter/material.dart';

import '../../../core/care/care_models.dart';
import '../../../core/care/care_clock.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../widgets/elder_widgets.dart';
import '../widgets/real_data_widgets.dart';

class MedicationEditScreen extends StatefulWidget {
  const MedicationEditScreen({super.key, this.initial});
  final CareMedication? initial;
  @override
  State<MedicationEditScreen> createState() => _MedicationEditScreenState();
}

class _MedicationEditScreenState extends State<MedicationEditScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _dose, _instructions;
  late List<CareSchedule> _schedules;
  DateTime? _start, _end;
  bool _saving = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initial?.name ?? '');
    _dose = TextEditingController(text: widget.initial?.dosage ?? '');
    _instructions = TextEditingController(
      text: widget.initial?.instructions ?? '',
    );
    _schedules = [...?widget.initial?.schedules];
    _start = widget.initial?.startDate;
    _end = widget.initial?.endDate;
  }

  @override
  void dispose() {
    _name.dispose();
    _dose.dispose();
    _instructions.dispose();
    super.dispose();
  }

  Future<void> _time([int? index]) async {
    final old = index == null ? null : _schedules[index];
    final parts = old?.time.split(':');
    final value = await showTimePicker(
      context: context,
      initialTime: parts == null
          ? TimeOfDay.now()
          : TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
    );
    if (value == null || !mounted) return;
    final time =
        '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
    if (_schedules.asMap().entries.any(
      (e) => e.key != index && e.value.time == time,
    )) {
      setState(
        () => _error = trf(
          'هذا الموعد موجود بالفعل.',
          'This time already exists.',
        ),
      );
      return;
    }
    setState(() {
      final schedule = CareSchedule(
        id: old?.id ?? '',
        time: time,
        weekdays: old?.weekdays ?? const [1, 2, 3, 4, 5, 6, 7],
      );
      if (index == null) {
        _schedules.add(schedule);
      } else {
        _schedules[index] = schedule;
      }
      _error = null;
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_start != null && _end != null && _end!.isBefore(_start!)) {
      setState(
        () => _error = trf(
          'تاريخ النهاية يجب ألا يسبق البداية.',
          'End date cannot be before start date.',
        ),
      );
      return;
    }
    if (_schedules.isEmpty || _schedules.any((s) => s.weekdays.isEmpty)) {
      setState(
        () => _error = trf(
          'أضف موعدًا واختر يومًا واحدًا على الأقل لكل موعد.',
          'Add a time and choose at least one weekday for every time.',
        ),
      );
      return;
    }
    final care = CareScope.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await care.saveMedication(
        CareMedication(
          id: widget.initial?.id ?? '',
          name: _name.text.trim(),
          dosage: _dose.text.trim(),
          instructions: _instructions.text.trim(),
          schedules: _schedules,
          startDate: _start,
          endDate: _end,
          createdAt: widget.initial?.createdAt,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = trf(
            'تعذّر حفظ الدواء. حاول مرة أخرى.',
            'Could not save medication. Please try again.',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final days = [
      trf('الإثنين', 'Mon'),
      trf('الثلاثاء', 'Tue'),
      trf('الأربعاء', 'Wed'),
      trf('الخميس', 'Thu'),
      trf('الجمعة', 'Fri'),
      trf('السبت', 'Sat'),
      trf('الأحد', 'Sun'),
    ];
    return PopScope(
      canPop: !_saving,
      child: ElderContentPage(
        title: widget.initial == null
            ? trf('إضافة دواء', 'Add medication')
            : trf('تعديل دواء', 'Edit medication'),
        back: !_saving,
        loading: _saving,
        children: [
          Form(
            key: _form,
            child: Column(
              children: [
                TextFormField(
                  controller: _name,
                  enabled: !_saving,
                  decoration: elderInput(trf('اسم الدواء', 'Medication name')),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? trf('أدخل اسم الدواء', 'Enter the medication name')
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _dose,
                  enabled: !_saving,
                  decoration: elderInput(
                    trf('الجرعة كما وصفها الطبيب', 'Prescribed dosage'),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? trf('أدخل الجرعة', 'Enter the dosage')
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _instructions,
                  enabled: !_saving,
                  maxLines: 3,
                  decoration: elderInput(
                    trf('تعليمات اختيارية', 'Optional instructions'),
                  ),
                ),
              ],
            ),
          ),
          ElderCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(trf('تاريخ البداية', 'Start date')),
                  subtitle: Text(
                    _start == null
                        ? trf('يبدأ من تاريخ الحفظ', 'Starts on the save date')
                        : elderDateTime(_start!).split(' ').first,
                  ),
                  onTap: _saving
                      ? null
                      : () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _start ?? CareClock.today(),
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (date != null && mounted) {
                            setState(() => _start = date);
                          }
                        },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    trf('تاريخ النهاية (اختياري)', 'End date (optional)'),
                  ),
                  subtitle: Text(
                    _end == null
                        ? trf('بدون تاريخ نهاية', 'No end date')
                        : elderDateTime(_end!).split(' ').first,
                  ),
                  trailing: _end == null
                      ? null
                      : IconButton(
                          onPressed: _saving
                              ? null
                              : () => setState(() => _end = null),
                          icon: const Icon(Icons.clear),
                        ),
                  onTap: _saving
                      ? null
                      : () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _end ?? _start ?? CareClock.today(),
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (date != null && mounted) {
                            setState(() => _end = date);
                          }
                        },
                ),
              ],
            ),
          ),
          Text(trf('المواعيد والأيام', 'Times and weekdays')),
          for (final entry in _schedules.asMap().entries)
            ElderCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: _saving ? null : () => _time(entry.key),
                          child: Text(entry.value.time),
                        ),
                      ),
                      IconButton(
                        onPressed: _saving
                            ? null
                            : () => setState(
                                () => _schedules.removeAt(entry.key),
                              ),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 5,
                    children: [
                      for (var d = 1; d <= 7; d++)
                        FilterChip(
                          label: Text(days[d - 1]),
                          selected: entry.value.weekdays.contains(d),
                          onSelected: _saving
                              ? null
                              : (selected) => setState(() {
                                  final values = [...entry.value.weekdays];
                                  if (selected) {
                                    values.add(d);
                                  } else {
                                    values.remove(d);
                                  }
                                  _schedules[entry.key] = CareSchedule(
                                    id: entry.value.id,
                                    time: entry.value.time,
                                    weekdays: values..sort(),
                                  );
                                }),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ElderActionButton(
            label: trf('إضافة موعد', 'Add time'),
            icon: Icons.add,
            outlined: true,
            onPressed: _saving ? null : () => _time(),
          ),
          if (_error != null) Text(_error!),
          Text(
            trf(
              'مواعيد الأدوية وأيام الجرعات بتوقيت القاهرة. تنبيهات الهاتف المجدولة غير مفعلة حاليًا.',
              'Medication times and dose days use Cairo time. Scheduled phone notifications are not enabled yet.',
            ),
          ),
          ElderActionButton(
            label: _saving
                ? trf('جارٍ الحفظ...', 'Saving...')
                : trf('حفظ', 'Save'),
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }
}
