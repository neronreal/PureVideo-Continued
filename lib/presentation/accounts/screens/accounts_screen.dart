import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:purevideo/core/services/settings_service.dart';
import 'package:purevideo/core/services/webview_service.dart';
import 'package:purevideo/core/utils/supported_enum.dart';
import 'package:purevideo/data/models/movie_model.dart';
import 'package:purevideo/di/injection_container.dart';
import 'package:purevideo/presentation/accounts/bloc/accounts_bloc.dart';
import 'package:purevideo/presentation/accounts/bloc/accounts_event.dart';
import 'package:purevideo/presentation/accounts/bloc/accounts_state.dart';
import 'package:purevideo/presentation/global/widgets/error_view.dart';
import 'package:purevideo/presentation/global/widgets/poster_image.dart';
import 'package:purevideo/presentation/global/widgets/tv_focusable.dart';
import 'package:purevideo/presentation/settings/widgets/settings_listenable.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  static const _activeServices = [
    SupportedService.obejrzyjto,
    SupportedService.ekino,
    SupportedService.docchi,
    SupportedService.bajeczki,
  ];

  Widget _buildServiceLogo(SupportedService service) {
    return SizedBox(
      width: 40,
      height: 32,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: PosterImage(
          url: service.image,
          headers: MovieModel.buildImageHeaders(service, service.image),
          title: service.displayName,
          fit: BoxFit.contain,
          alignment: Alignment.center,
          decodeWidth: 160,
        ),
      ),
    );
  }

  static String _formatClock(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  void _showServiceStatusSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141418),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => const _ServiceStatusSheet(services: _activeServices),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsService = getIt<SettingsService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Konta')),
      body: SettingsListenable(
        builder: (context, _, __) => BlocBuilder<AccountsBloc, AccountsState>(
        builder: (context, state) {
          final visibleAccounts = Map.fromEntries(
            state.accounts.entries
                .where((e) => !e.key.isExtraSource && !e.key.isRetired),
          );
          final availableServices = _activeServices
              .where((s) => !visibleAccounts.containsKey(s))
              .toList();

          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final service in availableServices) ...[
                    Builder(
                      builder: (context) {
                        final isPasswordless =
                            service.loginRequiredFields.isEmpty;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: TvFocusable(
                            borderRadius: BorderRadius.circular(12),
                            focusScale: 1.01,
                            onTap: () {
                              if (isPasswordless) {
                                context.read<AccountsBloc>().add(
                                      SignInRequested(
                                        service: service,
                                        fields: const {'anonymous': 'true'},
                                      ),
                                    );
                              } else {
                                context.pushNamed(
                                  'login',
                                  pathParameters: {'service': service.name},
                                );
                              }
                            },
                            child: Card(
                              margin: EdgeInsets.zero,
                              child: ListTile(
                                leading: _buildServiceLogo(service),
                                title: Text(service.displayName),
                                subtitle: isPasswordless
                                    ? const Text(
                                        'Dostęp publiczny • dotknij aby włączyć (bez hasła)',
                                        style: TextStyle(fontSize: 12),
                                      )
                                    : null,
                                trailing: Icon(
                                  isPasswordless
                                      ? Icons.power_settings_new
                                      : Icons.login,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                  Builder(
                    builder: (context) {
                      if (state is AccountsLoading) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }

                      if (state is AccountsError) {
                        return ErrorView(
                          message: state.message,
                          onRetry: () {
                            context.read<AccountsBloc>().add(
                                  const LoadAccountsRequested(),
                                );
                          },
                        );
                      }

                      if (state is AccountsLoaded) {
                        if (visibleAccounts.isEmpty) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: Text(
                                'Brak aktywnych kont. Dodaj lub włącz źródło powyżej.',
                              ),
                            ),
                          );
                        }

                        return Column(
                          children: visibleAccounts.entries.map((account) {
                            final service = account.key;
                            final isPasswordless =
                                service.loginRequiredFields.isEmpty;
                            final loginLabel = account.value.fields.entries
                                .firstWhere(
                                  (element) =>
                                      element.key == 'login' ||
                                      element.key == 'email',
                                  orElse: () => MapEntry(
                                    'login',
                                    isPasswordless
                                        ? 'Dostęp publiczny'
                                        : 'Gość',
                                  ),
                                )
                                .value;
                            final pausedUntil =
                                settingsService.getServicePausedUntil(service);
                            final isPaused = pausedUntil != null;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: TvFocusable(
                                borderRadius: BorderRadius.circular(12),
                                focusScale: 1.01,
                                onTap: () {
                                  if (isPaused) {
                                    settingsService.resumeService(service);
                                    return;
                                  }
                                  context.read<AccountsBloc>().add(
                                        SignOutRequested(service),
                                      );
                                },
                                child: Card(
                                  margin: EdgeInsets.zero,
                                  child: ListTile(
                                    leading: _buildServiceLogo(service),
                                    title: Text(loginLabel),
                                    subtitle: Text(
                                      isPaused
                                          ? '${service.displayName} • wstrzymany do ${_formatClock(pausedUntil)} (dotknij, aby włączyć)'
                                          : isPasswordless
                                              ? '${service.displayName} • kliknij, aby wyłączyć'
                                              : '${service.displayName} • kliknij, aby wylogować',
                                    ),
                                    trailing: Icon(
                                      isPaused
                                          ? Icons.play_circle_outline
                                          : isPasswordless
                                              ? Icons.visibility_off_outlined
                                              : Icons.delete_outline,
                                      color: isPaused ? Colors.amberAccent : null,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      }

                      return const Center(
                        child: Text('Nieoczekiwany błąd. Spróbuj ponownie.'),
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  TvFocusable(
                    borderRadius: BorderRadius.circular(12),
                    focusScale: 1.01,
                    onTap: () => _showServiceStatusSheet(context),
                    child: const Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        leading: SizedBox(
                          width: 40,
                          height: 32,
                          child: Icon(
                            Icons.speed_rounded,
                            color: Colors.white70,
                            size: 24,
                          ),
                        ),
                        title: Text('Sprawdź status serwisów'),
                        trailing: Icon(Icons.chevron_right_rounded),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        ),
      ),
    );
  }
}

class _ServiceCheckResult {
  final bool loading;
  final bool ok;
  final bool slow;
  final int? latencyMs;
  final String statusText;

  const _ServiceCheckResult({
    this.loading = false,
    this.ok = false,
    this.slow = false,
    this.latencyMs,
    this.statusText = '',
  });
}

class _ServiceStatusSheet extends StatefulWidget {
  final List<SupportedService> services;

  const _ServiceStatusSheet({required this.services});

  @override
  State<_ServiceStatusSheet> createState() => _ServiceStatusSheetState();
}

class _ServiceStatusSheetState extends State<_ServiceStatusSheet> {
  final SettingsService _settingsService = getIt<SettingsService>();
  final Map<SupportedService, _ServiceCheckResult> _results = {};
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _runChecks();
  }

  Future<void> _runChecks() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      for (final s in widget.services) {
        _results[s] = const _ServiceCheckResult(
          loading: true,
          statusText: 'Sprawdzanie...',
        );
      }
    });

    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 7),
      followRedirects: true,
      validateStatus: (_) => true,
      headers: {
        'User-Agent': WebViewService.cleanUserAgent,
      },
    ));

    await Future.wait(widget.services.map((service) async {
      final sw = Stopwatch()..start();
      try {
        Response<dynamic> resp;
        switch (service) {
          case SupportedService.obejrzyjto:
            resp = await dio.get(
              'https://obejrzyj.to/api/v1/titles?perPage=1',
              options: Options(headers: {
                'Referer': 'https://www.obejrzyj.to/',
                'Accept': 'application/json',
              }),
            );
          case SupportedService.ekino:
            resp = await dio.get('https://ekino.ws/');
          case SupportedService.docchi:
            resp = await dio.get(
              'https://api.docchi.pl/v1/episodes/latest',
              options: Options(headers: {
                'Referer': 'https://docchi.pl/',
                'Accept': 'application/json',
              }),
            );
          case SupportedService.bajeczki:
            resp = await dio.post(
              'https://api.bajeczki24.pl/radar/v1/multi-search',
              data: {
                'queries': [
                  {'indexUid': 'movies-v2', 'q': '', 'limit': 1},
                ],
              },
              options: Options(headers: {
                'Content-Type': 'application/json',
                'Authorization':
                    'Bearer 118b6cd0fd246c02d4fe6465a1e5c16d7ce09fb67935180da44a060db68855c2',
                'Origin': 'https://bajeczki24.pl',
                'Referer': 'https://bajeczki24.pl/',
              }),
            );
          default:
            return;
        }
        sw.stop();
        final ms = sw.elapsedMilliseconds;
        final code = resp.statusCode ?? 0;
        final ok = code >= 200 && code < 400;
        final slow = ok && ms >= 3000;
        if (!mounted) return;
        setState(() {
          _results[service] = _ServiceCheckResult(
            ok: ok,
            slow: slow,
            latencyMs: ms,
            statusText: !ok
                ? 'Błąd HTTP $code'
                : (slow ? '$ms ms • Wolno' : '$ms ms • OK'),
          );
        });
      } on DioException catch (e) {
        sw.stop();
        final isTimeout = e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.sendTimeout;
        if (!mounted) return;
        setState(() {
          _results[service] = _ServiceCheckResult(
            ok: false,
            latencyMs: sw.elapsedMilliseconds,
            statusText: isTimeout ? 'Timeout' : 'Brak odpowiedzi',
          );
        });
      } catch (_) {
        sw.stop();
        if (!mounted) return;
        setState(() {
          _results[service] = const _ServiceCheckResult(
            ok: false,
            statusText: 'Błąd połączenia',
          );
        });
      }
    }));

    if (mounted) {
      setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
        child: SettingsListenable(
          builder: (context, _, __) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.speed_rounded, color: Colors.white70),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Status serwisów',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sprawdź ponownie',
                    onPressed: _checking ? null : _runChecks,
                    icon: const Icon(Icons.refresh_rounded,
                        color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final service in widget.services) ...[
                Builder(builder: (context) {
                  final res = _results[service] ??
                      const _ServiceCheckResult(loading: true);
                  final pausedUntil =
                      _settingsService.getServicePausedUntil(service);
                  final isPaused = pausedUntil != null;
                  final Color dotColor = res.loading
                      ? Colors.white38
                      : !res.ok
                          ? const Color(0xFFE50914)
                          : (res.slow
                              ? Colors.amberAccent
                              : const Color(0xFF46D369));
                  final showPauseBtn =
                      !isPaused && !res.loading && (!res.ok || res.slow);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F1F25),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                service.displayName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isPaused
                                    ? 'Wstrzymany do ${AccountsScreen._formatClock(pausedUntil)}'
                                    : res.statusText,
                                style: TextStyle(
                                  color: isPaused
                                      ? Colors.amberAccent
                                      : Colors.white60,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isPaused)
                          TextButton(
                            onPressed: () {
                              _settingsService.resumeService(service);
                            },
                            child: const Text('Włącz'),
                          )
                        else if (showPauseBtn)
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFE50914),
                            ),
                            onPressed: () {
                              _settingsService.pauseServiceFor(
                                service,
                                const Duration(hours: 1),
                              );
                            },
                            child: const Text('Wyłącz na 1h'),
                          ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
