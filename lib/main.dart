import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';

import 'core/auth/auth_controller.dart';
import 'core/auth/auth_scope.dart';
import 'core/auth/supabase_account_backend.dart';
import 'core/auth/supabase_config.dart';
import 'core/care/care_controller.dart';
import 'core/care/care_scope.dart';
import 'core/care/supabase_care_repository.dart';
import 'core/l10n/app_font_scale.dart';
import 'core/l10n/app_locale.dart';
import 'core/l10n/app_settings.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettings.load();
  try {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
    final auth = AuthController(
      SupabaseAccountBackend(Supabase.instance.client),
    );
    unawaited(auth.initialize());
    final care = CareController(
      SupabaseCareRepository(Supabase.instance.client),
    );
    runApp(ElderCareApp(auth: auth, care: care));
  } catch (_) {
    runApp(const _StartupErrorApp());
  }
}

class ElderCareApp extends StatefulWidget {
  const ElderCareApp({super.key, required this.auth, required this.care});
  final AuthController auth;
  final CareController care;

  @override
  State<ElderCareApp> createState() => _ElderCareAppState();
}

class _ElderCareAppState extends State<ElderCareApp>
    with WidgetsBindingObserver {
  late final GoRouter _router;
  Timer? _poll;
  @override
  void initState() {
    super.initState();
    _router = createAppRouter(widget.auth);
    WidgetsBinding.instance.addObserver(this);
    widget.auth.addListener(_bindAccount);
    _bindAccount();
    _startPolling();
    AppLocale.notifier.addListener(_onLocaleChanged);
    AppFontScale.notifier.addListener(_onFontScaleChanged);
  }

  @override
  void dispose() {
    _poll?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    widget.auth.removeListener(_bindAccount);
    _router.dispose();
    widget.care.dispose();
    widget.auth.dispose();
    AppLocale.notifier.removeListener(_onLocaleChanged);
    AppFontScale.notifier.removeListener(_onFontScaleChanged);
    super.dispose();
  }

  void _bindAccount() {
    widget.care.bindAccount(widget.auth.profile);
    unawaited(widget.care.refresh());
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!widget.care.loading) unawaited(widget.care.refresh());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.care.refresh());
      _startPolling();
    } else {
      _poll?.cancel();
    }
  }

  void _onFontScaleChanged() => setState(() {});

  void _onLocaleChanged() {
    setState(() {});
    // النصوص مكتوبة جوه build بتاع الشاشات، فبنعيد بناء كل الشاشات بعد تغيير اللغة.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      void rebuild(Element el) {
        el.markNeedsBuild();
        el.visitChildren(rebuild);
      }

      (context as Element).visitChildren(rebuild);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      controller: widget.auth,
      child: CareScope(
        controller: widget.care,
        child: MaterialApp.router(
          title: 'ElderCare',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          routerConfig: _router,
          // عربي RTL افتراضيًا، والإنجليزي LTR بيتقلب تلقائيًا
          // حجم الخط (صغير/متوسط/كبير) فوق إعداد خط النظام، بحد أقصى 1.4 عشان الشاشات متتكسرش
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            final scale = (mq.textScaler.scale(1) * AppFontScale.factor)
                .clamp(0.85, 1.4)
                .toDouble();
            return MediaQuery(
              data: mq.copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            );
          },
          locale: AppLocale.notifier.value,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
        ),
      ),
    );
  }
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp();
  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            AppLocale.isEn
                ? 'Could not start Elder Care. Check your connection and reopen the app.'
                : 'تعذّر تشغيل Elder Care. تأكد من الإنترنت ثم افتح التطبيق مرة أخرى.',
          ),
        ),
      ),
    ),
  );
}
