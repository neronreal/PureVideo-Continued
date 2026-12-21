import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:purevideo/core/services/settings_service.dart';
import 'package:purevideo/core/theme/app_palette.dart';
import 'package:purevideo/di/injection_container.dart';
import 'package:purevideo/presentation/accounts/bloc/accounts_bloc.dart';
import 'package:purevideo/presentation/accounts/bloc/accounts_event.dart';
import 'package:purevideo/presentation/global/routes/router.dart';
import 'package:purevideo/presentation/settings/widgets/settings_listenable.dart';

class PureVideoApp extends StatelessWidget {
  final SettingsService _settingsService = getIt();

  PureVideoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsListenable(builder: (context, box, child) {
      final isNoir = _settingsService.isNoirStyle;
      final palette = isNoir ? AppPalette.noir : AppPalette.netflix;

      final darkColorScheme = isNoir
          ? const ColorScheme.dark(
              primary: Colors.white,
              onPrimary: Color(0xFF0B0B0D),
              secondary: Color(0xFF9CA3AF),
              onSecondary: Color(0xFF0B0B0D),
              surface: Color(0xFF121215),
              onSurface: Colors.white,
              surfaceContainerHighest: Color(0xFF222226),
              outline: Color(0x26FFFFFF),
            )
          : ColorScheme.fromSeed(
              seedColor: palette.accent,
              brightness: Brightness.dark,
              primary: palette.accent,
              onPrimary: Colors.white,
              surface: const Color(0xFF121212),
              surfaceContainerHighest: const Color(0xFF1F1F1F),
            );

      final bgColor = isNoir ? palette.background : const Color(0xFF121212);

      return MaterialApp.router(
        title: 'PureVideo',
        theme: ThemeData(
          colorScheme: darkColorScheme,
          scaffoldBackgroundColor: bgColor,
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          colorScheme: darkColorScheme,
          scaffoldBackgroundColor: bgColor,
          canvasColor: bgColor,
          cardColor: palette.card,
          dividerColor: palette.border,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            foregroundColor: Colors.white,
          ),
          snackBarTheme: isNoir
              ? const SnackBarThemeData(
                  backgroundColor: Color(0xFF1C1C20),
                  contentTextStyle: TextStyle(color: Colors.white),
                )
              : null,
          dialogTheme: isNoir
              ? DialogThemeData(
                  backgroundColor: const Color(0xFF17171A),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: Colors.white.withAlpha(22)),
                  ),
                )
              : null,
          brightness: Brightness.dark,
          useMaterial3: true,
        ),
        debugShowCheckedModeBanner: false,
        themeMode: _settingsService.theme,
        routerConfig: router,
        builder: (context, child) {
          return MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) =>
                    AccountsBloc()..add(const LoadAccountsRequested()),
              ),
            ],
            child: child!,
          );
        },
      );
    });
  }
}
