import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AppIcon extends StatelessWidget {
  final String name;
  final double? size;
  final Color? color;

  const AppIcon(this.name, {super.key, this.size, this.color});

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final Color warna =
        color ?? iconTheme.color ?? Theme.of(context).colorScheme.onSurface;
    final double ukuran = size ?? iconTheme.size ?? 24;

    return SvgPicture.asset(
      'assets/icons/$name.svg',
      width: ukuran,
      height: ukuran,
      theme: SvgTheme(currentColor: warna),
      placeholderBuilder: (_) => SizedBox(width: ukuran, height: ukuran),
    );
  }
}