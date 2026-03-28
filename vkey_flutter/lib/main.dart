import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'features/key_derivation/presentation/providers/vkey_provider.dart';
import 'features/key_derivation/presentation/screens/welcome_screen.dart';
import 'features/key_derivation/presentation/screens/file_selection_screen.dart';
import 'features/key_derivation/presentation/screens/master_secret_screen.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'shared/theme/app_theme.dart';
import 'features/auth/presentation/auth_screen.dart';

void main() {
  runApp(const NotVaultApp());
}

class NotVaultApp extends StatelessWidget {
  const NotVaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => VKeyProvider()..loadPreferences(),
      child: Consumer<VKeyProvider>(
        builder: (context, provider, child) {
          return MaterialApp(
            title: 'NotVault',
            theme: AppTheme.getTheme(provider.accentColor),
            debugShowCheckedModeBanner: false,
            initialRoute: '/',
            routes: {
              '/': (context) => const AuthScreen(),
              '/welcome': (context) => const WelcomeScreen(),
              '/file_selection': (context) => const FileSelectionScreen(),
              '/master_secret': (context) => const MasterSecretScreen(),
              '/settings': (context) => const SettingsScreen(),
            },
          );
        },
      ),
    );
  }
}
