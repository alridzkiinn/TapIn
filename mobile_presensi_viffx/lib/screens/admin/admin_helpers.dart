import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_icon.dart';
import '../login_screen.dart';

const List<String> kNamaHari = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const List<String> kNamaBulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const List<String> kNamaBulanLengkap = [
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

const String kKoordinatDefaultKantor = '-7.958585, 112.637174';
const double kRadiusKantorMeter = 150.0;

String formatTanggal(dynamic rawDate) {
  if (rawDate == null) return '-';
  final str = rawDate.toString();
  return str.length >= 10 ? str.substring(0, 10) : str;
}

String get tanggalHariIni => DateFormat('yyyy-MM-dd').format(DateTime.now());

bool get apakahHariKerja {
  final wd = DateTime.now().weekday;
  return wd >= DateTime.monday && wd <= DateTime.friday;
}

String formatWaktuRealTime(DateTime now) {
  final hari = kNamaHari[now.weekday - 1];
  final tgl = now.day.toString().padLeft(2, '0');
  final bln = kNamaBulan[now.month - 1];
  final thn = now.year;
  final jam = DateFormat('HH:mm:ss').format(now);
  return '$hari, $tgl $bln $thn  •  $jam';
}

LatLng? parseKoordinat(String raw) {
  final parts = raw.split(',');
  if (parts.length != 2) return null;
  final lat = double.tryParse(parts[0].trim());
  final lon = double.tryParse(parts[1].trim());
  if (lat == null || lon == null) return null;
  if (lat < -90 || lat > 90 || lon < -180 || lon > 180) return null;
  return LatLng(lat, lon);
}

String? cekValidasiJamKantor(String teks, String labelField) {
  final v = teks.trim();
  if (v.isEmpty) {
    return '$labelField tidak boleh kosong!';
  }

  final digits = v.replaceAll(':', '');
  if (digits.length != 6 || !RegExp(r'^[0-9]{6}$').hasMatch(digits)) {
    return '$labelField wajib terdiri dari 6 digit angka (HHMMSS / HH:MM:SS)!';
  }

  final int hh = int.parse(digits.substring(0, 2));
  final int mm = int.parse(digits.substring(2, 4));
  final int ss = int.parse(digits.substring(4, 6));

  if (hh < 0 || hh > 23) {
    return 'Ditolak! Jam ($hh) tidak valid. Hanya menerima jam 00 s/d 23 (maksimal 23:59:59)!';
  }
  if (mm < 0 || mm > 59) {
    return 'Ditolak! Menit ($mm) tidak valid. Hanya menerima menit 00 s/d 59!';
  }
  if (ss < 0 || ss > 59) {
    return 'Ditolak! Detik ($ss) tidak valid. Hanya menerima detik 00 s/d 59!';
  }

  return null;
}

String normalisasiFormatJam(String teks) {
  final digits = teks.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length == 6) {
    return '${digits.substring(0, 2)}:${digits.substring(2, 4)}:${digits.substring(4, 6)}';
  }
  return teks.trim();
}

String inisialNama(String nama) {
  final clean = nama.trim();
  if (clean.isEmpty) return 'K';
  final parts = clean.split(RegExp(r'\s+'));
  if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
  return clean.substring(0, clean.length >= 2 ? 2 : 1).toUpperCase();
}

String? getFotoUrl(dynamic rawPath) {
  if (rawPath == null) return null;

  String extractedPath = '';
  if (rawPath is Map) {
    extractedPath = (rawPath['path'] ?? '').toString().trim();
  } else {
    final rawStr = rawPath.toString().trim();
    if (rawStr.isEmpty ||
        rawStr.startsWith('[') ||
        rawStr.toLowerCase() == 'null') {
      return null;
    }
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
  if (cleanPath.startsWith('http://') || cleanPath.startsWith('https://')) {
    return cleanPath;
  }
  final serverRoot = ApiService.baseUrl.replaceAll('/api', '');
  return '$serverRoot/$cleanPath';
}

bool isBarisAkhirPekanKosong(dynamic raw) {
  if (raw is! Map) return false;
  final d = DateTime.tryParse(formatTanggal(raw['tanggal']));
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

String getStatusLabel(dynamic item) {
  final statusRaw = (item['status'] ?? '').toString().trim();
  final ketRaw = (item['keterangan'] ?? '').toString().toLowerCase();
  final jamMasuk = (item['jam_Masuk'] ?? '').toString().trim();
  final tgl = formatTanggal(item['tanggal']);
  final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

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
    baseStatus = ketRaw.contains('terlambat') ? 'Terlambat' : 'Hadir Tepat Waktu';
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

String formatKeteranganPresensi(dynamic item) {
  final jamMasuk = (item['jam_Masuk'] ?? '').toString().trim();
  final jamKeluar = item['jam_Keluar'];
  final ketRaw = (item['keterangan'] ?? '').toString();
  final statusRaw = (item['status'] ?? '').toString().trim().toLowerCase();
  final tgl = formatTanggal(item['tanggal']);
  final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

  if (ketRaw.contains('Izin') || ketRaw.contains('Sakit')) {
    return ketRaw;
  }

  if (jamMasuk.isEmpty && statusRaw != 'izin' && statusRaw != 'sakit') {
    if (statusRaw == 'alpha' || tgl.compareTo(today) < 0) {
      return 'Alpha (Tidak Melakukan Presensi)';
    }
    return 'Belum Melakukan Presensi (Menunggu Scan Masuk)';
  }

  final parts = ketRaw.split('|');
  final rawMasukPart = parts.isNotEmpty ? parts[0].trim() : '';

  final isTerlambat =
      rawMasukPart.toLowerCase().contains('terlambat') ||
      ketRaw.toLowerCase().contains('terlambat') ||
      statusRaw == 'terlambat';

  String ketMasuk;
  if (isTerlambat) {
    String alasanTerlambat = '';
    final closeParenIdx = rawMasukPart.indexOf('):');
    if (closeParenIdx != -1 && closeParenIdx + 2 < rawMasukPart.length) {
      alasanTerlambat = rawMasukPart.substring(closeParenIdx + 2).trim();
    }
    ketMasuk = alasanTerlambat.isNotEmpty
        ? 'Terlambat ($jamMasuk): $alasanTerlambat'
        : 'Terlambat ($jamMasuk)';
  } else {
    ketMasuk = 'Hadir Tepat Waktu ($jamMasuk)';
  }

  if (jamKeluar != null && jamKeluar.toString().trim().isNotEmpty) {
    final ketRawLower = ketRaw.toLowerCase();
    if (ketRawLower.contains('pulang_cepat') ||
        ketRawLower.contains('pulang awal') ||
        ketRawLower.contains('pulang cepat')) {
      String alasanPulang = '-';
      for (var p in parts) {
        final pLow = p.toLowerCase();
        if (pLow.contains('pulang_cepat') ||
            pLow.contains('pulang awal') ||
            pLow.contains('pulang cepat')) {
          final idx = p.indexOf('):');
          if (idx != -1 && idx + 2 < p.length) {
            alasanPulang = p.substring(idx + 2).trim();
          } else if (p.contains(':')) {
            alasanPulang = p.split(':').last.trim();
          }
          break;
        }
      }
      return '$ketMasuk | pulang_cepat ($jamKeluar): $alasanPulang';
    } else if (ketRaw.contains('Lembur')) {
      String alasanLembur = '-';
      for (var p in parts) {
        if (p.contains('Lembur')) {
          final idx = p.indexOf('):');
          if (idx != -1 && idx + 2 < p.length) {
            alasanLembur = p.substring(idx + 2).trim();
          } else if (p.contains(':')) {
            alasanLembur = p.split(':').last.trim();
          }
          break;
        }
      }
      return '$ketMasuk | Lembur ($jamKeluar): $alasanLembur';
    } else {
      return '$ketMasuk | Pulang Normal ($jamKeluar)';
    }
  }

  return ketMasuk;
}

Widget buildAdminMiniBadge(BuildContext context, String text, Color color) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: color.withValues(alpha: 0.35)),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.bold,
        color: context.fg(color),
      ),
    ),
  );
}

void showWeekendDialog(BuildContext context) {
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (popupCtx) {
      Future.delayed(const Duration(seconds: 2), () {
        if (popupCtx.mounted && Navigator.canPop(popupCtx)) {
          Navigator.pop(popupCtx);
        }
      });

      return Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: context.isDark
                ? const Color(0xFFE11D48)
                : Colors.red.shade300,
            width: 1.5,
          ),
        ),
        backgroundColor: context.isDark
            ? const Color(0xFF1E293B)
            : Colors.white,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 290),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.isDark
                        ? const Color(0xFF450A0A)
                        : const Color(0xFFFFF1F2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFFECDD3),
                      width: 1.5,
                    ),
                  ),
                  child: const AppIcon('x-circle', size: 40),
                ),
                const SizedBox(height: 14),
                Text(
                  'Hari Libur!',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: context.isDark
                        ? const Color(0xFFFB7185)
                        : const Color(0xFFE11D48),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Hari ini tidak ada kegiatan presensi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: context.isDark ? Colors.white70 : Colors.black87,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

void showLogoutSheet(BuildContext context) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Konfirmasi Logout'),
      content: const Text('Apakah Anda yakin ingin keluar dari akun ini?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFDC2626),
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            Navigator.pop(ctx);
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            );
          },
          child: const Text('Keluar'),
        ),
      ],
    ),
  );
}
