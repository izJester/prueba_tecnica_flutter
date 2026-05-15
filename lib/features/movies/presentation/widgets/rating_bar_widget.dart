import 'package:flutter/material.dart';

class RatingBarWidget extends StatelessWidget {
  final double voteAverage; // 0.0 – 10.0
  const RatingBarWidget({super.key, required this.voteAverage});

  @override
  Widget build(BuildContext context) {
    final ratio = voteAverage / 10.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Puntuación', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
                color: _colorForRating(ratio),
              ),
            ),
            const SizedBox(width: 12),
            Text('${voteAverage.toStringAsFixed(1)}/10'),
          ],
        ),
      ],
    );
  }

  Color _colorForRating(double ratio) {
    if (ratio >= 0.7) return Colors.green;
    if (ratio >= 0.5) return Colors.orange;
    return Colors.red;
  }
}
