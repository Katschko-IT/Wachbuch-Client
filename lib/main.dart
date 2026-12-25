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
import 'package:wachbuch_mobile/security/chat_biometrics.dart';
import 'package:wachbuch_mobile/state/chat_history_store.dart';
import 'package:wachbuch_mobile/state/chat_media_store.dart';
import 'package:wachbuch_mobile/state/chat_outbox.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/state/open_conversation.dart';
import 'package:wachbuch_mobile/theme/app_theme.dart';
import 'package:wachbuch_mobile/theme/font_license.dart';
import 'package:wachbuch_mobile/theme/solar_theme.dart';
import 'package:wachbuch_mobile/theme/high_contrast_theme.dart';
import 'package:wachbuch_mobile/widgets/update_dialog.dart';
import 'theme/design_tokens.dart';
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

  /// Hinweis für die Anmeldeseite; wird erst unterhalb von MaterialApp
  /// aufgelöst.
  String Function(AppLocalizations l)? _localizedNotice;
  bool _loggingOut = false;
  CrewReminderService? _reminders;
  MobilePushService? _pushService;
  late final PushTokenProvider _pushProvider;

  /// Angetippte Meldung, die die Startseite noch öffnen muss.
  final _notificationUrl = ValueNotifier<String?>(null);
  StreamSubscription<String>? _pushTokenSub;
  StreamSubscription<String>? _pushUrlSub;
  bool _pushEnabled = true;
  Timer? _reminderTimer;

  /// Laufende Abmeldung der vorigen Sitzung beim Server (best effort).
  Future<void>? _remoteSignOff;
  bool _handlingLink = false;
  bool _updateDialogOpen = false;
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
    _pushProvider = widget.pushTokenProviderFactory?.call() ??
        MethodChannelPushTokenProvider();
    OpenConversation.path.addListener(_reportOpenConversation);
    _appUpdate = widget.appUpdateServiceFactory?.call() ?? AppUpdateService();
    _bootstrap();
  }

  void _reportOpenConversation() {
    unawaited(_pushProvider.setOpenConversation(OpenConversation.path.value));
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
      unawaited(_showUpdateDialog(
        forced: false,
        builder: (_) => AppUpdateDialog(service: _appUpdate, release: release),
      ));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _checkForUpdatesOnStart() async {
    final required = await _checkForUpdates();
    if (!required && _appUpdate.enabled && mounted) await _offerAppUpdate();
  }

  /// Fragt den Wachen-Server nach Updates. Liefert `true`, wenn ein
  /// Pflicht-Update angezeigt wird.
  ///
  /// In der Variante „direct“ zählt nur, dass der Server eine neuere Version
  /// verlangt: Quelle ist dort allein app.katschko.de, damit kein Server eine
  /// andere APK anbieten kann.
  Future<bool> _checkForUpdates() async {
    final base = _serverUrl;
    if (base == null ||
        base.isEmpty ||
        DemoService.isDemoUrl(base) ||
        _updateDialogOpen) {
      return false;
    }
    final client = ServerTrust.clientFor(base);
    try {
      final updateService = UpdateService(baseUrl: base, client: client);
      final updateInfo = await updateService.checkForUpdates();
      if (updateInfo == null || !updateInfo.hasUpdate || base != _serverUrl) {
        return false;
      }
      final forced = updateInfo.forceUpdate;
      if (_appUpdate.enabled && !forced) return false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_showUpdateDialog(
          forced: forced,
          builder: (_) => _appUpdate.enabled
              ? AppUpdateRequiredDialog(service: _appUpdate)
              : forced
                  ? ForcedUpdateDialog(
                      updateInfo: updateInfo,
                      updateService: updateService,
                    )
                  : UpdateDialog(
                      updateInfo: updateInfo,
                      updateService: updateService,
                    ),
        ));
      });
      WidgetsBinding.instance.ensureVisualUpdate();
      return forced;
    } finally {
      client.close();
    }
  }

  Future<void> _showUpdateDialog({
    required bool forced,
    required WidgetBuilder builder,
  }) async {
    final context = _navigatorKey.currentContext;
    if (!mounted || context == null || _updateDialogOpen) return;
    _updateDialogOpen = true;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: !forced,
        builder: builder,
      );
    } finally {
      _updateDialogOpen = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final controller = widget.themeController;
      if (controller != null) unawaited(controller.refresh());
      _startReminders();
      unawaited(_checkForUpdates());
    } else if (state == AppLifecycleState.paused) {
      // Im Hintergrund erinnern die bereits geplanten lokalen Benachrichtigungen.
      _reminderTimer?.cancel();
      _reminderTimer = null;
    }
  }

  Future<void> _bootstrap() async {
    // Reste eines beendeten Laufs, etwa ein entschlüsseltes Video.
    ChatMediaStore.instance.clear();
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
      await widget.store.clearToken();
      token = null;
      _localizedNotice = (l) => l.noticeSessionExpired;
    }

    if (url == null || url.isEmpty) {
      // iOS behält den Schlüsselbund bei einer Deinstallation, die Adresse
      // nicht: Token und Fingerabdrücke ohne Server gehören zu einer früheren
      // Installation und dürfen nie an einen neuen Server gehen.
      await widget.store.clearAll();
      token = null;
      try {
        await ServerTrust.clear();
      } catch (_) {
        // Ohne Schlüsselspeicher gibt es auch nichts zu verwerfen.
      }
    }
    // Ohne gültige Anmeldung bleiben keine Offline-Daten liegen.
    if (token == null || token.isEmpty) await _clearOfflineCaches();

    final initialLink = await widget.linkSource.getInitialLink();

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

    // Immer abholen; ohne Anmeldung verfällt die angetippte Meldung.
    unawaited(_pushProvider.getInitialNotificationUrl().then((url) {
      if (url != null && mounted) _handlePushNotificationUrl(url);
    }));

    // Der Stream liefert den Startlink beim ersten Abonnement noch einmal.
    var repeatedLink = initialLink;
    _linkSubscription = widget.linkSource.uriLinkStream.listen(
      (link) {
        final repeated = link == repeatedLink;
        repeatedLink = null;
        if (!repeated) unawaited(_handleServerLink(link));
      },
      onError: (_) {},
    );
    _startReminders();
    unawaited(_checkForUpdatesOnStart());
    if (initialLink != null) await _handleServerLink(initialLink);
  }

  /// Link von außen (Browser, Nachricht, Kamera-App), auch beim Kaltstart.
  ///
  /// Jede Webseite kann ihn auslösen. Deshalb wirkt er erst nach einer
  /// Rückfrage mit der Serveradresse; vorher wird nichts gespeichert und
  /// nichts gesendet.
  Future<void> _handleServerLink(Uri uri) async {
    if (_handlingLink) return;
    final ServerLink link;
    try {
      link = parseServerLink(uri.toString(), allowInsecure: kDebugMode);
    } on ArgumentError {
      return;
    }
    _handlingLink = true;
    try {
      final pin = link.certSha256;
      final knownPin = ServerTrust.pinFor(link.url);
      final knownServer = knownPin != null || link.url == _serverUrl;
      if (pin != null && knownServer && pin != knownPin) {
        await _showMessage(
          (l) => l.linkPinRejectedTitle,
          (l) => l.linkPinRejectedMessage(link.url),
        );
        return;
      }
      if (link.pairingCode == null && link.url == _serverUrl) return;
      if (!await _confirmLink(link) || !mounted) return;
      if (pin != null) await ServerTrust.remember(link.url, pin);
      if (link.pairingCode != null) {
        await _pairWith(link, newPin: pin != null && knownPin == null);
      } else {
        await _onServerReady(link.url);
      }
    } finally {
      _handlingLink = false;
    }
  }

  Future<bool> _confirmLink(ServerLink link) async {
    final context = _navigatorKey.currentContext;
    if (context == null) return false;
    final signedIn = _phase == _BootPhase.home;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final l = AppLocalizations.of(context)!;
        return AlertDialog(
          actionsOverflowButtonSpacing: WachbuchTokens.targetGap,
          title: Text(l.linkConfirmTitle),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.linkConfirmMessage),
                const SizedBox(height: 8),
                Text(
                  link.url,
                  key: const Key('link-confirm-server'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (signedIn) Text(l.linkConfirmLogout),
                if (link.pairingCode != null) Text(l.linkConfirmPairing),
                Text(l.linkConfirmHint),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l.commonCancel),
            ),
            FilledButton(
              key: const Key('link-confirm'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l.linkConfirmAction),
            ),
          ],
        );
      },
    );
    return confirmed == true;
  }

  Future<void> _showMessage(
    String Function(AppLocalizations l) title,
    String Function(AppLocalizations l) message,
  ) async {
    final context = _navigatorKey.currentContext;
    if (context == null) return;
    await showDialog<void>(
      context: context,
      builder: (context) {
        final l = AppLocalizations.of(context)!;
        return AlertDialog(
          actionsOverflowButtonSpacing: WachbuchTokens.targetGap,
          title: Text(title(l)),
          content: SingleChildScrollView(child: Text(message(l))),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l.commonClose),
            ),
          ],
        );
      },
    );
  }

  /// Kopplungs-Link vom Wachenterminal: Token holen und direkt anmelden. Bis
  /// der Server den Code annimmt, bleibt eine bestehende Anmeldung erhalten.
  Future<void> _pairWith(ServerLink link, {required bool newPin}) async {
    final api = widget.apiFactory(link.url);
    try {
      final token = await api.exchangePairingCode(link.pairingCode!);
      await _onPaired(link.url, token);
    } catch (error) {
      if (!mounted) return;
      // Auch das Speichern der neuen Sitzung kann scheitern; dann ist die alte
      // schon beendet und die App gehört auf die Anmeldeseite.
      if (_phase == _BootPhase.home && _api?.sessionEnded == false) {
        if (newPin) await ServerTrust.forget(link.url);
      } else {
        await _onServerReady(link.url);
      }
      await _showMessage(
        (l) => l.pairingFailedTitle,
        (l) => l
            .pairingFailedMessage(error is ApiException ? error.message : '')
            .trim(),
      );
    } finally {
      api.close();
    }
  }

  Future<void> _onPaired(String url, AuthToken token) async {
    await _teardownSession(nextServer: url);
    await _onLoggedIn(url, token.value, expiresAt: token.expiresAt);
  }

  Future<void> _clearOfflineCaches() async {
    try {
      await SecureApiCache.clearAllSessions();
    } catch (_) {
      // Logout/server changes must still complete if secure-storage cleanup
      // encounters an OS/keychain failure. The token is removed regardless.
    }
    await _clearChatData();
  }

  /// Gespeicherter Verlauf, wartende Nachrichten und der Schlüssel hinter der
  /// Biometrie; jedes für sich, damit ein Fehler die anderen nicht aufhält.
  Future<void> _clearChatData() async {
    void failed(Object error) =>
        debugPrint('Chat-Daten nicht vollständig entfernt: $error');
    ChatHistoryStore.clearAll();
    // Nicht warten: Die Reihenfolge hält der Kanal ein, auch vor einem neuen
    // Einschalten.
    unawaited(const ChatBiometrics().clear().catchError(failed));
    await ChatOutbox.clearAll().catchError(failed);
  }

  /// Beendet die aktuelle Sitzung vor jedem Konto- oder Serverwechsel.
  ///
  /// Zuerst wird lokal alles verworfen; das hängt nicht vom Netz ab. Erst
  /// danach meldet sich die App im Hintergrund beim Server ab. Die Oberfläche
  /// schaltet der Aufrufer um. [nextServer] ist der danach gültige Server.
  Future<void> _teardownSession({required String? nextServer}) async {
    final api = _api;
    final previousServer = _serverUrl;
    final push = _pushService;
    final reminders = _reminders;

    // Entschlüsselte Chat-Identität sofort verwerfen, damit ein geteiltes
    // Gerät sie nach dem Abmelden nicht weiter nutzen kann.
    CryptoSession.instance.lock();
    ChatMediaStore.instance.clear();
    api?.endSession();
    _reminderTimer?.cancel();
    _reminderTimer = null;
    _pushTokenSub?.cancel();
    _pushTokenSub = null;
    _pushUrlSub?.cancel();
    _pushUrlSub = null;
    _pushService = null;
    _reminders = null;
    _notificationUrl.value = null;
    final pushTokenDeleted = push?.provider.deleteToken();
    // Geöffnete Seiten und Dialoge zeigen Daten der beendeten Sitzung.
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);

    try {
      if (nextServer == previousServer) {
        await widget.store.clearToken();
      } else {
        await widget.store.clearAll();
      }
    } catch (error) {
      // Gestörter Schlüsselspeicher: Die Abmeldung geht weiter, der Widerruf
      // beim Server entwertet ein liegen gebliebenes Token.
      debugPrint('Token nicht vollständig entfernt: $error');
    }
    await _clearOfflineCaches();
    PushRegistration? registration;
    try {
      await ChatMediaStore.forgetHint();
      registration = await push?.store.readRegistered();
      await push?.store.clearRegistered();
      await reminders?.clear();
    } catch (error) {
      debugPrint('Erinnerungen nicht vollständig entfernt: $error');
    }

    // Eigener Client: Den der Sitzung schließt die Startseite beim Abbau.
    final token = api?.token ?? '';
    if (api != null && api is! DemoWachbuchApi && token.isNotEmpty) {
      _remoteSignOff = _signOffRemotely(
        widget.apiFactory(api.baseUrl, token: token),
        registration,
        pushTokenDeleted,
      );
    }
    if (previousServer != null && previousServer != nextServer) {
      try {
        await ServerTrust.forget(previousServer);
      } catch (_) {
        // Der Fingerabdruck gilt nur für den alten Server.
      }
    }
  }

  static const _signOffTimeout = Duration(seconds: 5);

  /// Push-Token und App-Token beim Server abmelden, ohne darauf zu bestehen:
  /// Lokal ist die Sitzung bereits beendet.
  Future<void> _signOffRemotely(
    WachbuchApi api,
    PushRegistration? registration,
    Future<void>? pushTokenDeleted,
  ) async {
    try {
      if (registration != null) {
        await api
            .unregisterPushDevice(
              platform: registration.platform,
              token: registration.token,
            )
            .timeout(_signOffTimeout);
      }
    } catch (_) {
      // Der Widerruf des Tokens wird trotzdem versucht.
    }
    try {
      // Erst danach darf eine neue Sitzung ein neues Geräte-Token holen.
      await pushTokenDeleted?.timeout(_signOffTimeout);
    } catch (_) {
      // Die native Seite holt das Löschen beim nächsten Start nach.
    }
    try {
      await api.revokeCurrentToken().timeout(_signOffTimeout);
    } catch (_) {
      // Local logout must succeed even if the server is unreachable.
    } finally {
      api.close();
    }
  }

  @override
  void dispose() {
    OpenConversation.path.removeListener(_reportOpenConversation);
    _notificationUrl.dispose();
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
    await _teardownSession(nextServer: url);
    await widget.store.writeServerUrl(url);
    if (!mounted) return;
    setState(() {
      _api = null;
      _serverUrl = url;
      _phase = _BootPhase.login;
      _localizedNotice = null;
    });
    unawaited(_checkForUpdates());
  }

  Future<void> _onDemoReady(DemoService service) async {
    final profile = demoProfileFor(service);
    final token = '$demoTokenPrefix${service.id}';
    await _teardownSession(nextServer: service.serverUrl);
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
      _localizedNotice = null;
    });
    _startReminders();
    unawaited(_checkForUpdates());
  }

  /// Startet den Abgleich der Fahrzeug-Erinnerungen und des optionalen
  /// App-Push-Tokens für die aktuelle Sitzung.
  void _startReminders() {
    final api = _api;
    if (api == null ||
        api is DemoWachbuchApi ||
        api.sessionEnded ||
        _phase != _BootPhase.home) {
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
    // Der erste Abgleich nach der Anmeldung fragt nach der Erlaubnis für
    // Benachrichtigungen; erst danach entscheidet sich, ob es Push gibt.
    _startPush(api, reminders.scheduler, _syncReminders(reminders));
    _reminderTimer?.cancel();
    _reminderTimer = Timer.periodic(
      _reminderInterval,
      (_) => unawaited(_syncReminders(reminders)),
    );
  }

  void _startPush(
    WachbuchApi api,
    ReminderScheduler scheduler,
    Future<void> permissionAsked,
  ) {
    final provider = _pushProvider;
    final pushService = _pushService?.api == api
        ? _pushService!
        : MobilePushService(
            api: api,
            provider: provider,
            store: MobilePushStore(),
            notificationsAllowed: scheduler.notificationsAllowed,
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
    unawaited(_initPushState(pushService, permissionAsked));
  }

  Future<void> _initPushState(
    MobilePushService service,
    Future<void> permissionAsked,
  ) async {
    // Die Abmeldung der vorigen Sitzung darf eine neue Registrierung desselben
    // Geräte-Tokens nicht überholen.
    await _remoteSignOff;
    await permissionAsked;
    if (_pushService != service) return;
    final enabled = await service.store.readEnabled();
    if (mounted && _pushEnabled != enabled) {
      setState(() => _pushEnabled = enabled);
    }
    await _syncPush(service);
  }

  Future<void> _syncPush(
    MobilePushService service, {
    bool again = false,
  }) async {
    try {
      await (again ? service.registerAgain() : service.sync());
    } on ApiException catch (error) {
      if (error.isSessionInvalid && service.api == _api) {
        _handleUnauthorized(error);
      }
    } catch (error) {
      debugPrint('Push konnte nicht abgeglichen werden: $error');
    }
  }

  Future<void> _handlePushChanged(bool enabled) async {
    setState(() => _pushEnabled = enabled);
    final scheduler = _reminders?.scheduler;
    if (enabled && scheduler != null) {
      await scheduler.requestPermission();
      // Nach zweimaligem Ablehnen fragt das System nicht mehr.
      if (!await scheduler.notificationsAllowed()) {
        unawaited(_showMessage(
          (l) => l.pushBlockedTitle,
          (l) => l.pushBlockedMessage,
        ));
      }
      if (!mounted || !_pushEnabled) return;
    }
    final service = _pushService;
    if (service != null) {
      unawaited(service.setEnabled(enabled));
    } else {
      unawaited(MobilePushStore().writeEnabled(enabled));
    }
  }

  void _handlePasswordSent() {
    final service = _pushService;
    if (service != null) unawaited(_syncPush(service, again: true));
  }

  void _handlePushNotificationUrl(String url) {
    if (_phase == _BootPhase.home && _api is! DemoWachbuchApi) {
      _notificationUrl.value = url;
    }
  }

  Future<void> _syncReminders(CrewReminderService reminders) async {
    try {
      await reminders.sync();
    } on ApiException catch (error) {
      if (error.isSessionInvalid && reminders.api == _api) {
        _handleUnauthorized(error);
      }
    }
  }

  WachbuchApi _createSessionApi(String url, String token) {
    final api = widget.apiFactory(
      url,
      token: token,
      onUnauthorized: _handleUnauthorized,
    );
    // Nach einem Wachenwechsel darf der alte Chatverlauf nicht liegen bleiben.
    return api
      ..onIdentityChanged =
          () => ChatHistoryStore.keepOnly(chatStorageNamespace(api));
  }

  /// Zentrale Reaktion auf 401 bzw. 403 „Kein aktiver Wachenzugang“:
  /// Token löschen, Krypto sperren, zurück zur Anmeldung.
  void _handleUnauthorized(ApiException error) {
    if (_phase != _BootPhase.home || _loggingOut) return;
    unawaited(_logout(
      error.isNoActiveMembership
          ? (l) => l.sessionNoMembershipNotice
          : (l) => l.sessionInvalidNotice,
    ));
  }

  Future<void> _logout(String Function(AppLocalizations l) notice) async {
    if (_loggingOut) return;
    _loggingOut = true;
    final api = _api;
    try {
      await _teardownSession(nextServer: _serverUrl);
      // Inzwischen gekoppelt oder neu angemeldet: Die neue Sitzung bleibt.
      if (!mounted || _api != api) return;
      setState(() {
        _api = null;
        _localizedNotice = notice;
        _phase = _serverUrl == null || _serverUrl!.isEmpty
            ? _BootPhase.setupServer
            : _BootPhase.login;
      });
    } finally {
      _loggingOut = false;
    }
  }

  Future<void> _changeServer() async {
    await _teardownSession(nextServer: null);
    if (!mounted) return;
    setState(() {
      _api = null;
      _serverUrl = null;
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
            // Eingaben für einen Server nie an einen anderen übernehmen.
            key: ValueKey(_serverUrl),
            store: widget.store,
            serverUrl: _serverUrl!,
            notice: localizedNotice != null
                ? localizedNotice(AppLocalizations.of(context)!)
                : null,
            onLoggedIn: _onLoggedIn,
            onChangeServer: _changeServer,
          ),
        );
      case _BootPhase.home:
        home = HomeShell(
          // Je Sitzung neuer State: Er hält Daten und Clients des Kontos.
          key: ObjectKey(_api),
          api: _api!,
          pushEnabled: _pushEnabled,
          onPushChanged: _handlePushChanged,
          onPasswordSent: _handlePasswordSent,
          onLogout: () => _logout((l) => l.noticeSessionEnded),
          onChangeServer: _changeServer,
          appUpdate: _appUpdate,
          notificationUrl: _notificationUrl,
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
