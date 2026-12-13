import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/network/api_exception.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';
import 'package:sunplus/features/reviews/domain/review.dart';
import 'package:sunplus/features/reviews/presentation/reviews_providers.dart';
import 'package:sunplus/features/reviews/presentation/widgets/star_rating.dart';

/// Abre el editor de reseña. Devuelve true si se guardó o borró algo.
Future<bool> showReviewEditor(BuildContext context, {required Movie movie, Review? existing}) async {
  final changed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ReviewEditor(movie: movie, existing: existing),
  );
  return changed ?? false;
}

class _ReviewEditor extends ConsumerStatefulWidget {
  const _ReviewEditor({required this.movie, this.existing});

  final Movie movie;
  final Review? existing;

  @override
  ConsumerState<_ReviewEditor> createState() => _ReviewEditorState();
}

class _ReviewEditorState extends ConsumerState<_ReviewEditor> {
  late int _rating = widget.existing?.rating?.round() ?? 0;
  late final _comment = TextEditingController(text: widget.existing?.content ?? '');
  bool _saving = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _saving = true);
    try {
      await action();
      ref
        ..invalidate(communityReviewsProvider(widget.movie.id))
        ..invalidate(myReviewsProvider);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(describeError(error))));
    }
  }

  void _save() => _run(
    () => ref.read(reviewsRepositoryProvider).save(movie: widget.movie, rating: _rating, comment: _comment.text),
  );

  void _delete() => _run(() => ref.read(reviewsRepositoryProvider).delete(widget.movie.id));

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final editing = widget.existing != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            editing ? 'Editar tu reseña' : 'Tu reseña',
            textAlign: TextAlign.center,
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(widget.movie.title, textAlign: TextAlign.center, style: text.bodyMedium),
          const SizedBox(height: 12),
          StarRatingInput(value: _rating, onChanged: (v) => setState(() => _rating = v)),
          const SizedBox(height: 16),
          TextField(
            controller: _comment,
            maxLines: 5,
            minLines: 3,
            maxLength: Review.maxCommentLength,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: '¿Qué te pareció? (opcional)'),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _rating == 0 || _saving ? null : _save,
            child: _saving
                ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                : Text(editing ? 'Guardar cambios' : 'Publicar reseña'),
          ),
          if (editing) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Borrar reseña'),
            ),
          ],
        ],
      ),
    );
  }
}
