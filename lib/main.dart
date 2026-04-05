// lib/main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_home_v2/auth/auth_gate.dart';
import 'package:smart_home_v2/auth/auth_provider.dart';
import 'package:smart_home_v2/core/app_coordinator.dart';
import 'package:smart_home_v2/devices/device_provider.dart';
import 'package:smart_home_v2/devices/services/ha_device_service.dart';
import 'package:smart_home_v2/weather/weather_provider.dart';
import 'package:smart_home_v2/weather/services/real_weather_service.dart';

import 'auth/services/api.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize services
  final authService = ApiAuthService(); // Use your API backend
  final weatherService = RealWeatherService();
  final deviceService = HaDeviceService();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) {
            final provider = AuthProvider(auth: authService);
            provider.restoreSession();
            return provider;
          },
        ),
        ChangeNotifierProvider(
          create: (_) => DeviceProvider(deviceService),
        ),
        ChangeNotifierProvider(
          create: (_) => WeatherProvider(service: weatherService),
        ),
        ProxyProvider2<AuthProvider, DeviceProvider, AppCoordinator>(
          update: (context, authProvider, deviceProvider, previous) {
            return AppCoordinator(
              authProvider: authProvider,
              deviceProvider: deviceProvider,
            );
          },
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Home V2',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: AuthGate(),
    );
  }
}