import 'package:flutter/material.dart';

import '../../../core/care/care_clock.dart';
import '../../../core/care/care_controller.dart';
import '../../../core/care/care_models.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/care/caregiver_assistant.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/models/enums.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../widgets/care_data_widgets.dart';

/// Read-only answers from the current account's authorized care snapshot.
/// Conversations are intentionally ephemeral and never saved to a service.
class CaregiverAssistantScreen extends StatefulWidget {
  const CaregiverAssistantScreen({super.key});

  @override
  State<CaregiverAssistantScreen> createState() =>
      _CaregiverAssistantScreenState();
}

class _CaregiverAssistantScreenState extends State<CaregiverAssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _assistant = const CaregiverAssistant();
  final _turns = <_AssistantTurn>[];
  CareController? _care;
  String? _conversationScope;
  bool _selectingElder = false;

  @override
  void initState() {
    super.initState();
    AppLocale.notifier.addListener(_onLocaleChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final care = CareScope.of(context);
    if (!identical(_care, care)) {
      _care?.removeListener(_onCareChanged);
      _clearConversation();
      _care = care;
      care.addListener(_onCareChanged);
    }
    _clearIfScopeChanged();
  }

  bool _clearIfScopeChanged() {
    final care = _care;
    final person = care?.selectedPerson;
    final scope =
        care?.profile?.role == UserRole.caregiver &&
            care?.error == null &&
            person != null
        ? '${care!.selfId}:${person.id}:${person.linkId}'
        : null;
    if (scope == _conversationScope) return false;
    _conversationScope = scope;
    _clearConversation();
    return true;
  }

  void _clearConversation() {
    _turns.clear();
    _input.clear();
  }

  void _onCareChanged() {
    // Listen to every transition, including logout/login to the same account
    // before the next frame. A widget key alone would miss that transition.
    if (_clearIfScopeChanged() && mounted) setState(() {});
  }

  void _onLocaleChanged() {
    if (mounted) setState(_clearConversation);
  }

  @override
  void dispose() {
    _care?.removeListener(_onCareChanged);
    AppLocale.notifier.removeListener(_onLocaleChanged);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String question, {CareAssistantTopic? topic}) async {
    final care = _care;
    final person = care?.selectedPerson;
    final text = question.trim();
    if (text.isEmpty ||
        text.length > 500 ||
        _selectingElder ||
        care == null ||
        care.loading ||
        care.error != null ||
        person == null ||
        care.profile?.role != UserRole.caregiver) {
      return;
    }
    _clearIfScopeChanged();
    final account = care.profile;
    final english = AppLocale.isEn;
    final linkedElders = care.snapshot.peers
        .where((person) => person.role == UserRole.elder)
        .toList();
    final normalizedQuestion = ' ${_normalizeName(text)} ';
    final mentioned = linkedElders.where((candidate) {
      final name = _normalizeName(candidate.fullName);
      if (name.isEmpty) return false;
      if (normalizedQuestion.contains(' $name ')) return true;
      return name.split(' ').any((part) {
        if (part.length < 2 || !normalizedQuestion.contains(' $part ')) {
          return false;
        }
        final owners = linkedElders.where(
          (other) => _normalizeName(other.fullName).split(' ').contains(part),
        );
        return owners.length == 1 && owners.single.id == candidate.id;
      });
    }).toList();
    if (mentioned.length > 1) {
      _appendReply(
        text,
        CareAssistantReply(
          text: trf(
            'السؤال يذكر أسماء أكثر من مسن مرتبط. اختار الشخص المقصود من القائمة أعلاه ثم أعد السؤال.',
            'The question mentions more than one linked elder. Choose the intended person above, then ask again.',
          ),
          topic: CareAssistantTopic.help,
        ),
        person,
      );
      return;
    }
    final target = mentioned.isEmpty ? person : mentioned.single;
    if (target.id != person.id && !await _selectElder(target)) return;
    if (!mounted) return;
    final current = care.selectedPerson;
    if (!identical(_care, care) ||
        !identical(care.profile, account) ||
        care.profile?.role != UserRole.caregiver ||
        AppLocale.isEn != english ||
        care.loading ||
        care.error != null ||
        current == null ||
        current.id != target.id ||
        current.linkId != target.linkId) {
      return;
    }
    final reply = _assistant.answer(
      question: text,
      topic: topic,
      elder: current,
      snapshot: care.snapshot,
      today: CareClock.today(),
      english: english,
    );
    _appendReply(text, reply, current);
  }

  Future<bool> _selectElder(CarePerson target) async {
    final care = _care;
    if (care == null || care.loading || _selectingElder) return false;
    final account = care.profile;
    final english = AppLocale.isEn;
    bool stillCurrent() =>
        mounted &&
        identical(_care, care) &&
        identical(care.profile, account) &&
        care.profile?.role == UserRole.caregiver &&
        AppLocale.isEn == english;
    setState(() => _selectingElder = true);
    try {
      await care.selectElder(target.id);
      return stillCurrent() &&
          !care.loading &&
          care.error == null &&
          care.selectedPerson?.id == target.id &&
          care.selectedPerson?.linkId == target.linkId;
    } catch (_) {
      if (mounted && stillCurrent()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              trf(
                'تعذّر تحميل بيانات هذا المسن. حدّث السجلات وحاول مرة أخرى.',
                'Could not load this elder’s records. Refresh and try again.',
              ),
            ),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _selectingElder = false);
    }
  }

  void _appendReply(String text, CareAssistantReply reply, CarePerson person) {
    setState(() {
      // Bound the in-memory history without storing sensitive conversations.
      if (_turns.length == 20) _turns.removeAt(0);
      _turns.add(
        _AssistantTurn(
          question: text,
          reply: reply,
          elderName: person.fullName,
          answeredAt: DateTime.now(),
        ),
      );
      _input.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    final elders = care.snapshot.peers
        .where((person) => person.role == UserRole.elder)
        .toList();
    final canType =
        care.profile?.role == UserRole.caregiver &&
        care.selectedPerson != null &&
        care.error == null;
    final ready = canType && !care.loading && !_selectingElder;
    return Scaffold(
      appBar: AppBar(
        title: Text(trf('مساعد مقدم الرعاية', 'Caregiver assistant')),
        actions: [
          IconButton(
            tooltip: trf('مسح المحادثة', 'Clear conversation'),
            onPressed: _turns.isEmpty || _selectingElder
                ? null
                : () => setState(_clearConversation),
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
          IconButton(
            tooltip: trf('تحديث السجلات', 'Refresh records'),
            onPressed: care.loading || _selectingElder ? null : care.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (care.loading || _selectingElder)
              const LinearProgressIndicator(),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                children: [
                  if (elders.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      key: ValueKey(
                        '${care.selectedElderId}:${elders.map((person) => person.id).join(',')}',
                      ),
                      initialValue:
                          elders.any(
                            (person) => person.id == care.selectedElderId,
                          )
                          ? care.selectedElderId
                          : null,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: trf('السجلات الخاصة بـ', 'Records for'),
                      ),
                      items: [
                        for (final person in elders)
                          DropdownMenuItem(
                            value: person.id,
                            child: Text(
                              person.fullName,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: care.loading || _selectingElder
                          ? null
                          : (id) {
                              if (id != null && id != care.selectedElderId) {
                                _selectElder(
                                  elders.firstWhere(
                                    (person) => person.id == id,
                                  ),
                                );
                              }
                            },
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (care.error != null)
                    CareEmpty(
                      message: trf(
                        'تعذّر تحميل السجلات. اضغط تحديث للمحاولة مجددًا.',
                        'Could not load records. Tap refresh to try again.',
                      ),
                    )
                  else if (elders.isEmpty && !care.loading)
                    const NoLinkedElder()
                  else if (care.selectedPerson == null)
                    CareEmpty(
                      message: care.loading
                          ? trf('جارٍ تحميل السجلات…', 'Loading records…')
                          : trf(
                              'اختر كبير السن لبدء المحادثة.',
                              'Choose an elder to start.',
                            ),
                    )
                  else ...[
                    const _AssistantIntroduction(),
                    const SizedBox(height: 12),
                    _Suggestions(
                      enabled: ready,
                      onSelected: (question, topic) =>
                          _send(question, topic: topic),
                    ),
                    const SizedBox(height: 16),
                    for (final turn in _turns) _TurnView(turn: turn),
                  ],
                ],
              ),
            ),
            if (care.selectedPerson != null)
              _Composer(
                controller: _input,
                enabled: ready,
                canType: canType && !_selectingElder,
                onSend: () => _send(_input.text),
              ),
          ],
        ),
      ),
    );
  }
}

class _AssistantIntroduction extends StatelessWidget {
  const _AssistantIntroduction();

  @override
  Widget build(BuildContext context) => AppCard(
    color: AppColors.primarySoft,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.forum_outlined, color: AppColors.primary),
        const SizedBox(height: 8),
        Text(
          trf('اسأل عن سجلات الرعاية', 'Ask about care records'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          trf(
            'ألخّص السجلات المحفوظة للحساب المختار. اكتب اسم مسن مرتبط للسؤال عنه، أو اختره من القائمة. لا أشخّص الحالة أو أغيّر العلاج. اختر سؤالًا أو اكتب بالعربية أو الإنجليزية.',
            'I summarize saved records for the selected elder. Mention a linked elder by name or choose them from the list. I do not diagnose or change treatment. Choose a question or type in Arabic or English.',
          ),
        ),
        const SizedBox(height: 6),
        Text(
          trf(
            'الردود تعكس السجلات وقت السؤال. حدّث السجلات ثم اسأل مجددًا للاطلاع على التغييرات. المحادثة لا تُحفظ بعد مغادرة الصفحة.',
            'Replies reflect records when asked. Refresh and ask again for changes. The conversation is discarded when you leave this page.',
          ),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}

String _normalizeName(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[\u064b-\u065f\u0670\u0640]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll(RegExp(r'[^a-z0-9\u0621-\u063a\u0641-\u064a\s]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.enabled, required this.onSelected});
  final bool enabled;
  final void Function(String question, CareAssistantTopic topic) onSelected;

  @override
  Widget build(BuildContext context) {
    final questions = <CareAssistantTopic, String>{
      CareAssistantTopic.summary: trf('ملخص اليوم', "Today's summary"),
      CareAssistantTopic.medications: trf('أدوية اليوم', "Today's medications"),
      CareAssistantTopic.unrecordedDoses: trf(
        'الجرعات غير المسجلة',
        'Unrecorded doses',
      ),
      CareAssistantTopic.readings: trf('آخر القياسات', 'Latest readings'),
      CareAssistantTopic.alerts: trf('التنبيهات المفتوحة', 'Open alerts'),
      CareAssistantTopic.location: trf('آخر موقع محفوظ', 'Last saved location'),
    };
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final entry in questions.entries)
          ActionChip(
            label: Text(entry.value),
            onPressed: enabled
                ? () => onSelected(entry.value, entry.key)
                : null,
          ),
      ],
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.enabled,
    required this.canType,
    required this.onSend,
  });
  final TextEditingController controller;
  final bool enabled;
  final bool canType;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            enabled: canType,
            minLines: 1,
            maxLines: MediaQuery.of(context).viewInsets.bottom > 0 ? 1 : 3,
            maxLength: 500,
            textInputAction: TextInputAction.send,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: trf('سؤالك عن السجلات', 'Your records question'),
            ),
            onSubmitted: (_) => onSend(),
          ),
        ),
        const SizedBox(width: 8),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (_, value, _) => IconButton.filled(
            tooltip: trf('إرسال', 'Send'),
            onPressed: enabled && value.text.trim().isNotEmpty ? onSend : null,
            icon: const Icon(Icons.send),
          ),
        ),
      ],
    ),
  );
}

class _AssistantTurn {
  const _AssistantTurn({
    required this.question,
    required this.reply,
    required this.elderName,
    required this.answeredAt,
  });
  final String question;
  final CareAssistantReply reply;
  final String elderName;
  final DateTime answeredAt;
}

class _TurnView extends StatelessWidget {
  const _TurnView({required this.turn});
  final _AssistantTurn turn;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: AppCard(
            color: AppColors.primarySoft,
            child: Text(turn.question),
          ),
        ),
        const SizedBox(height: 6),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${turn.elderName} · ${careDate(turn.answeredAt)}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 8),
              SelectableText(turn.reply.text),
            ],
          ),
        ),
      ],
    ),
  );
}
