import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../models/columnist.dart';
import '../models/columnist_source.dart';
import '../services/app_services.dart';
import '../theme.dart';

/// Köşe yazısı: web görünümü ve okuma modu (sadeleştirilmiş metin).
class ArticleScreen extends StatefulWidget {
  const ArticleScreen({super.key, required this.source, required this.columnist});

  final ColumnistSource source;
  final Columnist columnist;

  @override
  State<ArticleScreen> createState() => _ArticleScreenState();
}

class _ArticleScreenState extends State<ArticleScreen> {
  late final WebViewController _web;
  int _progress = 0;
  bool _readingMode = false;
  Future<ArticleContent>? _article;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      ))
      ..loadRequest(Uri.parse(widget.columnist.articleUrl));
  }

  void _toggleReading() {
    setState(() {
      _readingMode = !_readingMode;
      if (_readingMode) {
        _article ??= AppScope.of(context)
            .columnists
            .fetchArticle(widget.source, widget.columnist.articleUrl);
      }
    });
  }

  Future<void> _openExternal() async {
    try {
      await launchUrl(Uri.parse(widget.columnist.articleUrl),
          mode: LaunchMode.externalApplication);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sayfa tarayıcıda açılamadı.')));
    }
  }

  Future<void> _onBack() async {
    if (!_readingMode && await _web.canGoBack()) {
      await _web.goBack();
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.columnist;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(c.author, overflow: TextOverflow.ellipsis),
          actions: <Widget>[
            IconButton(
              tooltip: _readingMode ? 'Web görünümü' : 'Okuma modu',
              icon: Image.asset(
                _readingMode
                    ? 'assets/images/okuukirmizi.png'
                    : 'assets/images/okuu.png',
                width: 36,
                height: 24,
                fit: BoxFit.contain,
              ),
              onPressed: _toggleReading,
            ),
            IconButton(
              tooltip: 'Tarayıcıda aç',
              icon: const Icon(Icons.open_in_browser),
              onPressed: _openExternal,
            ),
          ],
          bottom: !_readingMode && _progress < 100
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(3),
                  child: LinearProgressIndicator(
                    value: _progress / 100,
                    minHeight: 3,
                  ),
                )
              : null,
        ),
        body: _readingMode
            ? _ReadingView(future: _article!, columnist: c)
            : WebViewWidget(controller: _web),
      ),
    );
  }
}

class _ReadingView extends StatelessWidget {
  const _ReadingView({required this.future, required this.columnist});

  final Future<ArticleContent> future;
  final Columnist columnist;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ArticleContent>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final article = snapshot.data;
        if (snapshot.hasError || article == null || article.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Yazı okuma modunda açılamadı. Web görünümünü deneyin.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        final headline =
            article.headline.isNotEmpty ? article.headline : columnist.title;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Text(
              columnist.author,
              style: const TextStyle(
                color: AppColors.author,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              headline,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            if (article.siteName.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Text(article.siteName,
                  style: const TextStyle(color: AppColors.muted)),
            ],
            const Divider(height: 28),
            for (final p in article.paragraphs)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: SelectableText(
                  p,
                  style: const TextStyle(fontSize: 17, height: 1.5),
                ),
              ),
          ],
        );
      },
    );
  }
}
