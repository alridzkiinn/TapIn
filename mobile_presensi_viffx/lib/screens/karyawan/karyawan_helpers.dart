import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../services/api_service.dart';

String formatTanggal(dynamic rawDate) {
  if (rawDate == null) return '-';
  final str = rawDate.toString();
  return str.length >= 10 ? str.substring(0, 10) : str;
}

const List<String> namaBulanIndo = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String kunciBulanDariTanggal(dynamic rawTgl) {
  final t = formatTanggal(rawTgl);
  return RegExp(r'^\d{4}-\d{2}').hasMatch(t) ? t.substring(0, 7) : '';
}

int timeToSeconds(String timeStr) {
  final parts = timeStr.split(':');
  final h = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
  final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  final s = parts.length > 2 ? int.tryParse(parts[2]) ?? 0 : 0;
  return (h * 3600) + (m * 60) + s;
}

String? getFotoUrl(dynamic rawPath) {
  if (rawPath == null) return null;

  String extractedPath = '';
  if (rawPath is Map) {
    extractedPath = (rawPath['path'] ?? '').toString().trim();
  } else {
    final rawStr = rawPath.toString().trim();
    if (rawStr.isEmpty) return null;
    if (rawStr.startsWith('{')) {
      try {
        final decoded = jsonDecode(rawStr);
        if (decoded is Map && decoded['path'] != null) {
          extractedPath = decoded['path'].toString().trim();
        }
      } catch (_) {
        extractedPath = rawStr;
      }
    } else {
      extractedPath = rawStr;
    }
  }

  if (extractedPath.isEmpty) return null;
  final cleanPath = extractedPath.replaceAll('\\', '/');
  final serverRoot = ApiService.baseUrl.replaceAll('/api', '');
  return '$serverRoot/$cleanPath';
}

bool isBarisAkhirPekanKosong(dynamic raw) {
  if (raw is! Map) return false;
  final tgl = formatTanggal(raw['tanggal']);
  final d = DateTime.tryParse(tgl);
  if (d == null) return false;
  final akhirPekan =
      d.weekday == DateTime.saturday || d.weekday == DateTime.sunday;
  final jamMasuk = (raw['jam_Masuk'] ?? '').toString().trim();
  final status = (raw['status'] ?? '').toString().trim().toLowerCase();
  return akhirPekan &&
      jamMasuk.isEmpty &&
      status != 'izin' &&
      status != 'sakit';
}

String getStatusLabel(Map<dynamic, dynamic> item) {
  final statusRaw = (item['status'] ?? '').toString().trim();
  final ketRaw = (item['keterangan'] ?? '').toString().toLowerCase();
  final jamMasuk = (item['jam_Masuk'] ?? '').toString().trim();
  final tgl = formatTanggal(item['tanggal']);
  final now = DateTime.now();
  final today =
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  if (jamMasuk.isEmpty &&
      statusRaw.toLowerCase() != 'izin' &&
      statusRaw.toLowerCase() != 'sakit') {
    if (statusRaw.toLowerCase() == 'alpha' || tgl.compareTo(today) < 0) {
      return 'Alpha';
    }
    return 'Belum Presensi';
  }

  String baseStatus;
  if (statusRaw.toLowerCase() == 'hadir') {
    baseStatus =
        ketRaw.contains('terlambat') ? 'Terlambat' : 'Hadir Tepat Waktu';
  } else if (statusRaw.isNotEmpty) {
    baseStatus = statusRaw;
  } else if (ketRaw.contains('terlambat')) {
    baseStatus = 'Terlambat';
  } else if (ketRaw.contains('izin')) {
    baseStatus = 'Izin';
  } else if (ketRaw.contains('sakit')) {
    baseStatus = 'Sakit';
  } else {
    baseStatus = 'Hadir Tepat Waktu';
  }

  if (ketRaw.contains('lembur')) {
    return '$baseStatus • Lembur';
  }
  if (ketRaw.contains('pulang_cepat') ||
      ketRaw.contains('pulang awal') ||
      ketRaw.contains('pulang cepat')) {
    return '$baseStatus • Pulang Cepat';
  }
  return baseStatus;
}

Widget buildKaryawanTabHeader({
  required Widget child,
  double bottomPadding = 48,
}) {
  return Container(
    width: double.infinity,
    decoration: const BoxDecoration(
      color: Color(0xFF001E6C),
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
    ),
    child: Stack(
      children: [
        Positioned(
          right: -48,
          top: -48,
          child: Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF035397).withValues(alpha: 0.40),
            ),
          ),
        ),
        Positioned(
          right: 32,
          bottom: -32,
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF035397).withValues(alpha: 0.25),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPadding),
            child: child,
          ),
        ),
      ],
    ),
  );
}

class DonutChartPainter extends CustomPainter {
  final double percentage;
  DonutChartPainter({required this.percentage});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    const strokeWidth = 7.0;

    final bgPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, bgPaint);

    final progressPaint = Paint()
      ..color = const Color(0xFF035397)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    final sweepAngle = (percentage / 100.0) * 2 * math.pi;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant DonutChartPainter oldDelegate) =>
      oldDelegate.percentage != percentage;
}
