import 'package:flutter/material.dart';

import '../../../core/care/care_scope.dart';
import '../../../core/care/care_models.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/models/enums.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../caregiver_assistant.dart';
import '../widgets/care_data_widgets.dart';

class CaregiverAssistantScreen extends StatelessWidget {
  const CaregiverAssistantScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(trf('مساعد مقدم الرعاية', 'Caregiver assistant')),
    ),
    body: CareDataPage(
      title: trf('اسأل عن بيانات الرعاية', 'Ask about care records'),
      requireElder: false,
      child: const _AssistantChat(),
    ),
  );
}

class _AssistantChat extends StatefulWidget {
  const _AssistantChat();

  @override
  State<_AssistantChat> createState() => _AssistantChatState();
}

class _AssistantChatState extends State<_AssistantChat> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<_ChatMessage> _messages = [];
  String? _elderId;
  bool _thinking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final person = CareScope.of(context).selectedPerson;
    if (_elderId == person?.id) return;
    _elderId = person?.id;
    _messages
      ..clear()
      ..addAll(
        person == null
            ? const []
            : [
                _ChatMessage.assistant(
                  trf(
                    'أهلًا، أنا مساعد الرعاية لـ${person.fullName}. أقدر ألخّص جرعات اليوم وآخر القياسات والتنبيهات وآخر موقع محفوظ من السجلات المتاحة. لا أقدّم تشخيصًا ولا أغيّر أي بيانات.',
                    'Hello, I’m the caregiver assistant for ${person.fullName}. I can summarize today’s doses, latest readings, alerts, and last saved location from available records. I do not diagnose or change data.',
                  ),
                ),
              ],
      );
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _ask(String question) {
    final clean = question.trim();
    if (clean.isEmpty || _thinking) return;
    final care = CareScope.of(context);
    final elder = care.selectedPerson;
    if (elder == null || elder.id != _elderId || care.loading) return;
    final normalized = CaregiverAssistant.normalizeQuestion(clean);
    final linkedElders = care.snapshot.peers
        .where((person) => person.role == UserRole.elder)
        .toList();
    final normalizedQuestion = ' $normalized ';
    final mentioned = linkedElders.where((person) {
      final name = CaregiverAssistant.normalizeQuestion(person.fullName);
      if (name.isEmpty) return false;
      if (normalizedQuestion.contains(' $name ')) return true;
      final uniqueNameParts = name.split(' ').where((part) {
        if (part.length < 2 || !normalizedQuestion.contains(' $part ')) {
          return false;
        }
        final owners = linkedElders.where(
          (candidate) =>
              CaregiverAssistant.normalizeQuestion(candidate.fullName)
                  .split(' ')
                  .contains(part),
        );
        return owners.length == 1 && owners.first.id == person.id;
      });
      return uniqueNameParts.isNotEmpty;
    }).toList();
    if (mentioned.length > 1) {
      setState(() {
        _messages
          ..add(_ChatMessage.user(clean))
          ..add(
            _ChatMessage.assistant(
              trf(
                'السؤال يذكر أسماء أكثر من مسن مرتبط. اختار الشخص المقصود من القائمة أعلاه ثم أعد السؤال.',
                'The question mentions more than one linked elder. Choose the intended person above, then ask again.',
              ),
            ),
          );
        _input.clear();
      });
      return;
    }
    final target = mentioned.isEmpty ? elder : mentioned.single;
    if (target.id == elder.id) {
      _appendAnswer(clean, elder, care.snapshot);
      return;
    }
    final caregiverId = care.selfId;
    setState(() => _thinking = true);
    _input.clear();
    () async {
      try {
        await care.selectElder(target.id);
        if (!mounted || care.selfId != caregiverId) return;
        if (care.selectedPerson?.id != target.id || care.error != null) {
          setState(() {
            _messages.add(
              _ChatMessage.assistant(
                trf(
                  'تعذّر تحميل بيانات ${target.fullName} من الرابط الحالي. حدّث الصفحة وحاول مرة أخرى.',
                  'Could not load ${target.fullName} from the current link. Refresh and try again.',
                ),
              ),
            );
          });
          return;
        }
        _appendAnswer(clean, target, care.snapshot);
      } catch (_) {
        if (mounted && care.selfId == caregiverId) {
          setState(() {
            _messages.add(
              _ChatMessage.assistant(
                trf(
                  'تعذّر تحميل بيانات هذا المسن. تأكد من الاتصال وحاول مرة أخرى.',
                  'Could not load this elder’s records. Check the connection and try again.',
                ),
              ),
            );
          });
        }
      } finally {
        if (mounted) setState(() => _thinking = false);
      }
    }();
  }

  void _appendAnswer(String question, CarePerson elder, CareSnapshot snapshot) {
    final reply = CaregiverAssistant.answer(
      question: question,
      elder: elder,
      snapshot: snapshot,
    );
    setState(() {
      _messages
        ..add(_ChatMessage.user(question))
        ..add(_ChatMessage.assistant(reply));
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    final elder = care.selectedPerson;
    final elders = care.snapshot.peers
        .where((person) => person.role == UserRole.elder)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          trf(
            'اسأل عن البيانات المسجلة لكبير السن المحدد. المساعد للعرض والتلخيص فقط.',
            'Ask about saved records for the selected elder. The assistant only summarizes and displays information.',
          ),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        if (elder == null)
          if (care.loading)
            CareEmpty(
              message: trf(
                'جار تحميل الحسابات المرتبطة...',
                'Loading linked elders…',
              ),
            )
          else if (care.error != null)
            CareEmpty(
              message: trf(
                'تعذّر تحميل الحسابات المرتبطة. حدّث الصفحة وحاول مرة أخرى.',
                'Could not load linked elders. Refresh and try again.',
              ),
            )
          else if (elders.isEmpty)
            const NoLinkedElder()
          else
            CareEmpty(
              message: trf(
                'اختر حساب كبير السن لبدء المحادثة.',
                'Select an elder to start the conversation.',
              ),
            )
        else ...[
          DropdownButtonFormField<String>(
            key: ValueKey(
              '${elder.id}:${elders.map((person) => person.id).join(',')}',
            ),
            initialValue: elders.any((person) => person.id == elder.id)
                ? elder.id
                : null,
            decoration: InputDecoration(
              labelText: trf(
                'عن أي مسن تسأل؟',
                'Which elder are you asking about?',
              ),
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final person in elders)
                DropdownMenuItem(
                  value: person.id,
                  child: Text(person.fullName),
                ),
            ],
            onChanged: _thinking || care.loading
                ? null
                : (id) {
                    if (id == null || id == elder.id) return;
                    setState(() => _thinking = true);
                    care.selectElder(id).whenComplete(() {
                      if (mounted) setState(() => _thinking = false);
                    });
                  },
          ),
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.all(10),
            child: SizedBox(
              height: 360,
              child: Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      controller: _scroll,
                      reverse: true,
                      itemCount: _messages.length,
                      itemBuilder: (context, index) => _MessageBubble(
                        message: _messages[_messages.length - 1 - index],
                      ),
                    ),
                  ),
                  const Divider(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _input,
                          minLines: 1,
                          maxLines: 3,
                          maxLength: 300,
                          textInputAction: TextInputAction.send,
                          onSubmitted: _ask,
                          enabled: !_thinking && !care.loading,
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: trf('اكتب سؤالك هنا', 'Ask a question'),
                            isDense: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: trf('إرسال', 'Send'),
                        onPressed: _thinking || care.loading
                            ? null
                            : () => _ask(_input.text),
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_thinking || care.loading)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: LinearProgressIndicator(),
            ),
          Text(
            trf('أسئلة مقترحة', 'Suggested questions'),
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final question in CaregiverAssistant.suggestedQuestions)
                ActionChip(
                  label: Text(trf(question.$1, question.$2)),
                  onPressed: () => _ask(trf(question.$1, question.$2)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline,
                size: 18,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  trf(
                    'الإجابات مبنية على السجلات المحفوظة فقط، ولا تُعد نصيحة طبية.',
                    'Answers use saved records only and are not medical advice.',
                  ),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ChatMessage {
  const _ChatMessage(this.text, this.isUser);
  const _ChatMessage.user(String text) : this(text, true);
  const _ChatMessage.assistant(String text) : this(text, false);

  final String text;
  final bool isUser;
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});
  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background = message.isUser
        ? AppColors.primarySoft
        : theme.colorScheme.surfaceContainerHighest;
    return Align(
      alignment: message.isUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 310),
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(message.text),
      ),
    );
  }
}
