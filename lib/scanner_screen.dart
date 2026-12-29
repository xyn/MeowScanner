import 'dart:async';

import 'package:barcode/barcode.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zebra_tc/zebra_tc.dart';

Barcode getBarcodeType(String type) {
  switch (type) {
    case 'LABEL-TYPE-CODE128':
      return Barcode.code128();

    case 'LABEL-TYPE-EAN13':
      return Barcode.ean13();

    case 'LABEL-TYPE-CODE39':
      return Barcode.code39();

    case 'LABEL-TYPE-EAN8':
      return Barcode.ean8();

    case 'LABEL-TYPE-UPCA':
      return Barcode.upcA();

    case 'LABEL-TYPE-UPCE':
      return Barcode.upcE();

    case 'LABEL-TYPE-QRCODE':
      return Barcode.qrCode();

    default:
      throw UnsupportedError('Unsupported barcode type: $type');
  }
}

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final _zebra = ZebraTc();
  final List<ZebraScan> _scans = [];
  StreamSubscription<ZebraScan>? _subscription;
  bool _isListening = false;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      await _zebra.createProfile('Meow Scanner');
      print('Profile created');
    } catch (e) {
      print('Init error: $e');
    }
    _startListening();
  }

  void _startListening() {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: const Text('Listening started!')));
    _subscription = _zebra.scanStream.listen((scan) {
      setState(() {
        _scans.insert(0, scan);
        _visible = true;
      });

      Future.delayed(const Duration(milliseconds: 500), () {
        if (!mounted) return;
        setState(() => _visible = false);
      });
    }, onError: (e) => print('Stream error: $e'));

    setState(() => _isListening = true);
  }

  Future<void> _stopListening() async {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: const Text('Listening stopped!')));
    await _subscription?.cancel();
    _subscription = null;
    setState(() => _isListening = false);
  }

  Future<void> _clearScans() {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Are you sure?'),
          content: const SingleChildScrollView(
            child: ListBody(
              children: <Widget>[Text('This will clear all scans :3')],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              child: const Text('Clear'),
              onPressed: () {
                setState(() => _scans.clear());
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: const Text('Meow Scanner'),
            actions: [
              IconButton(
                icon: Icon(_isListening ? Icons.stop : Icons.play_arrow),
                style: _isListening
                    ? null
                    : FilledButton.styleFrom(backgroundColor: Colors.red),
                onPressed: _isListening ? _stopListening : _startListening,
              ),
              if (_scans.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.clear_all),
                  tooltip: 'Clear results',
                  onPressed: _clearScans,
                ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: _scans.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.barcode_reader,
                              size: 64,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No scans yet',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _scans.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) => _ScanTile(
                          scan: _scans[i],
                          index: _scans.length - i,
                        ),
                      ),
              ),
            ],
          ),
        ),
        _visible
            ? Container(
                color: Color.fromARGB(70, 0, 200, 0),
                child: Center(
                  child: Icon(
                    Icons.check_circle,
                    color: Colors.green,
                    size: 128,
                  ),
                ),
              )
            : Container(),
      ],
    );
  }
}

class _ScanTile extends StatelessWidget {
  const _ScanTile({required this.scan, required this.index});

  final ZebraScan scan;
  final int index;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: () {
        showModalBottomSheet(
          showDragHandle: true,
          context: context,
          builder: (context) {
            return Padding(
              padding: const EdgeInsets.only(
                left: 24.0,
                right: 24.0,
                bottom: 12.0,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withValues(alpha: 0.5),
                      spreadRadius: 5,
                      blurRadius: 7,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),

                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: ScannedBarcode(
                    value: scan.barcode,
                    type: scan.symbology,
                  ),
                ),
              ),
            );
          },
        );
      },
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: Text(
          '$index',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onPrimaryContainer,
            fontSize: 12,
          ),
        ),
      ),
      title: Text(
        scan.barcode,
        style: const TextStyle(fontFamily: 'monospace', fontSize: 15),
      ),
      subtitle: Text(scan.symbology.isEmpty ? '—' : scan.symbology),
      trailing: const Icon(Icons.check_circle, color: Colors.green, size: 18),
    );
  }
}

class ScannedBarcode extends StatelessWidget {
  final String value;
  final String type;

  const ScannedBarcode({super.key, required this.value, required this.type});

  @override
  Widget build(BuildContext context) {
    return BarcodeWidget(
      barcode: getBarcodeType(type),
      data: value,
      width: double.infinity,
      height: 100,
      drawText: true,
    );
  }
}
