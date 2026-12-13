import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'editor.dart';
import 'projects.dart';
import 'strings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = SharedPreferencesAsync();
  String? saved;
  try {
    saved = await preferences.getString('hisabdar.language');
  } on Exception {
    // Keep the French default when preferences are unavailable.
  }
  runApp(
    HisabDar(
      initialLocale: locales
          .where((locale) => locale.languageCode == saved)
          .firstOrNull,
      saveLocale: (locale) =>
          preferences.setString('hisabdar.language', locale.languageCode),
    ),
  );
}

class HisabDar extends StatefulWidget {
  const HisabDar({super.key, this.api, this.initialLocale, this.saveLocale});

  final ConstructionApi? api;
  final Locale? initialLocale;
  final Future<void> Function(Locale)? saveLocale;

  @override
  State<HisabDar> createState() => _HisabDarState();
}

class _HisabDarState extends State<HisabDar> {
  final _navigator = GlobalKey<NavigatorState>();
  late final _api = widget.api ?? ConstructionApi();
  late Locale _locale = widget.initialLocale ?? const Locale('fr');
  bool _signedIn = false;
  bool _canProvision = false;
  bool _expired = false;

  Future<void> _language(Locale locale) async {
    setState(() => _locale = locale);
    try {
      await widget.saveLocale?.call(locale);
    } on Exception {
      // The selected language remains active for this run.
    }
  }

  void _signOut({bool expired = false}) {
    _api.logout();
    _navigator.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _signedIn = false;
      _canProvision = false;
      _expired = expired;
    });
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Al-Konnache',
    debugShowCheckedModeBanner: false,
    navigatorKey: _navigator,
    locale: _locale,
    supportedLocales: locales,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      fontFamily: 'KonnacheSans',
      fontFamilyFallback: const ['KonnacheArabic'],
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff245898),
        primary: const Color(0xff204e86),
      ),
      scaffoldBackgroundColor: const Color(0xfffbfcfe),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xfffbfcfe),
        foregroundColor: Color(0xff183353),
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'KonnacheSans',
          fontFamilyFallback: ['KonnacheArabic'],
          color: Color(0xff183353),
          fontSize: 19,
          fontWeight: FontWeight.w500,
          height: 1.35,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xffd3dfed)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w500),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
    home: _signedIn
        ? ProjectsPage(
            api: _api,
            canProvision: _canProvision,
            expire: () => _signOut(expired: true),
            signOut: _signOut,
            language: _language,
          )
        : _Login(
            api: _api,
            expired: _expired,
            language: _language,
            signedIn: (canProvision) => setState(() {
              _canProvision = canProvision;
              _signedIn = true;
            }),
          ),
  );
}

class _Login extends StatefulWidget {
  const _Login({
    required this.api,
    required this.expired,
    required this.language,
    required this.signedIn,
  });

  final ConstructionApi api;
  final bool expired;
  final ValueChanged<Locale> language;
  final ValueChanged<bool> signedIn;

  @override
  State<_Login> createState() => _LoginState();
}

class _LoginState extends State<_Login> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final canProvision = await widget.api.login(
        _username.text.trim(),
        _password.text,
      );
      if (mounted) widget.signedIn(canProvision);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = errorKey(error, login: true);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error ?? (widget.expired && !_busy ? 'expired' : null);
    return Scaffold(
      appBar: AppBar(actions: [LanguageMenu(widget.language)]),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: AutofillGroup(
              child: Form(
                key: _form,
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(24),
                  children: [
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Image.asset(
                          'assets/branding/login-mark.png',
                          width: 128,
                          height: 128,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Al-Konnache',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _username,
                      enabled: !_busy,
                      autofillHints: const [AutofillHints.username],
                      decoration: InputDecoration(
                        labelText: context.t('loginName'),
                      ),
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      validator: (value) =>
                          value!.trim().isEmpty ? context.t('required') : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _password,
                      enabled: !_busy,
                      autofillHints: const [AutofillHints.password],
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: context.t('password'),
                      ),
                      validator: (value) =>
                          value!.isEmpty ? context.t('required') : null,
                      onFieldSubmitted: (_) => _login(),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        context.t(error),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _busy ? null : _login,
                      child: _busy
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(context.t('login')),
                    ),
                    TextButton(
                      onPressed: () => launchUrl(
                        Uri.parse('https://api.markt.ma/api/public/hisabdar/privacy'),
                        mode: LaunchMode.externalApplication,
                      ),
                      child: Text(context.t('privacyPolicy')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
