import 'package:flutter/material.dart';
import 'package:solar_icons/solar_icons.dart';

/// Pasangan ikon [SolarIconsBold] (lapisan bulk/duotone) dan [SolarIconsOutline]
/// (lapisan garis tajam) untuk membentuk gaya Bold Duotone yang seragam.
class SolarIconData {
  final IconData bold;
  final IconData outline;

  const SolarIconData(this.bold, this.outline);
}

/// Kumpulan konstanta ikon Solar Bold Duotone berbasis paket `solar_icons`.
abstract final class SolarIconsBoldDuotone {
  // Navigasi & Aksi Umum
  static const home2 = SolarIconData(
    SolarIconsBold.home2,
    SolarIconsOutline.home2,
  );
  static const refresh = SolarIconData(
    SolarIconsBold.refresh,
    SolarIconsOutline.refresh,
  );
  static const refreshCircle = SolarIconData(
    SolarIconsBold.refreshCircle,
    SolarIconsOutline.refreshCircle,
  );
  static const restart = SolarIconData(
    SolarIconsBold.restart,
    SolarIconsOutline.restart,
  );
  static const undoLeftRound = SolarIconData(
    SolarIconsBold.undoLeftRound,
    SolarIconsOutline.undoLeftRound,
  );
  static const closeCircle = SolarIconData(
    SolarIconsBold.closeCircle,
    SolarIconsOutline.closeCircle,
  );
  static const checkCircle = SolarIconData(
    SolarIconsBold.checkCircle,
    SolarIconsOutline.checkCircle,
  );
  static const verifiedCheck = SolarIconData(
    SolarIconsBold.verifiedCheck,
    SolarIconsOutline.verifiedCheck,
  );
  static const magnifier = SolarIconData(
    SolarIconsBold.magnifier,
    SolarIconsOutline.magnifier,
  );
  static const magnifierZoomIn = SolarIconData(
    SolarIconsBold.magnifierZoomIn,
    SolarIconsOutline.magnifierZoomIn,
  );
  static const filter = SolarIconData(
    SolarIconsBold.filter,
    SolarIconsOutline.filter,
  );
  static const altArrowDown = SolarIconData(
    SolarIconsBold.altArrowDown,
    SolarIconsOutline.altArrowDown,
  );
  static const altArrowUp = SolarIconData(
    SolarIconsBold.altArrowUp,
    SolarIconsOutline.altArrowUp,
  );
  static const altArrowRight = SolarIconData(
    SolarIconsBold.altArrowRight,
    SolarIconsOutline.altArrowRight,
  );
  static const altArrowLeft = SolarIconData(
    SolarIconsBold.altArrowLeft,
    SolarIconsOutline.altArrowLeft,
  );
  static const pen2 = SolarIconData(
    SolarIconsBold.pen2,
    SolarIconsOutline.pen2,
  );
  static const penNewSquare = SolarIconData(
    SolarIconsBold.penNewSquare,
    SolarIconsOutline.penNewSquare,
  );
  static const trashBinTrash = SolarIconData(
    SolarIconsBold.trashBinTrash,
    SolarIconsOutline.trashBinTrash,
  );
  static const diskette = SolarIconData(
    SolarIconsBold.diskette,
    SolarIconsOutline.diskette,
  );
  static const copy = SolarIconData(
    SolarIconsBold.copy,
    SolarIconsOutline.copy,
  );
  static const plain2 = SolarIconData(
    SolarIconsBold.plain2,
    SolarIconsOutline.plain2,
  );
  static const upload = SolarIconData(
    SolarIconsBold.upload,
    SolarIconsOutline.upload,
  );
  static const download = SolarIconData(
    SolarIconsBold.download,
    SolarIconsOutline.download,
  );
  static const fileDownload = SolarIconData(
    SolarIconsBold.fileDownload,
    SolarIconsOutline.fileDownload,
  );
  static const addCircle = SolarIconData(
    SolarIconsBold.addCircle,
    SolarIconsOutline.addCircle,
  );
  static const minusCircle = SolarIconData(
    SolarIconsBold.minusCircle,
    SolarIconsOutline.minusCircle,
  );
  static const settings = SolarIconData(
    SolarIconsBold.settings,
    SolarIconsOutline.settings,
  );

  // Autentikasi & Keamanan
  static const login = SolarIconData(
    SolarIconsBold.login,
    SolarIconsOutline.login,
  );
  static const login2 = SolarIconData(
    SolarIconsBold.login_2,
    SolarIconsOutline.login_2,
  );
  static const logout = SolarIconData(
    SolarIconsBold.logout,
    SolarIconsOutline.logout,
  );
  static const logout2 = SolarIconData(
    SolarIconsBold.logout_2,
    SolarIconsOutline.logout_2,
  );
  static const exit = SolarIconData(
    SolarIconsBold.exit,
    SolarIconsOutline.exit,
  );
  static const lock = SolarIconData(
    SolarIconsBold.lock,
    SolarIconsOutline.lock,
  );
  static const lockKeyhole = SolarIconData(
    SolarIconsBold.lockKeyhole,
    SolarIconsOutline.lockKeyhole,
  );
  static const key = SolarIconData(
    SolarIconsBold.key,
    SolarIconsOutline.key,
  );
  static const keySquare = SolarIconData(
    SolarIconsBold.keySquare,
    SolarIconsOutline.keySquare,
  );
  static const eye = SolarIconData(
    SolarIconsBold.eye,
    SolarIconsOutline.eye,
  );
  static const eyeClosed = SolarIconData(
    SolarIconsBold.eyeClosed,
    SolarIconsOutline.eyeClosed,
  );
  static const shieldCheck = SolarIconData(
    SolarIconsBold.shieldCheck,
    SolarIconsOutline.shieldCheck,
  );
  static const shieldUser = SolarIconData(
    SolarIconsBold.shieldUser,
    SolarIconsOutline.shieldUser,
  );
  static const shieldCross = SolarIconData(
    SolarIconsBold.shieldCross,
    SolarIconsOutline.shieldCross,
  );
  static const faceScanSquare = SolarIconData(
    SolarIconsBold.faceScanSquare,
    SolarIconsOutline.faceScanSquare,
  );
  static const faceScanCircle = SolarIconData(
    SolarIconsBold.faceScanCircle,
    SolarIconsOutline.faceScanCircle,
  );

  // Pengguna & Profil
  static const user = SolarIconData(
    SolarIconsBold.user,
    SolarIconsOutline.user,
  );
  static const userCircle = SolarIconData(
    SolarIconsBold.userCircle,
    SolarIconsOutline.userCircle,
  );
  static const userPlus = SolarIconData(
    SolarIconsBold.userPlus,
    SolarIconsOutline.userPlus,
  );
  static const userMinus = SolarIconData(
    SolarIconsBold.userMinus,
    SolarIconsOutline.userMinus,
  );
  static const userCross = SolarIconData(
    SolarIconsBold.userCross,
    SolarIconsOutline.userCross,
  );
  static const userCheck = SolarIconData(
    SolarIconsBold.userCheck,
    SolarIconsOutline.userCheck,
  );
  static const usersGroupRounded = SolarIconData(
    SolarIconsBold.usersGroupRounded,
    SolarIconsOutline.usersGroupRounded,
  );
  static const usersGroupTwoRounded = SolarIconData(
    SolarIconsBold.usersGroupTwoRounded,
    SolarIconsOutline.usersGroupTwoRounded,
  );

  // Waktu, Jadwal & Kalender
  static const clockCircle = SolarIconData(
    SolarIconsBold.clockCircle,
    SolarIconsOutline.clockCircle,
  );
  static const alarm = SolarIconData(
    SolarIconsBold.alarm,
    SolarIconsOutline.alarm,
  );
  static const history = SolarIconData(
    SolarIconsBold.history,
    SolarIconsOutline.history,
  );
  static const calendar = SolarIconData(
    SolarIconsBold.calendar,
    SolarIconsOutline.calendar,
  );
  static const calendarDate = SolarIconData(
    SolarIconsBold.calendarDate,
    SolarIconsOutline.calendarDate,
  );
  static const calendarMark = SolarIconData(
    SolarIconsBold.calendarMark,
    SolarIconsOutline.calendarMark,
  );
  static const calendarMinimalistic = SolarIconData(
    SolarIconsBold.calendarMinimalistic,
    SolarIconsOutline.calendarMinimalistic,
  );

  // Dokumen, Laporan, Izin & Kantor
  static const chartSquare = SolarIconData(
    SolarIconsBold.chartSquare,
    SolarIconsOutline.chartSquare,
  );
  static const chart2 = SolarIconData(
    SolarIconsBold.chart_2,
    SolarIconsOutline.chart_2,
  );
  static const clipboardCheck = SolarIconData(
    SolarIconsBold.clipboardCheck,
    SolarIconsOutline.clipboardCheck,
  );
  static const clipboardText = SolarIconData(
    SolarIconsBold.clipboardText,
    SolarIconsOutline.clipboardText,
  );
  static const clipboardList = SolarIconData(
    SolarIconsBold.clipboardList,
    SolarIconsOutline.clipboardList,
  );
  static const documentText = SolarIconData(
    SolarIconsBold.documentText,
    SolarIconsOutline.documentText,
  );
  static const documentAdd = SolarIconData(
    SolarIconsBold.documentAdd,
    SolarIconsOutline.documentAdd,
  );
  static const folderWithFiles = SolarIconData(
    SolarIconsBold.folderWithFiles,
    SolarIconsOutline.folderWithFiles,
  );
  static const folderOpen = SolarIconData(
    SolarIconsBold.folderOpen,
    SolarIconsOutline.folderOpen,
  );
  static const bookBookmark = SolarIconData(
    SolarIconsBold.bookBookmark,
    SolarIconsOutline.bookBookmark,
  );
  static const buildings = SolarIconData(
    SolarIconsBold.buildings,
    SolarIconsOutline.buildings,
  );
  static const buildings2 = SolarIconData(
    SolarIconsBold.buildings_2,
    SolarIconsOutline.buildings_2,
  );
  static const inbox = SolarIconData(
    SolarIconsBold.inbox,
    SolarIconsOutline.inbox,
  );

  // Lokasi, Kontak, Media & Status
  static const mapPoint = SolarIconData(
    SolarIconsBold.mapPoint,
    SolarIconsOutline.mapPoint,
  );
  static const gps = SolarIconData(
    SolarIconsBold.gps,
    SolarIconsOutline.gps,
  );
  static const letter = SolarIconData(
    SolarIconsBold.letter,
    SolarIconsOutline.letter,
  );
  static const phone = SolarIconData(
    SolarIconsBold.phone,
    SolarIconsOutline.phone,
  );
  static const hashtag = SolarIconData(
    SolarIconsBold.hashtag,
    SolarIconsOutline.hashtag,
  );
  static const sun = SolarIconData(
    SolarIconsBold.sun,
    SolarIconsOutline.sun,
  );
  static const sun2 = SolarIconData(
    SolarIconsBold.sun2,
    SolarIconsOutline.sun2,
  );
  static const moon = SolarIconData(
    SolarIconsBold.moon,
    SolarIconsOutline.moon,
  );
  static const infoCircle = SolarIconData(
    SolarIconsBold.infoCircle,
    SolarIconsOutline.infoCircle,
  );
  static const dangerCircle = SolarIconData(
    SolarIconsBold.dangerCircle,
    SolarIconsOutline.dangerCircle,
  );
  static const dangerTriangle = SolarIconData(
    SolarIconsBold.dangerTriangle,
    SolarIconsOutline.dangerTriangle,
  );
  static const forbiddenCircle = SolarIconData(
    SolarIconsBold.forbiddenCircle,
    SolarIconsOutline.forbiddenCircle,
  );
  static const galleryRemove = SolarIconData(
    SolarIconsBold.galleryRemove,
    SolarIconsOutline.galleryRemove,
  );
  static const gallery = SolarIconData(
    SolarIconsBold.gallery,
    SolarIconsOutline.gallery,
  );
  static const camera = SolarIconData(
    SolarIconsBold.camera,
    SolarIconsOutline.camera,
  );
  static const flashlightOn = SolarIconData(
    SolarIconsBold.flashlightOn,
    SolarIconsOutline.flashlightOn,
  );
  static const flashlight = SolarIconData(
    SolarIconsBold.flashlight,
    SolarIconsOutline.flashlight,
  );
  static const bellBing = SolarIconData(
    SolarIconsBold.bellBing,
    SolarIconsOutline.bellBing,
  );
  static const paperclip = SolarIconData(
    SolarIconsBold.paperclip,
    SolarIconsOutline.paperclip,
  );
  static const paperclip2 = SolarIconData(
    SolarIconsBold.paperclip2,
    SolarIconsOutline.paperclip2,
  );
  static const health = SolarIconData(
    SolarIconsBold.health,
    SolarIconsOutline.health,
  );
}

/// Widget ikon aplikasi seragam bergaya Bold Duotone berbasis `solar_icons`
/// dengan harmonisasi aksen utama `#E8630A` (oranye) & `#FCD900` (kuning emas).
class AppIcon extends StatelessWidget {
  static const Color primaryOrange = Color(0xFFE8630A);
  static const Color secondaryGold = Color(0xFFFCD900);

  final String? name;
  final SolarIconData? duotoneIcon;
  final double? size;
  final Color? color;
  final Color? secondaryColor;
  final double? fillOpacity;

  const AppIcon(
    String this.name, {
    super.key,
    this.size,
    this.color,
    this.secondaryColor,
    this.fillOpacity,
  }) : duotoneIcon = null;

  const AppIcon.duotone(
    SolarIconData icon, {
    super.key,
    this.size,
    this.color,
    this.secondaryColor,
    this.fillOpacity,
  }) : name = null,
       duotoneIcon = icon;

  static const Map<String, SolarIconData> _iconMap = {
    // Navigasi & Aksi Umum
    'home': SolarIconsBoldDuotone.home2,
    'home2': SolarIconsBoldDuotone.home2,
    'home_2': SolarIconsBoldDuotone.home2,
    'refresh': SolarIconsBoldDuotone.refresh,
    'refresh_circle': SolarIconsBoldDuotone.refreshCircle,
    'rotate-ccw': SolarIconsBoldDuotone.undoLeftRound,
    'close': SolarIconsBoldDuotone.closeCircle,
    'x-circle': SolarIconsBoldDuotone.closeCircle,
    'check-circle': SolarIconsBoldDuotone.checkCircle,
    'tick_circle': SolarIconsBoldDuotone.checkCircle,
    'verify': SolarIconsBoldDuotone.verifiedCheck,
    'verifiedCheck': SolarIconsBoldDuotone.verifiedCheck,
    'search': SolarIconsBoldDuotone.magnifier,
    'filter-x': SolarIconsBoldDuotone.filter,
    'chevron-down': SolarIconsBoldDuotone.altArrowDown,
    'chevron-up': SolarIconsBoldDuotone.altArrowUp,
    'chevron-right': SolarIconsBoldDuotone.altArrowRight,
    'arrow-left': SolarIconsBoldDuotone.altArrowLeft,
    'edit': SolarIconsBoldDuotone.pen2,
    'trash-2': SolarIconsBoldDuotone.trashBinTrash,
    'save': SolarIconsBoldDuotone.diskette,
    'copy': SolarIconsBoldDuotone.copy,
    'send': SolarIconsBoldDuotone.plain2,
    'upload': SolarIconsBoldDuotone.upload,
    'download': SolarIconsBoldDuotone.fileDownload,

    // Autentikasi & Keamanan
    'log-in': SolarIconsBoldDuotone.login2,
    'login': SolarIconsBoldDuotone.login2,
    'log-out': SolarIconsBoldDuotone.logout2,
    'logout': SolarIconsBoldDuotone.logout2,
    'logout2': SolarIconsBoldDuotone.logout2,
    'exit': SolarIconsBoldDuotone.exit,
    'lock': SolarIconsBoldDuotone.lock,
    'key': SolarIconsBoldDuotone.key,
    'key-round': SolarIconsBoldDuotone.keySquare,
    'eye': SolarIconsBoldDuotone.eye,
    'eye-off': SolarIconsBoldDuotone.eyeClosed,
    'shield-check': SolarIconsBoldDuotone.shieldCheck,
    'shieldCheck': SolarIconsBoldDuotone.shieldCheck,
    'shield_tick': SolarIconsBoldDuotone.shieldCheck,
    'shield-user': SolarIconsBoldDuotone.shieldUser,
    'security_user': SolarIconsBoldDuotone.shieldUser,
    'shield-off': SolarIconsBoldDuotone.shieldCross,
    'scan-face': SolarIconsBoldDuotone.faceScanSquare,
    'scan': SolarIconsBoldDuotone.faceScanSquare,
    'faceScanSquare': SolarIconsBoldDuotone.faceScanSquare,
    'faceScanCircle': SolarIconsBoldDuotone.faceScanCircle,

    // Pengguna & Profil
    'user': SolarIconsBoldDuotone.user,
    'user_square': SolarIconsBoldDuotone.userCircle,
    'userCircle': SolarIconsBoldDuotone.userCircle,
    'profile_circle': SolarIconsBoldDuotone.userCircle,
    'user-plus': SolarIconsBoldDuotone.userPlus,
    'user-x': SolarIconsBoldDuotone.userCross,
    'user_minus': SolarIconsBoldDuotone.userMinus,
    'user_remove': SolarIconsBoldDuotone.userCross,
    'userCross': SolarIconsBoldDuotone.userCross,
    'user_tick': SolarIconsBoldDuotone.userCheck,
    'userCheck': SolarIconsBoldDuotone.userCheck,
    'user-cog': SolarIconsBoldDuotone.usersGroupTwoRounded,
    'profile_2user': SolarIconsBoldDuotone.usersGroupTwoRounded,
    'usersGroupTwoRounded': SolarIconsBoldDuotone.usersGroupTwoRounded,
    'users': SolarIconsBoldDuotone.usersGroupRounded,
    'people': SolarIconsBoldDuotone.usersGroupRounded,
    'usersGroupRounded': SolarIconsBoldDuotone.usersGroupRounded,

    // Waktu, Jadwal & Kalender
    'clock': SolarIconsBoldDuotone.clockCircle,
    'clockCircle': SolarIconsBoldDuotone.clockCircle,
    'history': SolarIconsBoldDuotone.history,
    'timer_1': SolarIconsBoldDuotone.alarm,
    'alarm': SolarIconsBoldDuotone.alarm,
    'calendar-days': SolarIconsBoldDuotone.calendar,
    'calendar-check': SolarIconsBoldDuotone.calendarMark,
    'calendar_tick': SolarIconsBoldDuotone.calendarMark,
    'calendarMark': SolarIconsBoldDuotone.calendarMark,
    'calendar_remove': SolarIconsBoldDuotone.calendarMinimalistic,
    'calendarMinimalistic': SolarIconsBoldDuotone.calendarMinimalistic,

    // Dokumen, Laporan, Izin & Kantor
    'chart-bar': SolarIconsBoldDuotone.chartSquare,
    'chart_2': SolarIconsBoldDuotone.chartSquare,
    'chartSquare': SolarIconsBoldDuotone.chartSquare,
    'stamp': SolarIconsBoldDuotone.verifiedCheck,
    'clipboard-check': SolarIconsBoldDuotone.clipboardCheck,
    'clipboard_tick': SolarIconsBoldDuotone.clipboardCheck,
    'clipboardCheck': SolarIconsBoldDuotone.clipboardCheck,
    'clipboard-pen': SolarIconsBoldDuotone.clipboardText,
    'clipboard_text': SolarIconsBoldDuotone.clipboardText,
    'clipboard-x': SolarIconsBoldDuotone.documentText,
    'document_text': SolarIconsBoldDuotone.documentText,
    'documentText': SolarIconsBoldDuotone.documentText,
    'document_forward': SolarIconsBoldDuotone.documentAdd,
    'documentAdd': SolarIconsBoldDuotone.documentAdd,
    'document_download': SolarIconsBoldDuotone.fileDownload,
    'note_add': SolarIconsBoldDuotone.documentAdd,
    'task_square': SolarIconsBoldDuotone.clipboardCheck,
    'file-pen': SolarIconsBoldDuotone.folderWithFiles,
    'folder_open': SolarIconsBoldDuotone.folderWithFiles,
    'folderWithFiles': SolarIconsBoldDuotone.folderWithFiles,
    'file-pdf': SolarIconsBoldDuotone.documentText,
    'table': SolarIconsBoldDuotone.clipboardList,
    'book_1': SolarIconsBoldDuotone.bookBookmark,
    'bookBookmark': SolarIconsBoldDuotone.bookBookmark,
    'award': SolarIconsBoldDuotone.bookBookmark,
    'building-2': SolarIconsBoldDuotone.buildings,
    'inbox': SolarIconsBoldDuotone.inbox,

    // Lokasi, Kontak, Media & Status
    'map-pin': SolarIconsBoldDuotone.mapPoint,
    'location': SolarIconsBoldDuotone.mapPoint,
    'mail': SolarIconsBoldDuotone.letter,
    'sms': SolarIconsBoldDuotone.letter,
    'phone': SolarIconsBoldDuotone.phone,
    'call': SolarIconsBoldDuotone.phone,
    'hash': SolarIconsBoldDuotone.hashtag,
    'sun': SolarIconsBoldDuotone.sun,
    'sun_1': SolarIconsBoldDuotone.sun,
    'moon': SolarIconsBoldDuotone.moon,
    'info-circle': SolarIconsBoldDuotone.infoCircle,
    'alert-circle': SolarIconsBoldDuotone.dangerCircle,
    'alert-triangle': SolarIconsBoldDuotone.dangerTriangle,
    'image-off': SolarIconsBoldDuotone.galleryRemove,
    'gallery': SolarIconsBoldDuotone.gallery,
    'camera': SolarIconsBoldDuotone.camera,
    'flash': SolarIconsBoldDuotone.flashlightOn,
    'flash-off': SolarIconsBoldDuotone.flashlight,
    'notification': SolarIconsBoldDuotone.bellBing,
    'settings': SolarIconsBoldDuotone.settings,
  };

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final Color warna =
        color ?? iconTheme.color ?? Theme.of(context).colorScheme.onSurface;
    final double ukuran = size ?? iconTheme.size ?? 24;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final SolarIconData pair =
        duotoneIcon ??
        (_iconMap[name] ?? SolarIconsBoldDuotone.infoCircle);

    final bool isPrimaryOrange =
        (warna.toARGB32() & 0x00FFFFFF) == 0xE8630A;
    final double baseOpacity =
        fillOpacity ?? (isPrimaryOrange ? (isDark ? 0.34 : 0.38) : (isDark ? 0.28 : 0.22));
    final double effectiveAlpha = (baseOpacity * warna.a).clamp(0.0, 1.0);

    final double secBaseAlpha = fillOpacity ??
        (secondaryColor != null && secondaryColor!.a < 1.0
            ? secondaryColor!.a
            : baseOpacity);
    final Color bulkColor = secondaryColor != null
        ? secondaryColor!.withValues(alpha: (secBaseAlpha * warna.a).clamp(0.0, 1.0))
        : (isPrimaryOrange
            ? secondaryGold.withValues(alpha: effectiveAlpha)
            : warna.withValues(alpha: effectiveAlpha));

    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            pair.bold,
            size: ukuran,
            color: bulkColor,
          ),
          Icon(
            pair.outline,
            size: ukuran,
            color: warna,
          ),
        ],
      ),
    );
  }
}
