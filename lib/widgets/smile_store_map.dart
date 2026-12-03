import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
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
          'tiles' => 'Не удалось загрузить офлайн-карту Якутска.',
          'timeout' => 'Загрузка карты заняла слишком много времени.',
          _ => 'Не удалось открыть карту.',
        };
        _controller = null;
        _loading = false;
      });
    }

    try {
      final controller = WebViewController();
      final [
        template,
        leafletCss,
        leafletJs,
        pmtilesJs,
        protomapsJs,
      ] = await Future.wait([
        rootBundle.loadString('assets/smile_map.html'),
        rootBundle.loadString('assets/leaflet/leaflet.css'),
        rootBundle.loadString('assets/leaflet/leaflet.js'),
        rootBundle.loadString('assets/leaflet/pmtiles.js'),
        rootBundle.loadString('assets/leaflet/protomaps-leaflet.js'),
      ]);
      if (!template.contains('__MAP_CONFIG__')) {
        debugPrint('assets/smile_map.html is missing __MAP_CONFIG__');
        fail();
        return;
      }
      final archive = await rootBundle.load('assets/leaflet/yakutsk.pmtiles');
      final bytes = archive.buffer.asUint8List(
        archive.offsetInBytes,
        archive.lengthInBytes,
      );
      if (!mounted || loadId != _loadId) return;
      final config = jsonEncode({
        'stores': widget.stores.map((store) => store.toJson()).toList(),
      }).replaceAll('<', r'\u003c');
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.addJavaScriptChannel(
        'SmileMap',
        onMessageReceived: (message) {
          if (!mounted || loadId != _loadId || _errorMessage != null) return;
          try {
            final data = jsonDecode(message.message);
            if (data is! Map<String, dynamic>) return;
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
      var sentArchive = false;
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) async {
            if (sentArchive || !mounted || loadId != _loadId) return;
            sentArchive = true;
            try {
              // Keep each platform-channel message small enough for Android.
              const chunkSize = 128 * 1024;
              for (var start = 0; start < bytes.length; start += chunkSize) {
                if (!mounted || loadId != _loadId || _errorMessage != null) {
                  return;
                }
                final end = (start + chunkSize).clamp(0, bytes.length);
                final chunk = base64Encode(bytes.sublist(start, end));
                await controller.runJavaScript("appendArchive('$chunk');");
              }
              if (!mounted || loadId != _loadId || _errorMessage != null) {
                return;
              }
              await controller.runJavaScript('void initMap();');
            } catch (_) {
              fail();
            }
          },
          onNavigationRequest: (request) async {
            final uri = Uri.tryParse(request.url);
            if (request.url == 'about:blank') {
              return NavigationDecision.navigate;
            }
            if (uri != null &&
                uri == Uri.https('www.openstreetmap.org', '/copyright')) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            }
            return NavigationDecision.prevent;
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true) fail();
          },
        ),
      );
      if (!mounted || loadId != _loadId) return;
      setState(() => _controller = controller);
      _timeout = Timer(const Duration(seconds: 20), () => fail('timeout'));
      await controller.loadHtmlString(
        template
            .replaceFirst('__LEAFLET_CSS__', leafletCss)
            .replaceFirst('__LEAFLET_JS__', leafletJs)
            .replaceFirst('__PMTILES_JS__', pmtilesJs)
            .replaceFirst('__PROTOMAPS_JS__', protomapsJs)
            .replaceFirst('__MAP_CONFIG__', config),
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
