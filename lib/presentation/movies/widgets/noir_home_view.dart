import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:purevideo/core/services/settings_service.dart';
import 'package:purevideo/core/services/watched_service.dart';
import 'package:purevideo/core/theme/app_palette.dart';
import 'package:purevideo/core/utils/supported_enum.dart';
import 'package:purevideo/data/models/movie_model.dart';
import 'package:purevideo/data/models/watched_model.dart';
import 'package:purevideo/di/injection_container.dart';
import 'package:purevideo/presentation/global/widgets/poster_image.dart';
import 'package:purevideo/presentation/global/widgets/purevideo_logo.dart';
import 'package:purevideo/presentation/profile/widgets/profile_avatar.dart';

class NoirHomeView extends StatefulWidget {
  final List<MovieModel> featuredPool;
  final List<MovieModel> myList;
  final List<MapEntry<String, List<MovieModel>>> groupedEntries;
  final String activeFilter; // 'all', 'movies', 'series', 'myList'
  final ValueChanged<String> onSelectFilter;
  final Future<void> Function() onRefresh;
  final ScrollController scrollController;

  const NoirHomeView({
    super.key,
    required this.featuredPool,
    required this.myList,
    required this.groupedEntries,
    required this.activeFilter,
    required this.onSelectFilter,
    required this.onRefresh,
    required this.scrollController,
  });

  @override
  State<NoirHomeView> createState() => _NoirHomeViewState();
}

class _NoirHomeViewState extends State<NoirHomeView> {
  final SettingsService _settingsService = getIt<SettingsService>();
  final WatchedService _watchedService = getIt<WatchedService>();
  late final PageController _pageController;
  int _activePage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.86);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool _isSeriesMovie(MovieModel movie) {
    return movie.services.any((s) {
      final cat = (s.category ?? '').toLowerCase();
      final url = s.url.toLowerCase();
      return cat.contains('serial') ||
          url.contains('/s/') ||
          url.contains('/serie/') ||
          url.contains('serial');
    });
  }

  String _typeLabel(MovieModel movie) {
    final type = WatchedService.classifyMovieModel(movie);
    return switch (type) {
      WatchedMediaType.anime => 'ANIME',
      WatchedMediaType.series => 'SERIAL',
      WatchedMediaType.movie => 'FILM',
    };
  }

  void _openDetails(BuildContext context, MovieModel movie) {
    context.pushNamed('movie_details_plain', extra: movie);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.noir;
    final topPad = MediaQuery.paddingOf(context).top;
    final featured = widget.featuredPool.take(6).toList();
    final safeIdx =
        featured.isEmpty ? 0 : _activePage.clamp(0, featured.length - 1);
    final activeMovie = featured.isNotEmpty ? featured[safeIdx] : null;
    final inMyList =
        activeMovie != null && _settingsService.isInMyList(activeMovie);

    return Scaffold(
      backgroundColor: palette.background,
      body: RefreshIndicator(
        color: Colors.white,
        backgroundColor: palette.card,
        onRefresh: widget.onRefresh,
        child: CustomScrollView(
          controller: widget.scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Minimalist top bar (XTB-inspired: circular icon | centered title | circular avatar)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, topPad + 12, 16, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _NoirCircleButton(
                      icon: Icons.search_rounded,
                      onTap: () => context.go('/search'),
                    ),
                    const PureVideoWordmark(height: 22),
                    GestureDetector(
                      onTap: () => context.pushNamed('profile'),
                      child: Container(
                        width: 40,
                        height: 40,
                        padding: const EdgeInsets.all(1.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: palette.card,
                          border: Border.all(
                            color: Colors.white.withAlpha(26),
                            width: 1,
                          ),
                        ),
                        child: const ProfileAvatar(size: 36),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Swipeable featured card carousel with peek + dots
            if (featured.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 224,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: featured.length,
                    onPageChanged: (idx) {
                      if (idx != _activePage) {
                        setState(() => _activePage = idx);
                      }
                    },
                    itemBuilder: (context, idx) {
                      final movie = featured[idx];
                      final isActive = idx == safeIdx;
                      final sourceLabel = movie.services.isNotEmpty
                          ? movie.services.first.service.displayName
                          : '';
                      final isSeries = _isSeriesMovie(movie);

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: GestureDetector(
                          onTap: () => _openDetails(context, movie),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            decoration: BoxDecoration(
                              color: palette.card,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isActive
                                    ? Colors.white.withAlpha(46)
                                    : Colors.white.withAlpha(16),
                                width: isActive ? 1.2 : 1.0,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                PosterImage(
                                  url: movie.imageUrl,
                                  headers: movie.imageHeaders,
                                  fallbacks: movie.fallbackPosterCandidates,
                                  title: movie.title,
                                ),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.black.withAlpha(35),
                                        Colors.black.withAlpha(110),
                                        const Color(0xF00D0D10),
                                      ],
                                      stops: const [0.0, 0.5, 1.0],
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 14,
                                  left: 14,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withAlpha(170),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.white.withAlpha(34),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Text(
                                      _typeLabel(movie),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.0,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 16,
                                  right: 16,
                                  bottom: 16,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        movie.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          height: 1.12,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        [
                                          isSeries ? 'Serial' : 'Film',
                                          if (sourceLabel.isNotEmpty)
                                            sourceLabel,
                                        ].join(' • '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white60,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Pagination dots (matching XTB card indicator)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 14, bottom: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(featured.length, (i) {
                      final active = i == safeIdx;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 8 : 6,
                        height: active ? 8 : 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: active ? Colors.white : Colors.white24,
                        ),
                      );
                    }),
                  ),
                ),
              ),

              // Square-rounded action buttons (XTB-inspired: white primary + dark secondary)
              if (activeMovie != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _NoirActionTile(
                          icon: Icons.play_arrow_rounded,
                          label: 'Odtwórz',
                          isPrimary: true,
                          onTap: () => _openDetails(context, activeMovie),
                        ),
                        _NoirActionTile(
                          icon: inMyList
                              ? Icons.check_rounded
                              : Icons.add_rounded,
                          label: 'Planowane',
                          isPrimary: false,
                          activeBorder: inMyList,
                          onTap: () {
                            _settingsService.toggleMyList(activeMovie);
                            setState(() {});
                          },
                        ),
                        _NoirActionTile(
                          icon: Icons.info_outline_rounded,
                          label: 'Więcej',
                          isPrimary: false,
                          onTap: () => _openDetails(context, activeMovie),
                        ),
                      ],
                    ),
                  ),
                ),
            ],

            // Subtle hairline divider + clean filter pills
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: Colors.white.withAlpha(18),
                    ),
                    const SizedBox(height: 16),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _NoirFilterPill(
                            label: 'Wszystko',
                            selected: widget.activeFilter == 'all',
                            onTap: () => widget.onSelectFilter('all'),
                          ),
                          const SizedBox(width: 8),
                          _NoirFilterPill(
                            label: 'Filmy',
                            selected: widget.activeFilter == 'movies',
                            onTap: () => widget.onSelectFilter('movies'),
                          ),
                          const SizedBox(width: 8),
                          _NoirFilterPill(
                            label: 'Seriale',
                            selected: widget.activeFilter == 'series',
                            onTap: () => widget.onSelectFilter('series'),
                          ),
                          const SizedBox(width: 8),
                          _NoirFilterPill(
                            label: 'Planowane',
                            selected: widget.activeFilter == 'myList',
                            onTap: () => widget.onSelectFilter('myList'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Continue Watching section
            SliverToBoxAdapter(
              child: StreamBuilder<List<WatchedMovieModel>>(
                stream: _watchedService.watchedStream,
                builder: (context, snapshot) {
                  final list = _watchedService.getContinueWatching();
                  if (list.isEmpty) return const SizedBox.shrink();
                  return _buildContinueSection(context, list);
                },
              ),
            ),

            // Planowane strip
            if (widget.myList.isNotEmpty)
              SliverToBoxAdapter(
                child: _buildCategoryStrip(
                  context,
                  title: 'Planowane',
                  movies: widget.myList,
                ),
              ),

            // Category strips
            SliverList.builder(
              itemCount: widget.groupedEntries.length,
              itemBuilder: (context, idx) {
                final entry = widget.groupedEntries[idx];
                return _buildCategoryStrip(
                  context,
                  title: entry.key,
                  movies: entry.value,
                );
              },
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ),
      ),
    );
  }

  Widget _buildContinueSection(
    BuildContext context,
    List<WatchedMovieModel> items,
  ) {
    final palette = AppPalette.noir;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 18, 16, 10),
          child: Text(
            'Kontynuuj oglądanie',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ),
        SizedBox(
          height: 196,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, idx) {
              final item = items[idx];
              final movie = item.toMovieModel();
              final target = _watchedService.getResumeTarget(item);
              final watchedSec = item.watchedTime;
              final progress =
                  target?.progress ?? _watchedService.getProgress(item);
              final subtitle = target != null
                  ? 'S${target.seasonNumber}:E${target.episodeNumber}'
                  : '${(watchedSec ~/ 60) > 0 ? (watchedSec ~/ 60) : 1} min';

              return SizedBox(
                width: 122,
                child: GestureDetector(
                  onTap: () => _openDetails(context, movie),
                  child: Container(
                    decoration: BoxDecoration(
                      color: palette.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withAlpha(18),
                        width: 0.9,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              PosterImage(
                                url: movie.imageUrl,
                                headers: movie.imageHeaders,
                                fallbacks: movie.fallbackPosterCandidates,
                                title: movie.title,
                              ),
                              Positioned(
                                top: 5,
                                right: 5,
                                child: GestureDetector(
                                  onTap: () => _watchedService
                                      .hideFromContinueWatching(item.movie),
                                  child: Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withAlpha(185),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      color: Colors.white70,
                                      size: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        LinearProgressIndicator(
                          value: progress.clamp(0.0, 1.0),
                          minHeight: 2.5,
                          backgroundColor: Colors.white12,
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  movie.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                subtitle,
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryStrip(
    BuildContext context, {
    required String title,
    required List<MovieModel> movies,
  }) {
    final palette = AppPalette.noir;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ),
        SizedBox(
          height: 186,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: movies.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, idx) {
              final movie = movies[idx];
              return SizedBox(
                width: 120,
                child: GestureDetector(
                  onTap: () => _openDetails(context, movie),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: palette.card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withAlpha(18),
                              width: 0.9,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: PosterImage(
                            url: movie.imageUrl,
                            headers: movie.imageHeaders,
                            fallbacks: movie.fallbackPosterCandidates,
                            title: movie.title,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        movie.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _NoirCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _NoirCircleButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppPalette.noir.card,
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withAlpha(28),
            width: 1,
          ),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class _NoirActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isPrimary;
  final bool activeBorder;
  final VoidCallback onTap;

  const _NoirActionTile({
    required this.icon,
    required this.label,
    required this.isPrimary,
    this.activeBorder = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isPrimary ? Colors.white : AppPalette.noir.elevated;
    final fgColor = isPrimary ? const Color(0xFF0B0B0D) : Colors.white;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16),
              border: isPrimary
                  ? null
                  : Border.all(
                      color: activeBorder
                          ? Colors.white.withAlpha(110)
                          : Colors.white.withAlpha(22),
                      width: activeBorder ? 1.2 : 0.9,
                    ),
            ),
            child: Icon(icon, color: fgColor, size: isPrimary ? 30 : 24),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoirFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NoirFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? Colors.white : AppPalette.noir.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? Colors.white : Colors.white.withAlpha(22),
            width: 0.9,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFF0B0B0D) : Colors.white70,
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
