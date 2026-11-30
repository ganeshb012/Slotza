import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/theme.dart';
import 'services/auth_provider.dart';
import 'widgets/main_shell.dart';
import 'screens/splash_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/login_screen.dart';
import 'screens/role_select_screen.dart';
import 'screens/register_screen.dart';
import 'screens/parking_details_screen.dart';
import 'screens/booking_details_screen.dart';
import 'screens/payment_simulation_screen.dart';
import 'screens/booking_confirmation_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/add_listing_screen.dart';
import 'screens/edit_listing_screen.dart';
import 'screens/assistant_screen.dart';
import 'screens/parking_search_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthProvider()..initialize(),
      child: const SlotzaApp(),
    ),
  );
}

class SlotzaApp extends StatelessWidget {
  const SlotzaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Slotza',
      debugShowCheckedModeBanner: false,
      theme: SlotzaTheme.lightTheme,
      initialRoute: '/',
      routes: {
        '/': (_) => const SplashScreen(),
        '/onboarding': (_) => const OnboardingScreen(),
        '/login': (_) => const LoginScreen(),
        '/role-select': (_) => const RoleSelectScreen(),
        '/register': (_) => const RegisterScreen(),
        '/main': (_) => const MainShell(),
        '/parking-details': (_) => const ParkingDetailsScreen(),
        '/book': (_) => const BookingDetailsScreen(),
        '/payment': (_) => const PaymentSimulationScreen(),
        '/booking-confirmation': (_) => const BookingConfirmationScreen(),
        '/profile': (_) => const ProfileScreen(),
        '/settings': (_) => const SettingsScreen(),
        '/assistant': (_) => const AssistantScreen(),
        '/search': (_) => const ParkingSearchScreen(),
        '/owner/add': (_) => const AddListingScreen(),
        '/owner/edit': (_) => const EditListingScreen(),
      },
    );
  }
}
