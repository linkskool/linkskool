import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:linkschool/config/providers_config.dart';
import 'package:linkschool/modules/auth/provider/auth_provider.dart';
import 'package:linkschool/modules/common/app_themes.dart';
import 'package:linkschool/modules/providers/app_settings_provider.dart';
import 'package:linkschool/modules/providers/cbt_user_provider.dart';
import 'package:linkschool/modules/services/ads_service/facebook_service.dart';
import 'package:linkschool/modules/services/api/service_locator.dart';
import 'package:linkschool/modules/services/cbt_billing_service.dart';
import 'package:linkschool/modules/services/cbt_license_service.dart';
import 'package:linkschool/modules/services/database/data_base_service.dart';
import 'package:linkschool/modules/services/notification_navigation_service.dart';
import 'package:linkschool/routes/app_navigation_flow.dart';
import 'package:provider/provider.dart';

final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();
final AppLinks _appLinks = AppLinks();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  try {
    await Hive.initFlutter();
    await Hive.openBox('userData');
    await Hive.openBox('attendance');
    await Hive.openBox('loginResponse');
  } catch (e) {
    // Intentionally ignored.
  }

  setupServiceLocator();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  await MobileAds.instance.initialize();

  runApp(
    MultiProvider(
      providers: getAppProviders(),
      child: const MyApp(),
    ),
  );

  WidgetsBinding.instance.addPostFrameCallback((_) {
    Future<void>.delayed(const Duration(seconds: 2), () {
      unawaited(CbtExamSyncService().syncOnStartup());
      unawaited(_logFacebookAppLaunchSafely());
    });
  });
}

Future<void> _logFacebookAppLaunchSafely() async {
  try {
    await FacebookAnalyticsService.initialize();
    await FacebookAnalyticsService.logAppLaunch();
  } catch (e, stackTrace) {
    debugPrintStack(stackTrace: stackTrace);
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppSettingsProvider>(
      builder: (context, settings, _) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(settings.textScaleFactor),
          ),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Linkskool',
            theme: settings.isDarkMode
                ? AppThemes.darkTheme
                : AppThemes.lightTheme,
            themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            builder: (context, child) {
              final overlayStyle = settings.isDarkMode
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark;
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: overlayStyle,
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: const AppInitializer(),
            navigatorKey: appNavigatorKey,
            navigatorObservers: [routeObserver],
          ),
        );
      },
    );
  }
}

class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer>
    with WidgetsBindingObserver {
  Uri? _lastHandledDeepLink;
  DateTime? _lastHandledAt;
  StreamSubscription<Uri>? _linkSub;
  StreamSubscription<List<PurchaseDetails>>? _iapSub;
  static bool _initialLinkHandled = false;


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initLinkListener();
    _initIAPListener();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initializeServices());
      unawaited(_initializeApp());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('App lifecycle: $state');
  }

  Future<void> _initializeServices() async {
    debugPrint('Notification/deeplink services initializing');
    await NotificationNavigationService().initialize(appNavigatorKey);

    // Only handle initial link on true cold start (app not already running)
    if (!_initialLinkHandled) {
      _initialLinkHandled = true;
      final initialLink = await _appLinks.getInitialLink();
      if (initialLink != null) {
        debugPrint('Deep link initial: $initialLink');
        _recordAndHandle(initialLink);
      }
    }
    debugPrint('Notification/deeplink services initialized');
  }

  void _initLinkListener() {
    debugPrint('AppLinks uriLinkStream listener attached');
    _linkSub = _appLinks.uriLinkStream.listen(
      (uri) {
        debugPrint('Deep link stream: $uri');
        _recordAndHandle(uri);
      },
      onError: (Object error) {},
    );
  }

  void _recordAndHandle(Uri uri) {
    final now = DateTime.now();

    if (_lastHandledDeepLink == uri && _lastHandledAt != null) {
      final diff = now.difference(_lastHandledAt!);
      if (diff < const Duration(seconds: 2)) {
        debugPrint(
            'Deep link DEDUPLICATED after ${diff.inMilliseconds}ms: $uri');
        return;
      }
      debugPrint(
          'Deep link SAME URI, but ${diff.inSeconds}s elapsed — allowing: $uri');
    }

    _lastHandledDeepLink = uri;
    _lastHandledAt = now;
    debugPrint('Deep link DISPATCHING: $uri');
    unawaited(NotificationNavigationService().handleDeepLink(uri));
  }

  Future<void> _initializeApp() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      await authProvider.checkLoginStatus();

      final cbtUserProvider =
          Provider.of<CbtUserProvider>(context, listen: false);
      cbtUserProvider.initialize();
    } catch (e) {
      // Intentionally ignored.
    }
  }

  void _initIAPListener() {
    _iapSub = InAppPurchase.instance.purchaseStream.listen(
      _handlePurchaseUpdates,
      onError: (Object error) {
        debugPrint('IAP stream error: $error');
      },
    );
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchases) async {
    // Read provider synchronously before any async gap.
    final navContext = appNavigatorKey.currentContext;
    final cbtUserProvider = navContext != null
        ? Provider.of<CbtUserProvider>(navContext, listen: false)
        : null;
    final userId = cbtUserProvider?.currentUser?.id;

    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          // Waiting for Google to confirm — nothing to do yet.
          break;

        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _verifyWithBackend(
            purchase,
            userId: userId,
            cbtUserProvider: cbtUserProvider,
          );
          await InAppPurchase.instance.completePurchase(purchase);

        case PurchaseStatus.error:
        case PurchaseStatus.canceled:
          await InAppPurchase.instance.completePurchase(purchase);
      }
    }
  }

  Future<void> _verifyWithBackend(
    PurchaseDetails purchase, {
    required int? userId,
    required CbtUserProvider? cbtUserProvider,
  }) async {
    if (userId == null || cbtUserProvider == null) return;
    try {
      final purchaseToken = purchase.verificationData.serverVerificationData;

      final result = await CbtBillingService().verifyGooglePlayPurchase(
        userId: userId,
        purchaseToken: purchaseToken,
        productId: purchase.productID,
      );

      if (result.status == BillingVerifyStatus.success) {
        await CbtLicenseService().activateLicense(userId: userId);
        await cbtUserProvider.syncLicenseStatus(forceRefresh: true);
      } else {
        debugPrint('IAP backend verification: ${result.message}');
      }
    } catch (e) {
      debugPrint('IAP backend verification failed: $e');
    }
  }

  @override
  void dispose() {
    _iapSub?.cancel();
    _linkSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const AppNavigationFlow();
  }
}
