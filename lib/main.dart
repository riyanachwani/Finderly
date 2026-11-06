import 'package:finderly/auth/forgotpassword.dart';
import 'package:finderly/auth/login.dart';
import 'package:finderly/auth/signup.dart';
import 'package:finderly/dashboard/dashboard.dart';
import 'package:finderly/landing.dart';
import 'package:finderly/services/auth_service.dart';
import 'package:finderly/services/favorites_sync.dart';
import 'package:finderly/services/geocoding_service.dart';
import 'package:finderly/services/location_service.dart';
import 'package:finderly/services/places_repository.dart';
import 'package:finderly/state/auth_controller.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:finderly/state/favorites_controller.dart';
import 'package:finderly/state/location_history.dart';
import 'package:finderly/state/recently_viewed.dart';
import 'package:finderly/state/settings_controller.dart';
import 'package:finderly/utils/routes.dart';
import 'package:finderly/widgets/themes.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase reads its config from google-services.json (Android) or
  // GoogleService-Info.plist (iOS). Builds without it still run, in guest
  // mode.
  AuthService? authService;
  try {
    await Firebase.initializeApp();
    authService = FirebaseAuthService();
  } catch (e) {
    debugPrint('Firebase not configured, running in guest mode: $e');
  }

  final settings = SettingsController();
  final favorites = FavoritesController();
  final locations = LocationHistory();
  final recent = RecentlyViewed();
  await Future.wait([
    settings.load(),
    favorites.load(),
    locations.load(),
    recent.load(),
  ]);

  final auth = AuthController(authService);
  if (authService != null) {
    FavoritesSync(auth: auth, favorites: favorites);
  }

  runApp(MyApp(
    settings: settings,
    favorites: favorites,
    auth: auth,
    location: GeolocatorLocationService(),
    repository: PlacesRepository(),
    geocoding: GeocodingService(),
    locationHistory: locations,
    recentlyViewed: recent,
  ));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.settings,
    required this.favorites,
    required this.auth,
    required this.location,
    required this.repository,
    required this.geocoding,
    this.locationHistory,
    this.recentlyViewed,
    this.home,
  });

  final SettingsController settings;
  final FavoritesController favorites;
  final AuthController auth;
  final LocationService location;
  final PlacesRepository repository;
  final GeocodingService geocoding;

  /// Recently picked areas; a fresh, empty history when not given.
  final LocationHistory? locationHistory;

  /// Places opened lately; empty when not given.
  final RecentlyViewed? recentlyViewed;

  /// Overrides the first screen, for tests and screenshots.
  final Widget? home;

  String get _initialRoute => auth.signedIn || settings.onboarded
      ? MyRoutes.dashboardPage
      : MyRoutes.landingPage;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: favorites),
        ChangeNotifierProvider.value(value: auth),
        Provider<LocationService>.value(value: location),
        Provider<GeocodingService>.value(value: geocoding),
        ChangeNotifierProvider(
            create: (_) => locationHistory ?? LocationHistory()),
        ChangeNotifierProvider(
            create: (_) => recentlyViewed ?? RecentlyViewed()),
        ChangeNotifierProvider(
          create: (_) => ExploreController(
            repository: repository,
            location: location,
            radiusMeters: settings.defaultRadius,
          ),
        ),
      ],
      child: Consumer<SettingsController>(
        builder: (context, settings, _) => MaterialApp(
          title: 'Finderly',
          themeMode: settings.themeMode,
          theme: MyThemes.lightTheme(context),
          darkTheme: MyThemes.darkTheme(context),
          debugShowCheckedModeBanner: false,
          home: home,
          initialRoute: home == null ? _initialRoute : null,
          routes: {
            MyRoutes.landingPage: (context) => const Landing(),
            MyRoutes.signupPage: (context) => const Signup(),
            MyRoutes.loginPage: (context) => const Login(),
            MyRoutes.forgotpasswordPage: (context) => const ForgotPassword(),
            MyRoutes.dashboardPage: (context) => const Dashboard(),
          },
        ),
      ),
    );
  }
}
