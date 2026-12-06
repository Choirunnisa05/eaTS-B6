/// Mengubah angka menjadi format Rupiah, contoh: 15000 -> "Rp 15.000".
String formatRupiah(num value) {
  final digits = value.round().abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}Rp $buffer';
}

/// Mengubah waktu menjadi jam dan menit, contoh: "08:32".
String formatJam(DateTime time) {
  String duaDigit(int n) => n.toString().padLeft(2, '0');
  return '${duaDigit(time.hour)}:${duaDigit(time.minute)}';
}
