import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:purevideo/core/services/settings_service.dart';
import 'package:purevideo/core/services/watched_service.dart';
import 'package:purevideo/core/utils/device_utils.dart';
import 'package:purevideo/data/models/movie_model.dart';
import 'package:purevideo/data/models/watched_model.dart';
import 'package:purevideo/di/injection_container.dart';
import 'package:purevideo/presentation/global/widgets/poster_image.dart';
import 'package:purevideo/presentation/global/widgets/purevideo_logo.dart';
import 'package:purevideo/presentation/global/widgets/tv_focusable.dart';
import 'package:purevideo/presentation/profile/widgets/profile_library_helper.dart';
import 'package:purevideo/presentation/settings/widgets/settings_listenable.dart';

class ProfileCategoryScreen extends StatefulWidget {
  final WatchedMediaType? mediaType;
  final String? listType;

  const ProfileCategoryScreen({
    super.key,
    this.mediaType,
    this.listType,
  });

  @override
  State<ProfileCategoryScreen> createState() => _ProfileCategoryScreenState();
}

class _ProfileCategoryScreenState extends State<ProfileCategoryScreen> {
  WatchStatus? _statusFilter;
  bool _plannedSelected = false;

  bool get _isCustomList =>
      widget.listType == 'favorites' || widget.listType == 'planned';

  String get _title {
    if (widget.listType == 'favorites') return 'Ulubione';
    if (widget.listType == 'planned') return 'Planowane';
    return switch (widget.mediaType ?? WatchedMediaType.movie) {
      WatchedMediaType.movie => 'Filmy',
      WatchedMediaType.series => 'Seriale',
      WatchedMediaType.anime => 'Anime',
    };
  }

  IconData get _emptyIcon {
    if (widget.listType == 'favorites') return Icons.favorite_border_rounded;
    if (widget.listType == 'planned') return Icons.bookmark_border_rounded;
    return switch (widget.mediaType ?? WatchedMediaType.movie) {
      WatchedMediaType.movie => Icons.movie_outlined,
      WatchedMediaType.series => Icons.tv_rounded,
      WatchedMediaType.anime => Icons.auto_awesome_outlined,
    };
  }

  String get _emptyText {
    if (widget.listType == 'favorites') return 'Brak ulubionych tytułów';
    if (widget.listType == 'planned') return 'Brak planowanych tytułów';
    return 'Brak obejrzanych w kategorii $_title';
  }

  @override
  Widget build(BuildContext context) {
    final watchedService = getIt<WatchedService>();
    final settingsService = getIt<SettingsService>();
    final width = MediaQuery.sizeOf(context).width;
    final bool isWide = DeviceUtils.isWideLayout(context);
    final double hPad = isWide ? 32 : 16;
    final int crossAxisCount =
        width > 1100 ? 6 : (width > 760 ? 5 : (width > 560 ? 4 : 3));

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0D),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(
          _title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 21,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SettingsListenable(
          builder: (context, _, __) {
            if (_isCustomList) {
              final List<MovieModel> movies = widget.listType == 'favorites'
                  ? settingsService.getFavorites()
                  : settingsService.getMyList();
              if (movies.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_emptyIcon, color: Colors.white38, size: 60),
                      const SizedBox(height: 12),
                      Text(
                        _emptyText,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15.5,
                        ),
                      ),
                    ],
                  ),
                );
              }
              return GridView.builder(
                padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 24),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  childAspectRatio: 0.62,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 12,
                ),
                itemCount: movies.length,
                itemBuilder: (context, index) {
                  final movie = movies[index];
                  return TvFocusable(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => context.pushNamed(
                      'movie_details_plain',
                      extra: movie,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                PosterImage(
                                  url: movie.imageUrl,
                                  headers: movie.imageHeaders,
                                  fallbacks: movie.fallbackPosterCandidates,
                                  title: movie.title,
                                ),
                                Container(color: Colors.black26),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          movie.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            }
            return StreamBuilder<List<WatchedMovieModel>>(
              stream: watchedService.watchedStream,
              builder: (context, snapshot) {
                final allInCategory = buildProfileLibrary(
                  allWatched: snapshot.data ?? watchedService.getAll(),
                  settingsService: settingsService,
                  watchedService: watchedService,
                ).where((e) => e.mediaType == widget.mediaType).toList();
                final plannedInCategory = settingsService
                    .getMyList()
                    .where((m) =>
                        WatchedService.classifyMovieModel(m) == widget.mediaType)
                    .toList();

              if (allInCategory.isEmpty && plannedInCategory.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_emptyIcon, color: Colors.white38, size: 60),
                      const SizedBox(height: 12),
                      Text(
                        'Brak obejrzanych w kategorii $_title',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 15.5),
                      ),
                    ],
                  ),
                );
              }

              final items = _statusFilter == null
                  ? allInCategory
                  : allInCategory
                      .where((e) => e.status == _statusFilter)
                      .toList();

              final watchingCount = allInCategory
                  .where((e) => e.status == WatchStatus.watching)
                  .length;
              final completedCount = allInCategory
                  .where((e) => e.status == WatchStatus.completed)
                  .length;
              final onHoldCount = allInCategory
                  .where((e) => e.status == WatchStatus.onHold)
                  .length;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 6),
                    child: Row(
                      children: [
                        _StatusChip(
                          label: 'Wszystkie (${allInCategory.length})',
                          selected: !_plannedSelected && _statusFilter == null,
                          onTap: () => setState(() {
                            _plannedSelected = false;
                            _statusFilter = null;
                          }),
                        ),
                        const SizedBox(width: 8),
                        _StatusChip(
                          label: 'Oglądane ($watchingCount)',
                          selected: !_plannedSelected &&
                              _statusFilter == WatchStatus.watching,
                          onTap: () => setState(() {
                            _plannedSelected = false;
                            _statusFilter = WatchStatus.watching;
                          }),
                        ),
                        const SizedBox(width: 8),
                        _StatusChip(
                          label: 'Ukończone ($completedCount)',
                          selected: !_plannedSelected &&
                              _statusFilter == WatchStatus.completed,
                          onTap: () => setState(() {
                            _plannedSelected = false;
                            _statusFilter = WatchStatus.completed;
                          }),
                        ),
                        const SizedBox(width: 8),
                        _StatusChip(
                          label: 'Wstrzymane ($onHoldCount)',
                          selected: !_plannedSelected &&
                              _statusFilter == WatchStatus.onHold,
                          onTap: () => setState(() {
                            _plannedSelected = false;
                            _statusFilter = WatchStatus.onHold;
                          }),
                        ),
                        const SizedBox(width: 8),
                        _StatusChip(
                          label: 'Planowane (${plannedInCategory.length})',
                          selected: _plannedSelected,
                          onTap: () => setState(() {
                            _plannedSelected = true;
                            _statusFilter = null;
                          }),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _plannedSelected
                        ? (plannedInCategory.isEmpty
                            ? const Center(
                                child: Text(
                                  'Brak tytułów ze statusem „Planowane”',
                                  style: TextStyle(
                                      color: Colors.white54, fontSize: 14),
                                ),
                              )
                            : GridView.builder(
                                padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 24),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  childAspectRatio: 0.62,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 12,
                                ),
                                itemCount: plannedInCategory.length,
                                itemBuilder: (context, index) {
                                  final movie = plannedInCategory[index];
                                  return TvFocusable(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () => context.pushNamed(
                                      'movie_details_plain',
                                      extra: movie,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            child: Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                PosterImage(
                                                  url: movie.imageUrl,
                                                  headers: movie.imageHeaders,
                                                  fallbacks: movie
                                                      .fallbackPosterCandidates,
                                                  title: movie.title,
                                                ),
                                                Container(
                                                    color: Colors.black26),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          movie.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ))
                        : items.isEmpty
                        ? Center(
                            child: Text(
                              'Brak tytułów ze statusem „${_statusFilter?.label ?? ''}”',
                              style: const TextStyle(
                                  color: Colors.white54, fontSize: 14),
                            ),
                          )
                        : GridView.builder(
                            padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 24),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              childAspectRatio: 0.62,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 12,
                            ),
                            itemCount: items.length,
                            itemBuilder: (context, index) {
                              final item = items[index];
                              final movie = item.movie;

                              return TvFocusable(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => context.pushNamed(
                                  'movie_details_plain',
                                  extra: movie,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            PosterImage(
                                              url: movie.imageUrl,
                                              headers: movie.imageHeaders,
                                              fallbacks:
                                                  movie.fallbackPosterCandidates,
                                              title: movie.title,
                                            ),
                                            Container(color: Colors.black26),
                                            Positioned(
                                              top: 6,
                                              left: 6,
                                              child: WatchStatusBadge(
                                                  status: item.status),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      movie.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          );
          },
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _StatusChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? kPureVideoRed : const Color(0xFF18181E),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? kPureVideoRed : Colors.white.withAlpha(24),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white70,
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
