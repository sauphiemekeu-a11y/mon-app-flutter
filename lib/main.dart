import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'services/auth_service.dart';
import 'services/cart_provider.dart';
import 'products_provider.dart'; // Import de votre nouveau provider
import 'screens/role_router.dart';
import 'theme/app_theme.dart';

// Configuration Supabase
const String supabaseUrl = 'https://vhzulbljhrgavshnpuub.supabase.co';
const String supabaseAnonKey = 'sb_publishable_evQ1v8MyNQXGwqcFVMEdMA_ZDLYDAlU';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  runApp(const SupermarketApp());
}

class SupermarketApp extends StatelessWidget {
  const SupermarketApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => ProductsProvider()), // Permet la mise à jour globale des produits
      ],
      child: MaterialApp(
        title: 'SuperMarché',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const RoleRouter(),
      ),
    );
  }
}