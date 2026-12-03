import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/app_theme.dart';
import '../core/smile_stores.dart';

class SmileStoreMap extends StatefulWidget {
  final List<SmileStore> stores;
  final ValueChanged<SmileStore> onSelected;

  const SmileStoreMap({
    super.key,
    required this.stores,
    required this.onSelected,
  });

  @override
  State<SmileStoreMap> createState() => _SmileStoreMapState();
}

class _SmileStoreMapState extends State<SmileStoreMap> {
  WebViewController? _controller;
  Timer? _timeout;
  bool _loading = true;
  String? _errorMessage;
  int _loadId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loadId = ++_loadId;
    _timeout?.cancel();
    setState(() {
      _controller = null;
      _loading = true;
      _errorMessage = null;
    });
    void fail([String? reason]) {
      if (!mounted || loadId != _loadId) return;
      _timeout?.cancel();
      setState(() {
        _errorMessage = switch (reason) {
          'webgl' => 'На этом устройстве WebView не поддерживает карту 2ГИС.',
          'style' => '2ГИС не загрузил оформление карты.',
          'script' => 'Не удалось загрузить библиотеку 2ГИС.',
          'timeout' => 'Карта 2ГИС не ответила вовремя.',
          _ => 'Не удалось открыть карту 2ГИС.',
        };
        _controller = null;
        _loading = false;
      });
    }

    try {
      final template = await rootBundle.loadString('assets/smile_map.html');
      if (!mounted || loadId != _loadId) return;
      final config = jsonEncode({
        'key': twoGisApiKey,
        'stores': widget.stores.map((store) => store.toJson()).toList(),
      }).replaceAll('<', r'\u003c');
      final controller = WebViewController();
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.addJavaScriptChannel(
        'SmileMap',
        onMessageReceived: (message) {
          if (!mounted || loadId != _loadId || _errorMessage != null) return;
          try {
            final data = jsonDecode(message.message) as Map<String, dynamic>;
            switch (data['type']) {
              case 'ready':
                _timeout?.cancel();
                if (_loading) setState(() => _loading = false);
              case 'error':
                final reason = data['reason'];
                fail(reason is String ? reason : null);
              case 'select':
                for (final store in widget.stores) {
                  if (store.id == data['id']) {
                    widget.onSelected(store);
                    break;
                  }
                }
            }
          } on FormatException {
            fail();
          }
        },
      );
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onWebResourceError: (error) {
            if (error.isForMainFrame == true) fail();
          },
        ),
      );
      if (!mounted || loadId != _loadId) return;
      setState(() => _controller = controller);
      _timeout = Timer(const Duration(seconds: 12), () => fail('timeout'));
      await controller.loadHtmlString(
        template.replaceFirst('__MAP_CONFIG__', config),
      );
    } catch (_) {
      fail();
    }
  }

  @override
  void dispose() {
    _timeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage case final message?) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(message, textAlign: TextAlign.center),
          ),
          TextButton(
            onPressed: _load,
            child: const Text('Повторить загрузку карты'),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: widget.stores.length,
              itemBuilder: (context, index) {
                final store = widget.stores[index];
                return ListTile(
                  leading: const Icon(Icons.storefront_outlined),
                  title: Text(store.name),
                  subtitle: Text(store.address),
                  onTap: () => widget.onSelected(store),
                );
              },
            ),
          ),
        ],
      );
    }
    return Stack(
      children: [
        if (_controller != null)
          Positioned.fill(child: WebViewWidget(controller: _controller!)),
        if (_loading)
          const Positioned.fill(
            child: ColoredBox(
              color: HomeColors.background,
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Загрузка карты',
                ),
              ),
            ),
          ),
      ],
    );
  }
}
