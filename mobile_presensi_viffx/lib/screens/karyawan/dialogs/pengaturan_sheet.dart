import 'package:flutter/material.dart';
import '../../../services/reminder_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/success_toast.dart';

Future<void> showPengaturanSheet(
  BuildContext context, {
  required dynamic idKaryawan,
  required String jamMasukKantor,
}) async {
  final resultMessage = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => PengaturanSheet(
      idKaryawan: idKaryawan,
      jamMasukKantor: jamMasukKantor,
    ),
  );

  if (resultMessage != null && resultMessage.isNotEmpty && context.mounted) {
    await showAutoCloseSuccessPopup(context, resultMessage);
  }
}

class PengaturanSheet extends StatefulWidget {
  final dynamic idKaryawan;
  final String jamMasukKantor;

  const PengaturanSheet({
    super.key,
    required this.idKaryawan,
    required this.jamMasukKantor,
  });

  @override
  State<PengaturanSheet> createState() => _PengaturanSheetState();
}

class _PengaturanSheetState extends State<PengaturanSheet> {
  static const Color _navy = Color(0xFF0A2463);
  static const Color _orange = Color(0xFFE8630A);
  static const Color _gold = Color(0xFFFCD900);

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isTesting = false;
  bool _isEnabled = false;
  int _minutesBefore = ReminderService.defaultMinutesBefore;
  String? _inlineStatusMessage;
  bool _inlineStatusIsError = false;

  @override
  void initState() {
    super.initState();
    _loadSavedPreference();
  }

  Future<void> _loadSavedPreference() async {
    final pref =
        await ReminderService.instance.loadPreference(widget.idKaryawan);
    if (!mounted) return;
    setState(() {
      _isEnabled = pref.isEnabled;
      _minutesBefore = pref.minutesBefore;
      _isLoading = false;
    });
  }

  Future<void> _handleTestNotification() async {
    if (_isTesting || _isSaving) return;
    setState(() {
      _isTesting = true;
      _inlineStatusMessage = null;
    });

    try {
      final ok =
          await ReminderService.instance.showTestNotification(_minutesBefore);
      if (!mounted) return;
      setState(() {
        _isTesting = false;
        if (ok) {
          _inlineStatusIsError = false;
          _inlineStatusMessage =
              'Notifikasi uji coba dikirim ke bilah status perangkat Anda.';
        } else {
          _inlineStatusIsError = true;
          _inlineStatusMessage =
              'Izin notifikasi belum diberikan atau perangkat tidak mendukung notifikasi lokal.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isTesting = false;
        _inlineStatusIsError = true;
        _inlineStatusMessage =
            'Gagal menampilkan notifikasi uji coba. Periksa izin notifikasi aplikasi.';
      });
    }
  }

  Future<void> _handleSave() async {
    if (_isSaving || _isLoading) return;
    setState(() {
      _isSaving = true;
      _inlineStatusMessage = null;
    });

    try {
      final scheduled = await ReminderService.instance.scheduleOfficeReminder(
        jamMasukKantor: widget.jamMasukKantor,
        isEnabled: _isEnabled,
        minutesBefore: _minutesBefore,
      );

      if (_isEnabled && !scheduled) {
        if (!mounted) return;
        setState(() {
          _isSaving = false;
          _inlineStatusIsError = true;
          _inlineStatusMessage =
              'Izin notifikasi ditolak. Aktifkan izin notifikasi di pengaturan perangkat untuk menyalakan pengingat.';
        });
        return;
      }

      await ReminderService.instance.savePreference(
        idKaryawan: widget.idKaryawan,
        isEnabled: _isEnabled,
        minutesBefore: _minutesBefore,
      );

      if (!mounted) return;
      final reminderTime = ReminderService.computeReminderTime(
        widget.jamMasukKantor,
        _minutesBefore,
      );
      final msg = _isEnabled
          ? 'Pengingat otomatis aktif pukul ${ReminderService.formatTimeWib(reminderTime)} (Senin - Jumat).'
          : 'Pengingat otomatis presensi dinonaktifkan.';
      Navigator.pop(context, msg);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _inlineStatusIsError = true;
        _inlineStatusMessage =
            'Terjadi kendala saat menyimpan pengaturan pengingat.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final sheetBg = isDark ? const Color(0xFF0F172A) : Colors.white;
    final cardBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
    final cardBorder =
        isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final titleColor = isDark ? Colors.white : _navy;
    final mutedColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final previewBg =
        isDark ? const Color(0xFF0B1324) : const Color(0xFFEFF4FF);
    final previewBorder =
        isDark ? const Color(0xFF1E3A8A) : const Color(0xFFCBD8F6);

    final officeTime =
        ReminderService.parseOfficeStartTime(widget.jamMasukKantor);
    final reminderTime = ReminderService.computeReminderTime(
      widget.jamMasukKantor,
      _minutesBefore,
    );
    final officeTimeText = ReminderService.formatTimeWib(officeTime);
    final reminderTimeText = ReminderService.formatTimeWib(reminderTime);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(
          top: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF475569)
                  : const Color(0xFFCBD5E1),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _navy,
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: [
                      BoxShadow(
                        color: _navy.withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: AppIcon.duotone(
                      SolarIconsBoldDuotone.settings,
                      color: Colors.white,
                      secondaryColor: _gold,
                      fillOpacity: 0.42,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pengaturan Aplikasi',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Kelola preferensi & pengingat presensi',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: mutedColor,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(context),
                  icon: AppIcon.duotone(
                    SolarIconsBoldDuotone.closeCircle,
                    color: mutedColor,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: cardBorder),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: CircularProgressIndicator(),
            )
          else
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: _gold,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'PENGINGAT OTOMATIS PRESENSI',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: isDark ? const Color(0xFFCBD5E1) : _navy,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: _isEnabled
                                      ? _orange.withValues(alpha: 0.14)
                                      : mutedColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: AppIcon.duotone(
                                    SolarIconsBoldDuotone.bellBing,
                                    color: _isEnabled ? _orange : mutedColor,
                                    secondaryColor:
                                        _isEnabled ? _gold : mutedColor,
                                    size: 21,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Aktifkan Pengingat Presensi',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: titleColor,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Pengingat otomatis setiap hari kerja (Senin - Jumat)',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: mutedColor,
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Switch(
                                value: _isEnabled,
                                activeThumbColor: Colors.white,
                                activeTrackColor: _orange,
                                inactiveThumbColor: Colors.white,
                                inactiveTrackColor: isDark
                                    ? const Color(0xFF475569)
                                    : const Color(0xFFCBD5E1),
                                onChanged: (value) {
                                  setState(() {
                                    _isEnabled = value;
                                    _inlineStatusMessage = null;
                                  });
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Divider(height: 1, color: cardBorder),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              AppIcon.duotone(
                                SolarIconsBoldDuotone.alarm,
                                color: _isEnabled ? _orange : mutedColor,
                                size: 17,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Rentang Waktu Sebelum Jam Masuk',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: titleColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: ReminderService.minuteOptions.map((menit) {
                              final selected = _minutesBefore == menit;
                              final Color selectedBg =
                                  _isEnabled ? _navy : const Color(0xFF475569);
                              return ChoiceChip(
                                label: Text('$menit Menit'),
                                selected: selected,
                                showCheckmark: false,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                                labelPadding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                selectedColor: selectedBg,
                                backgroundColor: isDark
                                    ? const Color(0xFF0F172A)
                                    : Colors.white,
                                side: BorderSide(
                                  color: selected
                                      ? (_isEnabled ? _orange : selectedBg)
                                      : cardBorder,
                                  width: selected ? 1.4 : 1,
                                ),
                                labelStyle: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: selected
                                      ? Colors.white
                                      : (isDark
                                          ? const Color(0xFFE2E8F0)
                                          : const Color(0xFF334155)),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                onSelected: (_) {
                                  setState(() {
                                    _minutesBefore = menit;
                                    _inlineStatusMessage = null;
                                  });
                                },
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: previewBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: previewBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AppIcon.duotone(
                                SolarIconsBoldDuotone.clockCircle,
                                color: isDark ? _gold : _navy,
                                size: 17,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Informasi & Pratinjau Jadwal',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: titleColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _buildScheduleInfoRow(
                            label: 'Jam Masuk Kantor',
                            value: '$officeTimeText • Senin - Jumat',
                            mutedColor: mutedColor,
                            valueColor: titleColor,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  'Notifikasi Berbunyi',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: mutedColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _isEnabled
                                      ? _orange.withValues(alpha: 0.16)
                                      : mutedColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(
                                    color: _isEnabled
                                        ? _orange.withValues(alpha: 0.45)
                                        : mutedColor.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Text(
                                  _isEnabled
                                      ? '$reminderTimeText (-$_minutesBefore mnt)'
                                      : 'Nonaktif • $reminderTimeText',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: _isEnabled
                                        ? (isDark ? _gold : _orange)
                                        : mutedColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1E293B)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: cardBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: _navy,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const AppIcon.duotone(
                                        SolarIconsBoldDuotone.bellBing,
                                        color: Colors.white,
                                        secondaryColor: _gold,
                                        size: 13,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        ReminderService.notificationTitle,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: titleColor,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      reminderTimeText,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: mutedColor,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  ReminderService.buildNotificationBody(
                                    _minutesBefore,
                                  ),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    height: 1.4,
                                    color: isDark
                                        ? const Color(0xFFE2E8F0)
                                        : const Color(0xFF334155),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_inlineStatusMessage != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: _inlineStatusIsError
                              ? context.tint(const Color(0xFFFEF2F2))
                              : context.tint(const Color(0xFFF0FDF4)),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _inlineStatusIsError
                                ? const Color(0xFFFCA5A5)
                                : const Color(0xFF86EFAC),
                          ),
                        ),
                        child: Row(
                          children: [
                            AppIcon.duotone(
                              _inlineStatusIsError
                                  ? SolarIconsBoldDuotone.dangerTriangle
                                  : SolarIconsBoldDuotone.checkCircle,
                              size: 18,
                              color: _inlineStatusIsError
                                  ? context.fg(const Color(0xFFDC2626))
                                  : context.fg(const Color(0xFF16A34A)),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _inlineStatusMessage!,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: _inlineStatusIsError
                                      ? context.fg(const Color(0xFFDC2626))
                                      : context.fg(const Color(0xFF15803D)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          Divider(height: 1, color: cardBorder),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: isDark ? Colors.white : _navy,
                        side: BorderSide(
                          color: isDark ? const Color(0xFF475569) : _navy,
                          width: 1.3,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 13,
                        ),
                      ),
                      onPressed:
                          (_isTesting || _isSaving || _isLoading)
                              ? null
                              : _handleTestNotification,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isTesting)
                              const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            else
                              AppIcon.duotone(
                                SolarIconsBoldDuotone.bellBing,
                                size: 17,
                                color: isDark ? _gold : _navy,
                              ),
                            const SizedBox(width: 6),
                            const Text(
                              'Tes Notifikasi',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _orange,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 13,
                        ),
                      ),
                      onPressed:
                          (_isSaving || _isLoading) ? null : _handleSave,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isSaving)
                              const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            else
                              const AppIcon.duotone(
                                SolarIconsBoldDuotone.diskette,
                                size: 17,
                                color: Colors.white,
                                secondaryColor: _gold,
                              ),
                            const SizedBox(width: 6),
                            const Text(
                              'Simpan Pengaturan',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleInfoRow({
    required String label,
    required String value,
    required Color mutedColor,
    required Color valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: mutedColor),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}
