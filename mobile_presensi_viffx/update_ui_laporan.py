# 1. Update laporan_realtime_tab.dart
with open('mobile_presensi_viffx/lib/screens/admin/tabs/laporan_realtime_tab.dart', 'r', encoding='utf-8') as f:
    text1 = f.read()

target1 = """                Padding(
                  padding: EdgeInsets.fromLTRB(
                    18,
                    MediaQuery.of(context).padding.top + 10,
                    18,
                    58,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            liveClockStr.length >= 5
                                ? liveClockStr.substring(0, 5)
                                : liveClockStr,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Row(
                            children: const [
                              Icon(Icons.wifi, size: 14, color: Colors.white),
                              SizedBox(width: 6),
                              Icon(
                                Icons.battery_full,
                                size: 15,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      Row(
                        children: [
                          Container(
                            width: 46,"""

replacement1 = """                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 58),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 46,"""

assert target1 in text1, "target1 not found in laporan_realtime_tab.dart"
text1 = text1.replace(target1, replacement1, 1)

# Also close SafeArea for laporan_realtime_tab.dart
# The Padding child was closed. We need to add ) for SafeArea.
# Let's see how the Padding closes in laporan_realtime_tab.dart
closing_target1 = """                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // --- 2. Overlapping Hero Operational Card ---"""

closing_replacement1 = """                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // --- 2. Overlapping Hero Operational Card ---"""

assert closing_target1 in text1, "closing_target1 not found in laporan_realtime_tab.dart"
text1 = text1.replace(closing_target1, closing_replacement1, 1)

with open('mobile_presensi_viffx/lib/screens/admin/tabs/laporan_realtime_tab.dart', 'w', encoding='utf-8') as f:
    f.write(text1)
print("Updated laporan_realtime_tab.dart successfully!")
