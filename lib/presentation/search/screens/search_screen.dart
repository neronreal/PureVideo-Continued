import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:purevideo/core/utils/tv_nav_controller.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:purevideo/core/services/merg_service.dart';
import 'package:purevideo/core/services/settings_service.dart';
import 'package:purevideo/core/utils/device_utils.dart';
import 'package:purevideo/data/models/movie_model.dart';
import 'package:purevideo/di/injection_container.dart';
import 'package:purevideo/core/theme/app_palette.dart';
import 'package:purevideo/presentation/global/widgets/error_view.dart';
import 'package:purevideo/presentation/global/widgets/poster_image.dart';
import 'package:purevideo/presentation/global/widgets/purevideo_logo.dart';
import 'package:purevideo/presentation/global/widgets/tv_focusable.dart';
import 'package:purevideo/presentation/search/bloc/search_block.dart';
import 'package:purevideo/presentation/search/bloc/search_event.dart';
import 'package:purevideo/presentation/search/bloc/search_state.dart';

Color get _kNetflixRed => AppPalette.current.accent;

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isWide = DeviceUtils.isWideLayout(context);
    return Scaffold(
      backgroundColor: AppPalette.of(context).background,
      appBar: isWide
          ? null
          : AppBar(title: const Text('Szukaj'), centerTitle: true),
      body: BlocProvider(
        create: (context) => SearchBloc(),
        child: const SearchScreenContent(),
      ),
    );
  }
}

class SearchMovieTile extends StatelessWidget {
  final MovieModel movie;

  const SearchMovieTile({super.key, required this.movie});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final radius = BorderRadius.circular(palette.isNoir ? 14 : 8);
    return RepaintBoundary(
      child: TvFocusable(
        borderRadius: radius,
        onTap: () => context.pushNamed(
          'movie_details_plain',
          extra: movie,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: palette.isNoir ? palette.card : null,
            borderRadius: radius,
            border: palette.isNoir
                ? Border.all(
                    color: Colors.white.withAlpha(18),
                    width: 0.9,
                  )
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              PosterImage(
                url: movie.imageUrl,
                headers: movie.imageHeaders,
                fallbacks: movie.fallbackPosterCandidates,
                decodeWidth: 280,
                title: movie.title,
              ),
            const Positioned(
              top: 6,
              left: 6,
              child: PureVideoPosterBadge(size: 12),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(6, 18, 6, 6),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black87],
                  ),
                ),
                child: Text(
                  movie.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SearchScreenContent extends StatefulWidget {
  const SearchScreenContent({super.key});

  @override
  State<SearchScreenContent> createState() => _SearchScreenContentState();
}

class _SearchScreenContentState extends State<SearchScreenContent>
    with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  final TvNavController _tvNav = TvNavController.instance;
  late final List<MovieModel> _suggested;
  Timer? _debounce;
  double _prevBottomInset = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final merged = getIt<MergeService>().getMovies;
    _suggested = (merged.isNotEmpty
            ? merged
            : getIt<SettingsService>().getCachedHomeMovies())
        .take(24)
        .toList();
    _tvNav.searchInputNode.onKeyEvent = _onSearchInputKey;
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (!mounted) return;
    final bottomInset = View.maybeOf(context)?.viewInsets.bottom ?? 0.0;
    if (_prevBottomInset > 0 &&
        bottomInset == 0 &&
        !DeviceUtils.isWideLayout(context)) {
      if (_tvNav.searchInputNode.hasFocus) {
        _tvNav.searchInputNode.unfocus();
      }
    }
    _prevBottomInset = bottomInset;
  }

  KeyEventResult _onSearchInputKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (!DeviceUtils.isWideLayout(context)) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _tvNav.focusActiveTopNav(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      FocusScope.of(context).focusInDirection(TraversalDirection.down);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      final sel = _searchController.selection;
      if (_searchController.text.isEmpty ||
          (sel.isValid && sel.extentOffset >= _searchController.text.length)) {
        if (_tvNav.searchButtonNode.canRequestFocus) {
          _tvNav.searchButtonNode.requestFocus();
          return KeyEventResult.handled;
        }
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tvNav.searchInputNode.onKeyEvent = null;
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch() {
    _debounce?.cancel();
    if (!DeviceUtils.isWideLayout(context) && _tvNav.searchInputNode.hasFocus) {
      _tvNav.searchInputNode.unfocus();
    }
    final query = _searchController.text.trim();
    if (query.isNotEmpty) {
      context.read<SearchBloc>().add(SearchRequested(query));
    }
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      context.read<SearchBloc>().add(const SearchCleared());
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 550), () {
      if (mounted && _searchController.text.trim().length >= 2) {
        context
            .read<SearchBloc>()
            .add(SearchRequested(_searchController.text.trim()));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final suggested = _suggested;
    final isWide = DeviceUtils.isWideLayout(context);
    final width = MediaQuery.sizeOf(context).width;
    final int crossAxisCount =
        width > 1100 ? 6 : (width > 760 ? 5 : (width > 560 ? 4 : 3));
    final hPad = isWide ? 28.0 : 16.0;

    return BlocBuilder<SearchBloc, SearchState>(
      builder: (context, state) {
        return CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                hPad,
                isWide ? 14.0 : 16.0,
                hPad,
                18.0,
              ),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppPalette.current.isNoir
                              ? AppPalette.noir.card
                              : const Color(0xFF1A1A20),
                          borderRadius: BorderRadius.circular(
                              AppPalette.current.isNoir ? 16 : 12),
                          border: Border.all(
                            color: AppPalette.current.isNoir
                                ? Colors.white.withAlpha(24)
                                : Colors.white12,
                          ),
                        ),
                        child: TextField(
                          focusNode: _tvNav.searchInputNode,
                          controller: _searchController,
                          autofocus: false,
                          textInputAction: TextInputAction.search,
                          onChanged: _onSearchChanged,
                          onSubmitted: (_) => _submitSearch(),
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Szukaj filmów...',
                            hintStyle: const TextStyle(
                                color: Colors.white54, fontSize: 14),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: Colors.white70,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 14),
                            suffixIconConstraints: const BoxConstraints(
                              minWidth: 0,
                              minHeight: 0,
                            ),
                            suffixIcon: ValueListenableBuilder<TextEditingValue>(
                              valueListenable: _searchController,
                              builder: (_, val, __) {
                                if (val.text.isEmpty) {
                                  return const SizedBox.shrink();
                                }
                                return IconButton(
                                  icon: const Icon(Icons.clear,
                                      color: Colors.white70),
                                  onPressed: () {
                                    _searchController.clear();
                                    _onSearchChanged('');
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    TvFocusable(
                      focusNode: _tvNav.searchButtonNode,
                      borderRadius: BorderRadius.circular(
                          AppPalette.current.isNoir ? 16 : 12),
                      focusScale: 1.04,
                      onTap: _submitSearch,
                      child: Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: _kNetflixRed,
                          borderRadius: BorderRadius.circular(
                              AppPalette.current.isNoir ? 16 : 12),
                        ),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.search,
                                color: AppPalette.current.onAccent, size: 20),
                            const SizedBox(width: 6),
                            Text(
                              'Szukaj',
                              style: TextStyle(
                                color: AppPalette.current.onAccent,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (state is SearchInitial) ...[
              if (suggested.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'Wpisz tytuł, aby wyszukać filmy i seriale z dostępnymi linkami',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                )
              else ...[
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 12),
                  sliver: const SliverToBoxAdapter(
                    child: Text(
                      'Polecane i popularne w PureVideo',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 28),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      childAspectRatio: 0.67,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) =>
                          SearchMovieTile(movie: suggested[index]),
                      childCount: suggested.length,
                    ),
                  ),
                ),
              ],
            ] else if (state is SearchLoading) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(38),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: _kNetflixRed),
                      const SizedBox(height: 14),
                      const Text(
                        'Wyszukiwanie tytułów z aktywnymi linkami...',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ] else if (state is SearchLoaded) ...[
              if (state.results.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'Brak tytułów z aktywnymi linkami dla podanej frazy',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 28),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      childAspectRatio: 0.67,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) =>
                          SearchMovieTile(movie: state.results[index]),
                      childCount: state.results.length,
                    ),
                  ),
                ),
            ] else if (state is SearchError) ...[
              SliverToBoxAdapter(
                child: ErrorView(
                  message: state.message,
                  onRetry: _submitSearch,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
