import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, PokemonRepository? repository})
    : _repository = repository;

  final PokemonRepository? _repository;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFE43D30),
      brightness: Brightness.light,
    );

    return MaterialApp(
      title: 'Pokemon Explorer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF6F7FB),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
          foregroundColor: Colors.white,
          backgroundColor: Color(0xFFE43D30),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFD9DEE8)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFD9DEE8)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: colorScheme.primary, width: 1.6),
          ),
        ),
        useMaterial3: true,
      ),
      home: PokemonListPage(
        repository: _repository ?? PokeApiPokemonRepository(),
      ),
    );
  }
}

abstract class PokemonRepository {
  Future<PokemonPage> fetchPokemonPage({
    required int limit,
    required int offset,
  });

  Future<PokemonDetail> fetchPokemonDetail(String detailUrl);
}

class PokeApiPokemonRepository implements PokemonRepository {
  PokeApiPokemonRepository({http.Client? client})
    : _client = client ?? http.Client();

  static final Uri _baseUri = Uri.parse('https://pokeapi.co/api/v2/pokemon/');

  final http.Client _client;

  @override
  Future<PokemonPage> fetchPokemonPage({
    required int limit,
    required int offset,
  }) async {
    final uri = _baseUri.replace(
      queryParameters: {'limit': limit.toString(), 'offset': offset.toString()},
    );
    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) {
      throw PokemonApiException(
        'Gagal mengambil data Pokemon. Status: ${response.statusCode}',
      );
    }

    final jsonBody = jsonDecode(response.body) as Map<String, dynamic>;
    final rawResults = jsonBody['results'] as List<dynamic>? ?? [];

    return PokemonPage(
      nextUrl: jsonBody['next'] as String?,
      pokemon: rawResults
          .map((item) => PokemonSummary.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  Future<PokemonDetail> fetchPokemonDetail(String detailUrl) async {
    final response = await _client
        .get(Uri.parse(detailUrl))
        .timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) {
      throw PokemonApiException(
        'Gagal mengambil detail Pokemon. Status: ${response.statusCode}',
      );
    }

    return PokemonDetail.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }
}

class PokemonApiException implements Exception {
  const PokemonApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PokemonPage {
  const PokemonPage({required this.nextUrl, required this.pokemon});

  final String? nextUrl;
  final List<PokemonSummary> pokemon;
}

class PokemonSummary {
  const PokemonSummary({required this.name, required this.url});

  factory PokemonSummary.fromJson(Map<String, dynamic> json) {
    return PokemonSummary(
      name: json['name'] as String? ?? '',
      url: json['url'] as String? ?? '',
    );
  }

  final String name;
  final String url;

  int? get id {
    final segments = Uri.tryParse(url)?.pathSegments;
    if (segments == null || segments.isEmpty) {
      return null;
    }

    return int.tryParse(segments.where((segment) => segment.isNotEmpty).last);
  }

  String get displayName => _titleCase(name.replaceAll('-', ' '));

  String get imageUrl {
    final pokemonId = id;
    if (pokemonId == null) {
      return '';
    }

    return 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/$pokemonId.png';
  }
}

class PokemonDetail {
  const PokemonDetail({
    required this.id,
    required this.name,
    required this.height,
    required this.weight,
    required this.types,
    required this.imageUrl,
  });

  final int id;
  final String name;
  final int height;
  final int weight;
  final List<String> types;
  final String imageUrl;

  factory PokemonDetail.fromJson(Map<String, dynamic> json) {
    final sprites = json['sprites'] as Map<String, dynamic>? ?? {};
    final other = sprites['other'] as Map<String, dynamic>? ?? {};
    final officialArtwork =
        other['official-artwork'] as Map<String, dynamic>? ?? {};
    final rawTypes = json['types'] as List<dynamic>? ?? [];

    return PokemonDetail(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      height: json['height'] as int? ?? 0,
      weight: json['weight'] as int? ?? 0,
      imageUrl:
          officialArtwork['front_default'] as String? ??
          sprites['front_default'] as String? ??
          '',
      types: rawTypes
          .map((item) {
            final type =
                (item as Map<String, dynamic>)['type'] as Map<String, dynamic>?;
            return type?['name'] as String? ?? '';
          })
          .where((type) => type.isNotEmpty)
          .toList(),
    );
  }

  String get displayName => _titleCase(name.replaceAll('-', ' '));
}

class PokemonListPage extends StatefulWidget {
  const PokemonListPage({super.key, required this.repository});

  final PokemonRepository repository;

  @override
  State<PokemonListPage> createState() => _PokemonListPageState();
}

class _PokemonListPageState extends State<PokemonListPage> {
  static const int _pageSize = 24;

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  final List<PokemonSummary> _pokemon = [];
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMoreWhenNearBottom);
    unawaited(_loadInitialPokemon());
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_loadMoreWhenNearBottom)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<PokemonSummary> get _visiblePokemon {
    final normalizedQuery = _query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) {
      return _pokemon;
    }

    return _pokemon
        .where(
          (pokemon) =>
              pokemon.name.toLowerCase().contains(normalizedQuery) ||
              pokemon.url.toLowerCase().contains(normalizedQuery),
        )
        .toList();
  }

  Future<void> _loadInitialPokemon() async {
    setState(() {
      _isInitialLoading = true;
      _errorMessage = null;
      _hasMore = true;
    });

    try {
      final page = await widget.repository.fetchPokemonPage(
        limit: _pageSize,
        offset: 0,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _pokemon
          ..clear()
          ..addAll(page.pokemon);
        _hasMore = page.nextUrl != null && page.pokemon.isNotEmpty;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _errorMessage = _friendlyError(error));
    } finally {
      if (mounted) {
        setState(() => _isInitialLoading = false);
      }
    }
  }

  Future<void> _refreshPokemon() async {
    await _loadInitialPokemon();
  }

  Future<void> _loadMorePokemon() async {
    if (_isLoadingMore || _isInitialLoading || !_hasMore || _query.isNotEmpty) {
      return;
    }

    setState(() => _isLoadingMore = true);

    try {
      final page = await widget.repository.fetchPokemonPage(
        limit: _pageSize,
        offset: _pokemon.length,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _pokemon.addAll(page.pokemon);
        _hasMore = page.nextUrl != null && page.pokemon.isNotEmpty;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showSnackBar(_friendlyError(error));
    } finally {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  void _loadMoreWhenNearBottom() {
    if (!_scrollController.hasClients) {
      return;
    }

    if (_scrollController.position.extentAfter < 480) {
      unawaited(_loadMorePokemon());
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final visiblePokemon = _visiblePokemon;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pokemon Explorer'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _isInitialLoading ? null : _refreshPokemon,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          _HeaderSection(
            controller: _searchController,
            totalLoaded: _pokemon.length,
            visibleCount: visiblePokemon.length,
            onChanged: (value) => setState(() => _query = value),
            onClear: () {
              _searchController.clear();
              setState(() => _query = '');
            },
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: _buildBody(visiblePokemon),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(List<PokemonSummary> visiblePokemon) {
    if (_isInitialLoading) {
      return const _LoadingState(key: ValueKey('loading'));
    }

    if (_errorMessage != null && _pokemon.isEmpty) {
      return _ErrorState(
        key: const ValueKey('error'),
        message: _errorMessage!,
        onRetry: _loadInitialPokemon,
      );
    }

    if (visiblePokemon.isEmpty) {
      return _EmptyState(
        key: const ValueKey('empty'),
        isSearching: _query.isNotEmpty,
        onReset: () {
          _searchController.clear();
          setState(() => _query = '');
        },
      );
    }

    return RefreshIndicator(
      key: const ValueKey('list'),
      onRefresh: _refreshPokemon,
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        itemBuilder: (context, index) {
          if (index == visiblePokemon.length) {
            return _LoadMoreFooter(
              isLoading: _isLoadingMore,
              hasMore: _hasMore,
              isSearching: _query.isNotEmpty,
            );
          }

          final pokemon = visiblePokemon[index];
          return PokemonListItem(
            pokemon: pokemon,
            onTap: () => _showPokemonDetail(pokemon),
          );
        },
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemCount: visiblePokemon.length + 1,
      ),
    );
  }

  Future<void> _showPokemonDetail(PokemonSummary pokemon) async {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return FutureBuilder<PokemonDetail>(
          future: widget.repository.fetchPokemonDetail(pokemon.url),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.fromLTRB(24, 24, 24, 42),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 42),
                child: _InlineMessage(
                  icon: Icons.wifi_off_rounded,
                  title: 'Detail belum bisa dimuat',
                  message: _friendlyError(snapshot.error),
                ),
              );
            }

            return PokemonDetailSheet(
              detail: snapshot.requireData,
              url: pokemon.url,
            );
          },
        );
      },
    );
  }
}

class _HeaderSection extends StatelessWidget {
  const _HeaderSection({
    required this.controller,
    required this.totalLoaded,
    required this.visibleCount,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final int totalLoaded;
  final int visibleCount;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFFE43D30),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Daftar Pokemon dari PokeAPI',
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Menampilkan Name dan Detail URL dari array results.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.86),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'By Ganes Gemi Putra',
              style: theme.textTheme.labelLarge?.copyWith(
                color: Colors.white.withValues(alpha: 0.9),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari nama atau URL Pokemon',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: controller.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: onClear,
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InfoPill(
                  icon: Icons.catching_pokemon_rounded,
                  label: '$totalLoaded loaded',
                ),
                _InfoPill(
                  icon: Icons.filter_alt_rounded,
                  label: '$visibleCount visible',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.26)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class PokemonListItem extends StatelessWidget {
  const PokemonListItem({
    super.key,
    required this.pokemon,
    required this.onTap,
  });

  final PokemonSummary pokemon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final id = pokemon.id;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _PokemonAvatar(imageUrl: pokemon.imageUrl, id: id),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(
                            text: 'Name: ',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          TextSpan(text: pokemon.displayName),
                        ],
                      ),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(
                            text: 'Detail URL: ',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          TextSpan(text: pokemon.url),
                        ],
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF526173),
                        height: 1.28,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF8C98A8)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PokemonAvatar extends StatelessWidget {
  const _PokemonAvatar({required this.imageUrl, required this.id});

  final String imageUrl;
  final int? id;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4D5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFFD56B)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (imageUrl.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(5),
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.catching_pokemon_rounded,
                  color: Color(0xFFE43D30),
                ),
              ),
            )
          else
            const Icon(
              Icons.catching_pokemon_rounded,
              color: Color(0xFFE43D30),
            ),
          if (id != null)
            Positioned(
              right: 4,
              bottom: 3,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  child: Text(
                    '#$id',
                    style: const TextStyle(
                      color: Color(0xFF485160),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class PokemonDetailSheet extends StatelessWidget {
  const PokemonDetailSheet({
    super.key,
    required this.detail,
    required this.url,
  });

  final PokemonDetail detail;
  final String url;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 128,
                height: 128,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F7FA),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: detail.imageUrl.isEmpty
                    ? const Icon(Icons.catching_pokemon_rounded, size: 48)
                    : Image.network(detail.imageUrl, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              detail.displayName,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: const Color(0xFF172033),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Detail URL: $url',
              style: theme.textTheme.bodySmall?.copyWith(
                color: const Color(0xFF526173),
                height: 1.35,
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _DetailChip(label: 'ID', value: '#${detail.id}'),
                _DetailChip(label: 'Height', value: '${detail.height / 10} m'),
                _DetailChip(label: 'Weight', value: '${detail.weight / 10} kg'),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Types',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: detail.types
                  .map((type) => Chip(label: Text(_titleCase(type))))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F7FA),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE1E7EF)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF6B7686),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF172033),
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 14),
          Text('Loading Pokemon...'),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _InlineMessage(
          icon: Icons.cloud_off_rounded,
          title: 'Data belum bisa dimuat',
          message: message,
          action: FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba Lagi'),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    super.key,
    required this.isSearching,
    required this.onReset,
  });

  final bool isSearching;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _InlineMessage(
          icon: Icons.search_off_rounded,
          title: isSearching ? 'Pokemon tidak ditemukan' : 'Belum ada data',
          message: isSearching
              ? 'Coba kata kunci lain atau reset pencarian.'
              : 'Tarik layar ke bawah atau tekan refresh untuk memuat ulang.',
          action: isSearching
              ? OutlinedButton.icon(
                  onPressed: onReset,
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Reset'),
                )
              : null,
        ),
      ),
    );
  }
}

class _InlineMessage extends StatelessWidget {
  const _InlineMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 42, color: const Color(0xFFE43D30)),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: const Color(0xFF526173),
          ),
        ),
        if (action != null) ...[const SizedBox(height: 16), action!],
      ],
    );
  }
}

class _LoadMoreFooter extends StatelessWidget {
  const _LoadMoreFooter({
    required this.isLoading,
    required this.hasMore,
    required this.isSearching,
  });

  final bool isLoading;
  final bool hasMore;
  final bool isSearching;

  @override
  Widget build(BuildContext context) {
    if (isSearching) {
      return const SizedBox.shrink();
    }

    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (!hasMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Center(child: Text('Semua Pokemon sudah dimuat.')),
      );
    }

    return const SizedBox(height: 16);
  }
}

String _friendlyError(Object? error) {
  if (error is TimeoutException) {
    return 'Koneksi terlalu lama. Periksa internet lalu coba lagi.';
  }

  if (error is PokemonApiException) {
    return error.message;
  }

  return 'Terjadi masalah saat menghubungi PokeAPI.';
}

String _titleCase(String value) {
  return value
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .map((word) => word[0].toUpperCase() + word.substring(1))
      .join(' ');
}
