import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/api/api_cache.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/api/server_address.dart';
import 'package:wachbuch_mobile/api/server_links.dart';
import 'package:wachbuch_mobile/api/server_trust.dart';
import 'package:wachbuch_mobile/auth/session_store.dart';
import 'package:wachbuch_mobile/demo/demo_api.dart';
import 'package:wachbuch_mobile/demo/demo_profiles.dart';
import 'package:wachbuch_mobile/screens/home_shell.dart';
import 'package:wachbuch_mobile/screens/login_screen.dart';
import 'package:wachbuch_mobile/screens/server_setup_screen.dart';
import 'package:wachbuch_mobile/services/crew_reminder_service.dart';
import 'package:wachbuch_mobile/services/mobile_push_service.dart';
import 'package:wachbuch_mobile/services/app_update_service.dart';
import 'package:wachbuch_mobile/services/update_service.dart';
import 'package:wachbuch_mobile/ui/app_update_card.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/theme/app_theme.dart';
import 'package:wachbuch_mobile/theme/font_license.dart';
import 'package:wachbuch_mobile/theme/solar_theme.dart';
import 'package:wachbuch_mobile/theme/high_contrast_theme.dart';
import 'package:wachbuch_mobile/widgets/update_dialog.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  
  // Initialize session store
  final store = SessionStore();
  
  // Initialize server links
  final links = AppLinksServerLinkSource();
  
  // Initialize theme controller
  final themeController = SolarThemeController.device();
  
  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  
  runApp(
    WachbuchApp(
      store: store,
      linkSource: links,
      themeController: themeController,
    ),
  );
}

enum _BootPhase { booting, setupServer, login, home }

/// Erzeugt die API einer Sitzung; in Tests ersetzbar.
typedef SessionApiFactory = WachbuchApi Function(
  String baseUrl, {
  String? token,
  UnauthorizedCallback? onUnauthorized,
});

class WachbuchApp extends StatefulWidget {
  const WachbuchApp({
    super.key,
    required this.store,
    this.linkSource = const NoopServerLinkSource(),
    this.themeController,
    this.reminderSchedulerFactory,
    this.pushTokenProviderFactory,
    this.appUpdateServiceFactory,
    this.apiFactory = createWachbuchApi,
  });

  final SessionStore store;
  final ServerLinkSource linkSource;
  final SolarThemeController? themeController;

  /// Für Tests ersetzbar; Standard sind lokale Plattform-Benachrichtigungen.
  final ReminderScheduler Function()? reminderSchedulerFactory;

  /// Für Tests ersetzbar; Standard ist der MethodChannel-Push-Provider.
  final PushTokenProvider Function()? pushTokenProviderFactory;

  /// Für Tests ersetzbar; Standard ist das Selbst-Update der Variante „direct“.
  final AppUpdateService Function()? appUpdateServiceFactory;

  /// Für Tests ersetzbar; Standard ist [createWachbuchApi].
  final SessionApiFactory apiFactory;

  @override
  State<WachbuchApp> createState() => _WachbuchAppState();
}

class _WachbuchAppState extends State<WachbuchApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  _BootPhase _phase = _BootPhase.booting;
  String? _serverUrl;
  WachbuchApi? _api;
  StreamSubscription<Uri>? _linkSubscription;
  ThemeMode _themeMode = ThemeMode.system;
  String? _sessionNotice;

  /// Lokalisierter Hinweis für die Anmeldeseite (hat Vorrang vor
  /// [_sessionNotice]); wird erst unterhalb von MaterialApp aufgelöst.
  String Function(AppLocalizations l)? _localizedNotice;
  bool _loggingOut = false;
  CrewReminderService? _reminders;
  MobilePushService? _pushService;
  PushTokenProvider? _pushProvider;
  StreamSubscription<String>? _pushTokenSub;
  StreamSubscription<String>? _pushUrlSub;
  bool _pushEnabled = true;
  Timer? _reminderTimer;
  late final AppUpdateService _appUpdate;
  static const _reminderInterval = Duration(minutes: 3);

  @override
  void initState() {
    super.initState();
    final themeController = widget.themeController;
    WidgetsBinding.instance.addObserver(this);
    if (themeController != null) {
      _themeMode = themeController.mode;
      themeController.addListener(_handleThemeChange);
      unawaited(themeController.refresh());
    }
    _appUpdate = widget.appUpdateServiceFactory?.call() ?? AppUpdateService();
    _bootstrap();
  }

  void _handleThemeChange() {
    if (!mounted) return;
    setState(() {
      _themeMode = widget.themeController?.mode ?? ThemeMode.system;
    });
  }

  /// Variante „direct“: neue Version von app.katschko.de anbieten.
  Future<void> _offerAppUpdate() async {
    final release = await _appUpdate.checkOnStart();
    if (release == null || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _navigatorKey.currentContext;
      if (!mounted || context == null) return;
      showDialog<void>(
        context: context,
        builder: (_) => AppUpdateDialog(service: _appUpdate, release: release),
      );
    });
  }

  Future<void> _checkForUpdates() async {
    final base = _serverUrl ?? '';
    final client = ServerTrust.clientFor(base);
    try {
      final updateService = UpdateService(baseUrl: base, client: client);
      final updateInfo = await updateService.checkForUpdates();
      
      if (updateInfo != null && updateInfo.hasUpdate) {
        // If this is a forced update, show blocking dialog
        if (updateInfo.forceUpdate) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              showDialog(
                context: _navigatorKey.currentContext!,
                barrierDismissible: false,
                builder: (context) => ForcedUpdateDialog(
                  updateInfo: updateInfo,
                  updateService: updateService,
                ),
              );
            }
          });
        } else {
          // For non-forced updates, show dialog after app loads
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              showDialog(
                context: _navigatorKey.currentContext!,
                builder: (context) => UpdateDialog(
                  updateInfo: updateInfo,
                  updateService: updateService,
                ),
              );
            }
          });
        }
      }
    } catch (e) {
      debugPrint('Failed to check for updates: $e');
    } finally {
      client.close();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final controller = widget.themeController;
      if (controller != null) unawaited(controller.refresh());
      _startReminders();
    } else if (state == AppLifecycleState.paused) {
      // Im Hintergrund erinnern die bereits geplanten lokalen Benachrichtigungen.
      _reminderTimer?.cancel();
      _reminderTimer = null;
    }
  }

  Future<void> _bootstrap() async {
    try {
      await ServerTrust.load();
    } catch (_) {
      // Ohne gespeicherte Fingerabdrücke gilt die normale TLS-Prüfung.
    }
    var url = await widget.store.readServerUrl();
    var token = await widget.store.readToken();

    if (url != null && url.isNotEmpty) {
      try {
        url = parseServerAddress(url, allowInsecure: kDebugMode);
        await widget.store.writeServerUrl(url);
      } on ArgumentError {
        await widget.store.clearAll();
        url = null;
        token = null;
      }
    }

    if (token != null && await widget.store.isTokenExpired()) {
      // Expired credentials must not retain their offline station snapshots.
      if (url != null && url.isNotEmpty) {
        await _clearCacheForSession(url, token);
      }
      await widget.store.clearToken();
      token = null;
      _sessionNotice = 'Deine Anmeldung ist abgelaufen. Bitte erneut anmelden.';
    }

    final initialLink = await widget.linkSource.getInitialLink();
    ServerLink? pairingLink;
    if (initialLink != null) {
      final parsed = await _parseAndTrust(initialLink);
      if (parsed?.pairingCode != null) pairingLink = parsed;
      final linkedUrl = parsed?.url;
      if (linkedUrl != null && linkedUrl != url) {
        // During bootstrap `_api` does not exist yet, so clear the persisted
        // session cache directly before replacing a previously stored server.
        if (url != null && url.isNotEmpty && token != null && token.isNotEmpty) {
          await _clearCacheForSession(url, token);
        }
        await widget.store.clearAll();
        await widget.store.writeServerUrl(linkedUrl);
        url = linkedUrl;
        token = null;
      }
      // A cold-start link to the already configured server is a no-op: it must
      // not revoke the current token or discard its offline snapshots.
    }

    if (!mounted) return;
    setState(() {
      _serverUrl = url;
      if (url != null && url.isNotEmpty && token != null && token.isNotEmpty) {
        _api = _createSessionApi(url, token);
        _phase = _BootPhase.home;
      } else if (url != null &&
          url.isNotEmpty &&
          DemoService.isDemoUrl(url)) {
        // Resume demo without forcing a login form.
        final service = DemoService.fromServerUrl(url)!;
        _api = DemoWachbuchApi(profile: demoProfileFor(service));
        _phase = _BootPhase.home;
      } else if (url != null && url.isNotEmpty) {
        _phase = _BootPhase.login;
      } else {
        _phase = _BootPhase.setupServer;
      }
    });

    _linkSubscription = widget.linkSource.uriLinkStream.listen(
      _handleServerLink,
      onError: (_) {},
    );
    _startReminders();
    if (_appUpdate.enabled) {
      // Der Hinweis des Wachen-Servers entfällt hier: Quelle ist allein
      // app.katschko.de, damit kein Server eine andere APK anbieten kann.
      unawaited(_offerAppUpdate());
    } else if (_serverUrl != null && _serverUrl!.isNotEmpty && !DemoService.isDemoUrl(_serverUrl!)) {
      _checkForUpdates();
    }
    if (pairingLink != null) {
      await _pairWith(pairingLink);
    }
  }

  /// Liest einen Staffeta-Link und merkt sich einen mitgelieferten
  /// Zertifikats-Fingerabdruck für diesen Server.
  Future<ServerLink?> _parseAndTrust(Uri link) async {
    final ServerLink parsed;
    try {
      parsed = parseServerLink(link.toString(), allowInsecure: kDebugMode);
    } on ArgumentError {
      return null;
    }
    final pin = parsed.certSha256;
    if (pin != null) {
      await ServerTrust.remember(parsed.url, pin);
    }
    return parsed;
  }

  /// Kopplungs-QR vom Wachenterminal: Token holen und direkt anmelden.
  Future<void> _pairWith(ServerLink link) async {
    final code = link.pairingCode;
    if (code == null) return;
    final api = widget.apiFactory(link.url);
    try {
      final token = await api.exchangePairingCode(code);
      await _onPaired(link.url, token);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _sessionNotice = 'Kopplung fehlgeschlagen: ${error.message} '
            'Bitte am Wachenterminal einen neuen QR-Code erzeugen.';
        if (_phase != _BootPhase.home) _phase = _BootPhase.login;
      });
    } finally {
      api.close();
    }
  }

  Future<void> _onPaired(String url, AuthToken token) async {
    await _clearCurrentApiCache();
    await widget.store.clearAll();
    await _onLoggedIn(url, token.value, expiresAt: token.expiresAt);
  }

  Future<void> _clearCacheForSession(String baseUrl, String token) async {
    if (DemoService.isDemoUrl(baseUrl) || token.isEmpty) return;
    try {
      await SecureApiCache.forSession(baseUrl: baseUrl, token: token).clear();
    } catch (_) {
      // Logout/server changes must still complete if secure-storage cleanup
      // encounters an OS/keychain failure. The token is removed regardless.
    }
  }

  Future<void> _clearCurrentApiCache() async {
    final api = _api;
    final token = api?.token;
    if (api == null || token == null || token.isEmpty) return;
    await _clearCacheForSession(api.baseUrl, token);
  }

  Future<bool> _applyServerLink(
    String url, {
    required bool confirmIfNeeded,
  }) async {
    if (confirmIfNeeded) {
      final nav = _navigatorKey.currentContext;
      if (nav == null) return false;
      final confirmed = await showDialog<bool>(
        context: nav,
        builder: (context) => AlertDialog(
          title: const Text('Server wechseln?'),
          content: Text(
            'Ein Link möchte die App auf\n$url\numstellen. '
            'Die aktuelle Anmeldung wird dabei beendet.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Wechseln'),
            ),
          ],
        ),
      );
      if (confirmed != true) return false;
    }
    await _clearCurrentApiCache();
    await widget.store.clearAll();
    await widget.store.writeServerUrl(url);
    return true;
  }

  Future<void> _handleServerLink(Uri link) async {
    final parsed = await _parseAndTrust(link);
    if (parsed == null) return;
    final url = parsed.url;
    if (parsed.pairingCode != null) {
      // Ausdrücklich gescannter Kopplungscode: Anmeldung mit diesem Konto.
      await _pairWith(parsed);
      return;
    }
    if (_serverUrl == url && _phase == _BootPhase.home) {
      return;
    }
    final needsConfirm =
        _phase == _BootPhase.home &&
        _serverUrl != null &&
        _serverUrl != url;
    final applied = await _applyServerLink(
      url,
      confirmIfNeeded: needsConfirm,
    );
    if (!applied || !mounted) return;
    setState(() {
      _api = null;
      _serverUrl = url;
      _phase = _BootPhase.login;
      _sessionNotice = null;
      _localizedNotice = null;
    });
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    _pushTokenSub?.cancel();
    _pushUrlSub?.cancel();
    _reminderTimer?.cancel();
    _appUpdate.dispose();
    WidgetsBinding.instance.removeObserver(this);
    final themeController = widget.themeController;
    if (themeController != null) {
      themeController.removeListener(_handleThemeChange);
      themeController.dispose();
    }
    super.dispose();
  }

  Future<void> _onServerReady(String url) async {
    if (DemoService.isDemoUrl(url)) {
      final service = DemoService.fromServerUrl(url)!;
      await _onDemoReady(service);
      return;
    }
    await widget.store.writeServerUrl(url);
    if (!mounted) return;
    setState(() {
      _serverUrl = url;
      _phase = _BootPhase.login;
    });
  }

  Future<void> _onDemoReady(DemoService service) async {
    final profile = demoProfileFor(service);
    final token = '$demoTokenPrefix${service.id}';
    await widget.store.writeServerUrl(service.serverUrl);
    await widget.store.writeToken(
      token,
      expiresAt: DateTime.now().add(const Duration(days: 7)),
    );
    if (!mounted) return;
    setState(() {
      _serverUrl = service.serverUrl;
      _api = DemoWachbuchApi(profile: profile, token: token);
      _phase = _BootPhase.home;
      _sessionNotice = null;
      _localizedNotice = null;
    });
  }

  Future<void> _onLoggedIn(
    String url,
    String token, {
    DateTime? expiresAt,
  }) async {
    await widget.store.writeServerUrl(url);
    await widget.store.writeToken(token, expiresAt: expiresAt);
    if (!mounted) return;
    setState(() {
      _serverUrl = url;
      _api = _createSessionApi(url, token);
      _phase = _BootPhase.home;
      _sessionNotice = null;
      _localizedNotice = null;
    });
    _startReminders();
  }

  /// Startet den Abgleich der Fahrzeug-Erinnerungen und des optionalen
  /// App-Push-Tokens für die aktuelle Sitzung.
  void _startReminders() {
    final api = _api;
    if (api == null || api is DemoWachbuchApi || _phase != _BootPhase.home) {
      return;
    }
    final token = api.token ?? '';
    final reminders = _reminders?.api == api
        ? _reminders!
        : CrewReminderService(
            api: api,
            scheduler: widget.reminderSchedulerFactory?.call() ?? LocalNotificationScheduler(),
            store: ReminderStore(
              namespace: reminderIdFor('${api.baseUrl}|$token').toString(),
            ),
          );
    _reminders = reminders;
    unawaited(_syncReminders(reminders));
    _startPush(api);
    _reminderTimer?.cancel();
    _reminderTimer = Timer.periodic(
      _reminderInterval,
      (_) => unawaited(_syncReminders(reminders)),
    );
  }

  void _startPush(WachbuchApi api) {
    final provider = _pushProvider ??=
        widget.pushTokenProviderFactory?.call() ?? MethodChannelPushTokenProvider();
    final pushService = _pushService?.api == api
        ? _pushService!
        : MobilePushService(
            api: api,
            provider: provider,
            store: MobilePushStore(),
          );
    _pushService = pushService;
    _pushTokenSub?.cancel();
    _pushTokenSub = provider.onTokenRefresh.listen(
      (_) => unawaited(_syncPush(pushService)),
      onError: (_) {},
    );
    _pushUrlSub?.cancel();
    _pushUrlSub = provider.onNotificationUrl.listen(
      _handlePushNotificationUrl,
      onError: (_) {},
    );
    unawaited(_initPushState(pushService));
  }

  Future<void> _initPushState(MobilePushService service) async {
    final enabled = await service.store.readEnabled();
    if (mounted && _pushEnabled != enabled) {
      setState(() => _pushEnabled = enabled);
    }
    await _syncPush(service);
  }

  Future<void> _syncPush(MobilePushService service) async {
    try {
      await service.sync();
    } on ApiException catch (error) {
      if (error.isSessionInvalid) _handleUnauthorized(error);
    }
  }

  void _handlePushChanged(bool enabled) {
    setState(() => _pushEnabled = enabled);
    final service = _pushService;
    if (service != null) {
      unawaited(service.setEnabled(enabled));
    } else {
      unawaited(MobilePushStore().writeEnabled(enabled));
    }
  }

  void _handlePushNotificationUrl(String url) {
    // Sichere Vorvalidierung: nur relative Pfade des eigenen Servers.
    MobilePushService.resolveRoute(url);
  }

  Future<void> _syncReminders(CrewReminderService reminders) async {
    try {
      await reminders.sync();
    } on ApiException catch (error) {
      if (error.isSessionInvalid) _handleUnauthorized(error);
    }
  }

  WachbuchApi _createSessionApi(String url, String token) => widget.apiFactory(
        url,
        token: token,
        onUnauthorized: _handleUnauthorized,
      );

  /// Zentrale Reaktion auf 401 bzw. 403 „Kein aktiver Wachenzugang“:
  /// Token löschen, Krypto sperren, zurück zur Anmeldung.
  void _handleUnauthorized(ApiException error) {
    if (_phase != _BootPhase.home || _loggingOut) return;
    unawaited(_logout(
      localizedNotice: error.isNoActiveMembership
          ? (l) => l.sessionNoMembershipNotice
          : (l) => l.sessionInvalidNotice,
    ));
  }

  Future<void> _stopReminders() async {
    _reminderTimer?.cancel();
    _reminderTimer = null;
    _pushTokenSub?.cancel();
    _pushTokenSub = null;
    _pushUrlSub?.cancel();
    _pushUrlSub = null;
    final pushService = _pushService;
    _pushService = null;
    if (pushService != null) await pushService.unregisterOnLogout();
    final reminders = _reminders;
    _reminders = null;
    if (reminders != null) await reminders.clear();
  }

  Future<void> _revokeCurrentTokenBestEffort() async {
    final api = _api;
    if (api == null) return;
    try {
      await api.revokeCurrentToken();
    } catch (_) {
      // Local logout must succeed even if the server is unreachable.
    }
  }

  Future<void> _logout({
    String? notice,
    String Function(AppLocalizations l)? localizedNotice,
  }) async {
    if (_loggingOut) return;
    _loggingOut = true;
    try {
      // Entschlüsselte Chat-Identität sofort verwerfen, damit ein geteiltes
      // Gerät sie nach dem Abmelden nicht weiter nutzen kann.
      CryptoSession.instance.lock();
      await _stopReminders();
      await _revokeCurrentTokenBestEffort();
      await _clearCurrentApiCache();
      await widget.store.clearToken();
      if (!mounted) return;
      setState(() {
        _api = null;
        _sessionNotice = notice;
        _localizedNotice = localizedNotice;
        _phase = _serverUrl == null || _serverUrl!.isEmpty
            ? _BootPhase.setupServer
            : _BootPhase.login;
      });
    } finally {
      _loggingOut = false;
    }
  }

  Future<void> _changeServer() async {
    CryptoSession.instance.lock();
    await _stopReminders();
    await _revokeCurrentTokenBestEffort();
    await _clearCurrentApiCache();
    await widget.store.clearAll();
    if (!mounted) return;
    setState(() {
      _api = null;
      _serverUrl = null;
      _sessionNotice = null;
      _localizedNotice = null;
      _phase = _BootPhase.setupServer;
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget home;
    switch (_phase) {
      case _BootPhase.booting:
        home = const Scaffold(body: Center(child: CircularProgressIndicator()));
      case _BootPhase.setupServer:
        home = ServerSetupScreen(
          store: widget.store,
          onServerReady: _onServerReady,
          onDemoReady: _onDemoReady,
          onPaired: _onPaired,
        );
      case _BootPhase.login:
        final localizedNotice = _localizedNotice;
        home = Builder(
          builder: (context) => LoginScreen(
            store: widget.store,
            serverUrl: _serverUrl!,
            notice: localizedNotice != null
                ? localizedNotice(AppLocalizations.of(context)!)
                : _sessionNotice,
            onLoggedIn: _onLoggedIn,
            onChangeServer: _changeServer,
          ),
        );
      case _BootPhase.home:
        home = HomeShell(
          api: _api!,
          pushEnabled: _pushEnabled,
          onPushChanged: _handlePushChanged,
          onLogout: () => _logout(
            notice: 'Sitzung beendet. Bitte erneut anmelden.',
          ),
          onChangeServer: _changeServer,
          appUpdate: _appUpdate,
        );
    }

    return MaterialApp(
      title: 'Staffeta',
      navigatorKey: _navigatorKey,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildWachbuchTheme(Brightness.light),
      darkTheme: buildWachbuchTheme(Brightness.dark),
      highContrastTheme: HighContrastTheme.light(),
      highContrastDarkTheme: HighContrastTheme.dark(),
      themeMode: _themeMode,
      home: home,
    );
  }
}
