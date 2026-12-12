import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

class BuktiSuratViewer extends StatelessWidget {
  final Map item;
  final String? customJudul;
  final bool isModern;
  final bool isOpen;
  final VoidCallback? onToggle;

  const BuktiSuratViewer({
    super.key,
    required this.item,
    this.customJudul,
    this.isModern = false,
    this.isOpen = false,
    this.onToggle,
  });

  const BuktiSuratViewer.modern({
    super.key,
    required this.item,
    required this.isOpen,
    required this.onToggle,
    this.customJudul,
  }) : isModern = true;

  static const List<String> kunciBuktiSurat = [
    'bukti_Surat',
    'bukti_surat',
    'foto_Surat',
    'foto_surat',
    'file_Surat',
    'file_surat',
    'surat',
    'lampiran',
    'bukti',
    'foto_Scan_Masuk',
    'foto_scan_masuk',
    'foto_Scan_Keluar',
    'foto_scan_keluar',
  ];

  static String? getFotoUrl(dynamic rawPath) {
    if (rawPath == null) return null;

    String extractedPath = '';
    if (rawPath is Map) {
      extractedPath = (rawPath['path'] ?? '').toString().trim();
    } else {
      final rawStr = rawPath.toString().trim();
      if (rawStr.isEmpty ||
          rawStr.startsWith('[') ||
          rawStr.toLowerCase() == 'null' ||
          rawStr == '-') {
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
    final serverRoot = ApiService.baseUrl.replaceAll('/api', '');
    return '$serverRoot/$cleanPath';
  }

  static String? urlBuktiSurat(Map? item) {
    if (item == null) return null;
    for (final k in kunciBuktiSurat) {
      final v = item[k];
      if (v == null) continue;
      final str = v.toString().trim();
      if (str.isEmpty || str.toLowerCase() == 'null' || str == '-') continue;
      if (str.startsWith('http://') || str.startsWith('https://')) return str;
      final url = getFotoUrl(v);
      if (url != null) return url;
    }
    return null;
  }

  static String _formatTanggal(dynamic rawDate) {
    if (rawDate == null) return '-';
    final str = rawDate.toString();
    return str.length >= 10 ? str.substring(0, 10) : str;
  }

  static void tampilkanBuktiSuratPenuh(BuildContext context, String url, String judul) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 6,
                child: Center(
                  child: Image.network(
                    url,
                    fit: BoxFit.contain,
                    loadingBuilder: (ctx, child, progress) {
                      if (progress == null) return child;
                      return const Center(child: CircularProgressIndicator());
                    },
                    errorBuilder: (_, _, _) =>
                        const Center(child: AppIcon('image-off', size: 72)),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Container(
                  color: Colors.black54,
                  padding: const EdgeInsets.only(left: 16, right: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          judul,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup',
                        icon: const AppIcon('close', size: 24, color: Colors.white),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? url = urlBuktiSurat(item);
    final bool adaFile = url != null;
    final bool pdf =
        adaFile && url.toLowerCase().split('?').first.endsWith('.pdf');

    final String judul = customJudul ??
        (item['nama'] != null
            ? 'Bukti Surat — ${item['nama']} (${(item['jenis_Izin'] ?? 'Izin').toString().replaceAll('_', ' ')})'
            : 'Bukti Surat — ${(item['jenis_Izin'] ?? 'Izin').toString().replaceAll('_', ' ')} (${_formatTanggal(item['tanggal_Pengajuan'])})');

    if (isModern) {
      return _buildModernLayout(context, url, adaFile, pdf, judul);
    } else {
      return _buildExpansionTileLayout(context, url, adaFile, pdf, judul);
    }
  }

  Widget _buildModernLayout(
    BuildContext context,
    String? url,
    bool adaFile,
    bool pdf,
    String judul,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: adaFile ? onToggle : null,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    AppIcon.duotone(
                      adaFile
                          ? SolarIconsBoldDuotone.paperclip
                          : SolarIconsBoldDuotone.paperclip2,
                      size: 16,
                      color: adaFile
                          ? const Color(0xFFE8630A)
                          : const Color(0xFF64748B),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      adaFile ? 'Lihat Bukti Surat' : 'Tanpa lampiran surat',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: adaFile
                            ? context.fg(const Color(0xFF035397))
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                if (adaFile)
                  AnimatedRotation(
                    turns: isOpen ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: const AppIcon.duotone(
                      SolarIconsBoldDuotone.altArrowDown,
                      size: 16,
                      color: Color(0xFFE8630A),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (adaFile && isOpen && url != null) ...[
          const SizedBox(height: 6),
          if (pdf) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bukti surat berupa file PDF:',
                    style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    url,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF035397),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            InkWell(
              onTap: () => tampilkanBuktiSuratPenuh(context, url, judul),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxHeight: 180),
                        color: Colors.white,
                        child: Image.network(
                          url,
                          fit: BoxFit.contain,
                          loadingBuilder: (ctx, child, progress) {
                            if (progress == null) return child;
                            return const SizedBox(
                              height: 120,
                              child: Center(child: CircularProgressIndicator()),
                            );
                          },
                          errorBuilder: (_, _, _) => const SizedBox(
                            height: 100,
                            child: Center(
                              child: AppIcon('image-off', size: 48),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF001E6C)
                              .withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIcon.duotone(
                              SolarIconsBoldDuotone.magnifierZoomIn,
                              size: 13,
                              color: Colors.white,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Perbesar',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildExpansionTileLayout(
    BuildContext context,
    String? url,
    bool adaFile,
    bool pdf,
    String judul,
  ) {
    final idUnik = item['id_Pengajuan_Izin'] ??
        item['id_Izin'] ??
        item['id_Approval'] ??
        judul;

    return ExpansionTile(
      key: PageStorageKey('bukti_surat_kar_$idUnik'),
      initiallyExpanded: false,
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: 14),
      childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      leading: const AppIcon('mail', size: 20),
      title: Text(
        adaFile ? 'Lihat Bukti Surat' : 'Bukti Surat (tidak dilampirkan)',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: adaFile
              ? context.fg(Colors.indigo.shade700)
              : context.fg(Colors.black54),
        ),
      ),
      children: [
        if (!adaFile) ...[
          Text(
            'Tidak ada lampiran foto bukti surat pada pengajuan ini.',
            style: TextStyle(fontSize: 12, color: context.fg(Colors.black54)),
          ),
        ] else if (pdf) ...[
          Text(
            'Bukti surat berupa file PDF:',
            style: TextStyle(fontSize: 12, color: context.fg(Colors.black54)),
          ),
          const SizedBox(height: 4),
          SelectableText(url ?? '', style: const TextStyle(fontSize: 11.5)),
        ] else if (url != null) ...[
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => tampilkanBuktiSuratPenuh(context, url, judul),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                height: 200,
                color: context.tint(Colors.grey.shade200),
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  loadingBuilder: (ctx, child, progress) {
                    if (progress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: progress.expectedTotalBytes != null
                            ? progress.cumulativeBytesLoaded /
                                progress.expectedTotalBytes!
                            : null,
                      ),
                    );
                  },
                  errorBuilder: (_, _, _) =>
                      const Center(child: AppIcon('image-off', size: 48)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Ketuk gambar untuk memperbesar',
            style: TextStyle(
              fontSize: 11,
              fontStyle: FontStyle.italic,
              color: context.fg(Colors.black54),
            ),
          ),
        ],
      ],
    );
  }
}
