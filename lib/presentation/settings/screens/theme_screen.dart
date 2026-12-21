import 'package:flutter/material.dart';
import 'package:purevideo/core/services/settings_service.dart';
import 'package:purevideo/core/theme/app_palette.dart';
import 'package:purevideo/di/injection_container.dart';
import 'package:purevideo/presentation/global/widgets/purevideo_logo.dart';
import 'package:purevideo/presentation/settings/widgets/settings_item.dart';
import 'package:purevideo/presentation/settings/widgets/settings_listenable.dart';
import 'package:purevideo/presentation/settings/widgets/settings_section.dart';

class ThemeScreen extends StatefulWidget {
  const ThemeScreen({super.key});

  @override
  State<ThemeScreen> createState() => _ThemeScreenState();
}

class _ThemeScreenState extends State<ThemeScreen> {
  final SettingsService _settingsService = getIt<SettingsService>();

  Future<void> _selectAppIcon(String key, String displayName) async {
    await _settingsService.setAppIcon(key);
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Zmieniono ikonę aplikacji na: $displayName (zmiana na ekranie głównym może potrwać kilka sekund)',
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Widget _buildIconRadio({
    required String value,
    required String groupValue,
    required String displayName,
    required Color activeColor,
    required Widget badge,
  }) {
    return ExcludeFocus(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          badge,
          const SizedBox(width: 4),
          Radio<String>(
            value: value,
            groupValue: groupValue,
            activeColor: activeColor,
            onChanged: (val) {
              if (val != null) {
                _selectAppIcon(val, displayName);
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Motywy'),
        centerTitle: true,
      ),
      body: SettingsListenable(
        builder: (context, box, _) {
          final palette = AppPalette.of(context);
          final uiStyle = _settingsService.uiStyle;
          final appIcon = _settingsService.appIcon;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SettingsSection(
                  title: 'Styl interfejsu',
                  items: [
                    SettingsItem(
                      icon: Icons.movie_filter_outlined,
                      title: 'Netflix',
                      subtitle:
                          'Ciemny motyw kinowy z czerwonymi akcentami',
                      onTap: () {
                        setState(() {
                          _settingsService.setUiStyle('netflix');
                        });
                      },
                      trailing: ExcludeFocus(
                        child: Radio<String>(
                          value: 'netflix',
                          groupValue: uiStyle,
                          activeColor: palette.accent,
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _settingsService.setUiStyle(val);
                              });
                            }
                          },
                        ),
                      ),
                    ),
                    SettingsItem(
                      icon: Icons.contrast_rounded,
                      title: 'Noir',
                      subtitle:
                          'Czysty interfejs w odcieniach czerni, szarości i bieli',
                      onTap: () {
                        setState(() {
                          _settingsService.setUiStyle('noir');
                        });
                      },
                      trailing: ExcludeFocus(
                        child: Radio<String>(
                          value: 'noir',
                          groupValue: uiStyle,
                          activeColor: palette.accent,
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _settingsService.setUiStyle(val);
                              });
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SettingsSection(
                  title: 'Ikona aplikacji',
                  items: [
                    SettingsItem(
                      icon: Icons.apps_rounded,
                      title: 'PureVideo',
                      subtitle: 'Domyślna czerwona ikona',
                      onTap: () => _selectAppIcon('default', 'PureVideo'),
                      trailing: _buildIconRadio(
                        value: 'default',
                        groupValue: appIcon,
                        displayName: 'PureVideo',
                        activeColor: palette.accent,
                        badge: const PureVideoMark(
                          size: 36,
                          withDarkTile: true,
                          forceNoir: false,
                        ),
                      ),
                    ),
                    SettingsItem(
                      icon: Icons.apps_rounded,
                      title: 'Noir',
                      subtitle: 'Ciemnoszara ikona',
                      onTap: () => _selectAppIcon('noir', 'Noir'),
                      trailing: _buildIconRadio(
                        value: 'noir',
                        groupValue: appIcon,
                        displayName: 'Noir',
                        activeColor: palette.accent,
                        badge: const PureVideoMark(
                          size: 36,
                          withDarkTile: true,
                          forceNoir: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
