import 'dart:async';
import 'radar_location.dart';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class RadarScreen extends StatefulWidget {
  const RadarScreen({
    super.key,
    required this.uri,
  });

  final Uri uri;

  @override
  State<RadarScreen> createState() =>
      _RadarScreenState();
}

class _RadarScreenState extends State<RadarScreen> {
  late final WebViewController _webView;

  Timer? _retryTimer;

  bool _ready = false;
  bool _failed = false;

  int _retries = 0;
  bool _locating = false;

  @override
  void initState() {
    super.initState();

    _webView = WebViewController()
      ..setJavaScriptMode(
        JavaScriptMode.unrestricted,
      )
      ..setBackgroundColor(
        const Color(0xFFF2F7FA),
      )
      ..addJavaScriptChannel(
        'SeaPointRadar',
        onMessageReceived: (message) {
          if (!mounted) return;

          if (message.message == 'ready') {
            unawaited(_webView.runJavaScript(
              'window.seapointUseNativeInfo && window.seapointUseNativeInfo(); window.seapointEnableNativeLocation && window.seapointEnableNativeLocation();',
            ).catchError((_) {}));
            _retryTimer?.cancel();

            setState(() {
              _ready = true;
              _failed = false;
            });

          } else if (message.message == 'locate') {
            unawaited(_locate());
          } else if (message.message == 'error') {
            setState(() {
              _failed = true;
            });
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) async {
            if (!mounted || _ready) return;

            try {
              final result =
                  await _webView
                      .runJavaScriptReturningResult(
                "Boolean(document.getElementById('map'))",
              );

              if (!mounted || _ready) return;

              if (result.toString() != 'true') {
                _scheduleReload();
              }

            } catch (_) {
              _scheduleReload();
            }
          },
          onWebResourceError: (error) {
            if (
              error.isForMainFrame == true &&
              mounted &&
              !_ready
            ) {
              _scheduleReload();
            }
          },
        ),
      )
      ..loadRequest(widget.uri);
  }

  Future<void> _locate() async {
    if (_locating) return;
    _locating = true;
    try {
      final page = Uri.tryParse(await _webView.currentUrl() ?? '');
      if (page == null || page.origin != widget.uri.origin || page.path != widget.uri.path) return;
      final result = await currentRadarLocation();
      if (!mounted) return;
      final current = Uri.tryParse(await _webView.currentUrl() ?? '');
      if (current == null || current.origin != widget.uri.origin || current.path != widget.uri.path) return;
      await _webView.runJavaScript(result.script);
    } catch (_) {
      if (mounted) {
        await _webView.runJavaScript(
          'window.seapointLocationError && window.seapointLocationError("unavailable");',
        ).catchError((_) {});
      }
    } finally {
      _locating = false;
    }
  }

  void _scheduleReload() {
    if (!mounted || _ready) return;

    _retryTimer?.cancel();

    if (_retries >= 8) {
      setState(() {
        _failed = true;
      });
      return;
    }

    _retryTimer = Timer(
      const Duration(seconds: 7),
      () {
        if (!mounted || _ready) return;

        _retries++;
        _webView.reload();
      },
    );
  }

  void _retry() {
    _retryTimer?.cancel();
    _retries = 0;

    setState(() {
      _failed = false;
      _ready = false;
    });

    _webView.reload();
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'SeaPoint Rain Radar',
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton.filled(
              tooltip: 'Map information and credits',
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xA31E2731),
                foregroundColor: Colors.white,
                minimumSize: const Size(34, 34),
                padding: const EdgeInsets.all(7),
              ),
              icon: const Icon(Icons.info_outline, size: 18),
              onPressed: _ready ? () {
                unawaited(_webView.runJavaScript(
                  'window.seapointToggleInfo && window.seapointToggleInfo();',
                ).catchError((_) {}));
              } : null,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(
            controller: _webView,
          ),
          if (!_ready)
            Positioned.fill(
              child: ColoredBox(
                color: const Color(0xFFF2F7FA),
                child: Center(
                  child: Column(
                    mainAxisSize:
                        MainAxisSize.min,
                    children: [
                      if (!_failed)
                        const CircularProgressIndicator(),

                      const SizedBox(height: 20),

                      Text(
                        _failed
                            ? 'Radar is temporarily unavailable'
                            : 'Loading latest rain radar...',
                        textAlign: TextAlign.center,
                      ),

                      if (_failed)
                        TextButton(
                          onPressed: _retry,
                          child: const Text('Retry'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
