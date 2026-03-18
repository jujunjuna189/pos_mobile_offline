import 'package:intl/intl.dart';

class CurrencyFormatter {
  static String format(dynamic value) {
    if (value == null) return 'Rp 0';
    
    final number = value is num ? value : double.tryParse(value.toString()) ?? 0;
    
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(number);
  }

  static String formatNoSymbol(dynamic value) {
    if (value == null) return '0';
    
    final number = value is num ? value : double.tryParse(value.toString()) ?? 0;
    
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: '',
      decimalDigits: 0,
    ).format(number).trim();
  }
}
