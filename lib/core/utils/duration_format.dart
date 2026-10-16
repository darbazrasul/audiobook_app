extension DurationFormat on Duration {
  /// `4:05`, `1:02:09`
  String get clock {
    final negative = isNegative;
    final d = abs();
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    final body = h > 0
        ? '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}'
        : '$m:${s.toString().padLeft(2, '0')}';
    return negative ? '-$body' : body;
  }

  /// `45 min`, `2 h 10 min`, `30 sec`
  String get humanized {
    if (inMinutes < 1) return '${inSeconds.clamp(0, 59)} sec';
    final h = inHours;
    final m = inMinutes.remainder(60);
    if (h == 0) return '$m min';
    if (m == 0) return '$h h';
    return '$h h $m min';
  }
}

extension ByteFormat on int {
  /// `830 KB`, `24.6 MB`
  String get bytesLabel {
    if (this < 1024) return '$this B';
    const units = ['KB', 'MB', 'GB'];
    var value = this / 1024;
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }
    final digits = value >= 100 || unit == 0 ? 0 : 1;
    return '${value.toStringAsFixed(digits)} ${units[unit]}';
  }
}
