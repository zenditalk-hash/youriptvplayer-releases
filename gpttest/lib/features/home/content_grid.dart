import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/models.dart';

class ContentGrid extends StatelessWidget {
  const ContentGrid({super.key, required this.items, required this.onOpen, required this.onFavorite});
  final List<MediaItem> items;
  final ValueChanged<MediaItem> onOpen;
  final ValueChanged<MediaItem> onFavorite;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const Center(child: Text('No content found.'));
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        mainAxisSpacing: 18,
        crossAxisSpacing: 14,
        childAspectRatio: .68,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return InkWell(
          onTap: () => onOpen(item),
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            decoration: BoxDecoration(color: AppTheme.surfaceRaised, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                  child: _Poster(item: item),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 7, 10),
                child: Row(children: <Widget>[
                  Expanded(child: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
                  IconButton(
                    tooltip: item.isFavorite ? 'Remove favorite' : 'Add favorite',
                    onPressed: () => onFavorite(item),
                    icon: Icon(item.isFavorite ? Icons.favorite : Icons.favorite_border, color: item.isFavorite ? Colors.pinkAccent : null),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Text(item.category, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
              ),
            ]),
          ),
        );
      },
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster({required this.item});
  final MediaItem item;
  @override
  Widget build(BuildContext context) {
    if (item.posterUrl != null && Uri.tryParse(item.posterUrl!)?.hasScheme == true) {
      return Image.network(item.posterUrl!, fit: BoxFit.cover, width: double.infinity, errorBuilder: (_, __, ___) => _fallback());
    }
    return _fallback();
  }

  Widget _fallback() => Container(
        color: AppTheme.surface,
        alignment: Alignment.center,
        child: Icon(item.kind == ContentKind.live ? Icons.live_tv_rounded : Icons.movie_outlined, size: 42, color: AppTheme.accent),
      );
}
