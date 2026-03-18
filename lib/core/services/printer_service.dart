import 'package:flutter_thermal_printer/flutter_thermal_printer.dart';
import 'package:flutter_thermal_printer/utils/printer.dart';
import 'package:intl/intl.dart';
import 'package:pos_offline/core/utils/currency_formatter.dart';

class PrinterService {
  static final PrinterService _instance = PrinterService._internal();
  factory PrinterService() => _instance;
  PrinterService._internal();

  final FlutterThermalPrinter _printer = FlutterThermalPrinter.instance;
  
  Printer? _connectedPrinter;

  Future<void> startScan() async {
    await _printer.getPrinters(connectionTypes: [ConnectionType.BLE]);
  }

  void stopScan() {
    _printer.stopScan();
  }

  Stream<List<Printer>> get devicesStream => _printer.devicesStream;

  Future<bool> isConnected() async {
    return _connectedPrinter?.isConnected ?? false;
  }

  Future<void> connect(Printer device) async {
    final success = await _printer.connect(device);
    if (success) {
      _connectedPrinter = device;
    }
  }

  Future<void> disconnect() async {
    if (_connectedPrinter != null) {
      await _printer.disconnect(_connectedPrinter!);
      _connectedPrinter = null;
    }
  }

  Future<void> printReceipt({
    required List<Map<String, dynamic>> items,
    required double total,
    required double received,
    required double change,
    required String method,
    String? transactionId,
  }) async {
    if (_connectedPrinter == null) return;
    
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    List<int> bytes = [];

    String date = DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now());
    transactionId ??= 'INV-${DateFormat('yyyyMMddHHmmss').format(DateTime.now())}';

    bytes += generator.text("SUCCESS POS", styles: const PosStyles(align: PosAlign.center, height: PosTextSize.size2, width: PosTextSize.size2));
    bytes += generator.text("Jl. Raya No. 123", styles: const PosStyles(align: PosAlign.center));
    bytes += generator.text("Telp: 08123456789", styles: const PosStyles(align: PosAlign.center));
    bytes += generator.text("--------------------------------", styles: const PosStyles(align: PosAlign.center));
    
    bytes += generator.row([
      PosColumn(text: 'ID:', width: 3),
      PosColumn(text: transactionId, width: 9),
    ]);
    bytes += generator.row([
      PosColumn(text: 'Tgl:', width: 3),
      PosColumn(text: date, width: 9),
    ]);
    bytes += generator.row([
      PosColumn(text: 'Kasir:', width: 3),
      PosColumn(text: 'Administrator', width: 9),
    ]);
    bytes += generator.row([
      PosColumn(text: 'Metode:', width: 3),
      PosColumn(text: method, width: 9),
    ]);
    bytes += generator.text("--------------------------------");

    for (var item in items) {
      String name = item['name'] ?? 'Produk';
      int qty = item['quantity'] ?? 1;
      double price = item['price'] ?? 0;
      double subtotal = price * qty;
      
      bytes += generator.text(name);
      bytes += generator.row([
        PosColumn(text: "$qty x ${CurrencyFormatter.formatNoSymbol(price)}", width: 6),
        PosColumn(text: CurrencyFormatter.formatNoSymbol(subtotal), width: 6, styles: const PosStyles(align: PosAlign.right)),
      ]);
    }
    
    bytes += generator.text("--------------------------------");
    
    bytes += generator.row([
      PosColumn(text: 'TOTAL:', width: 6, styles: const PosStyles(bold: true)),
      PosColumn(text: CurrencyFormatter.formatNoSymbol(total), width: 6, styles: const PosStyles(bold: true, align: PosAlign.right)),
    ]);
    bytes += generator.row([
      PosColumn(text: 'BAYAR:', width: 6),
      PosColumn(text: CurrencyFormatter.formatNoSymbol(received), width: 6, styles: const PosStyles(align: PosAlign.right)),
    ]);
    bytes += generator.row([
      PosColumn(text: 'KEMBALI:', width: 6),
      PosColumn(text: CurrencyFormatter.formatNoSymbol(change), width: 6, styles: const PosStyles(align: PosAlign.right)),
    ]);
    
    bytes += generator.text("--------------------------------");
    bytes += generator.text("TERIMA KASIH", styles: const PosStyles(align: PosAlign.center, bold: true));
    bytes += generator.text("SELAMAT BELANJA KEMBALI", styles: const PosStyles(align: PosAlign.center));
    bytes += generator.feed(2);
    
    try {
      bytes += generator.cut();
    } catch (_) {}

    await _printer.printData(_connectedPrinter!, bytes);
  }
}
