import 'package:flutter/material.dart';

/// Photo of an establishment, or its initials when there is no photo (or it
/// fails to load), so a missing picture never looks like a broken page.
class CompanyCover extends StatelessWidget {
  final String imageUrl;
  final String name;
  final double height;

  const CompanyCover({
    super.key,
    required this.imageUrl,
    required this.name,
    required this.height,
  });

  /// "Studio Bela Vida" -> "SV"
  static String initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));

    if (words.first.isEmpty) return '';

    final first = words.first.characters.first;
    final last = words.length > 1 ? words.last.characters.first : '';

    return '$first$last'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    if (imageUrl.trim().isEmpty) {
      return _placeholder(context);
    }

    return Image.network(
      imageUrl.trim(),
      width: double.infinity,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => _placeholder(context),
    );
  }

  Widget _placeholder(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Container(
      width: double.infinity,
      height: height,
      alignment: Alignment.center,
      color: primary.withValues(alpha: 0.10),
      child: Text(
        initials(name),
        style: TextStyle(
          color: primary,
          fontSize: 40,
          fontWeight: FontWeight.w700,
          letterSpacing: 2,
        ),
      ),
    );
  }
}
