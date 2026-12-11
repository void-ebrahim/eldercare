import 'package:flutter/material.dart';

import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/widgets/app_card.dart';
import '../widgets/care_data_widgets.dart';

class HealthScreen extends StatelessWidget {
  const HealthScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final readings = CareScope.of(context).snapshot.readings.toList()
      ..sort((a, b) => b.measuredAt.compareTo(a.measuredAt));
    return CareDataPage(
      title: trf('القياسات الصحية', 'Health readings'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            trf(
              'قياسات أدخلها كبير السن يدويًا. راجع وقت كل قياس.',
              'Readings entered manually by the elder. Check each recording time.',
            ),
          ),
          const SizedBox(height: 16),
          if (readings.isEmpty)
            CareEmpty(
              message: trf(
                'لا توجد قياسات مسجلة بعد',
                'No recorded readings yet',
              ),
            )
          else
            AppCard(
              child: Column(
                children: [
                  for (final reading in readings)
                    RecordedReadingTile(reading: reading),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
