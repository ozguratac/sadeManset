import 'package:flutter/material.dart';

import '../theme.dart';

/// Veriyi yükler; yüklenirken bekleme, hata olursa mesaj + "Yeniden Dene" gösterir.
/// Veri gelince [builder] ile asıl ekranı oluşturur (koyu zeminli, tam ekran).
class LoadingGate<T> extends StatefulWidget {
  const LoadingGate({
    super.key,
    required this.loader,
    required this.builder,
    required this.message,
    required this.errorMessage,
  });

  final Future<T> Function() loader;
  final Widget Function(BuildContext context, T data) builder;
  final String message;
  final String errorMessage;

  @override
  State<LoadingGate<T>> createState() => _LoadingGateState<T>();
}

class _LoadingGateState<T> extends State<LoadingGate<T>> {
  late Future<T> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.loader();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.hasData) {
          return widget.builder(context, snapshot.data as T);
        }
        final failed = snapshot.connectionState == ConnectionState.done;
        return Scaffold(
          backgroundColor: AppColors.viewerBg,
          appBar: AppBar(),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (failed)
                    const Icon(Icons.wifi_off, color: Colors.white70, size: 48)
                  else
                    const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    failed ? widget.errorMessage : widget.message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  if (failed) ...<Widget>[
                    const SizedBox(height: 16),
                    FilledButton.tonal(
                      onPressed: () =>
                          setState(() => _future = widget.loader()),
                      child: const Text('Yeniden Dene'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
