import 'package:material_ui/material_ui.dart';
import 'package:mangayomi/eval/javascript/service.dart';
import 'package:mangayomi/models/chapter.dart';
import 'package:mangayomi/models/source.dart';
import 'package:mangayomi/providers/l10n_providers.dart';
import 'package:mangayomi/utils/utils.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:mangayomi/services/http/m_client.dart' show webViewEnvironment;

/// Server pages are user actions. They must never enter the media or download queue.
class EpisodeLinks extends StatelessWidget {
  const EpisodeLinks(this.episode, {this.pausePlayback, super.key});
  final VoidCallback? pausePlayback;
  final Chapter episode;

  @override
  Widget build(BuildContext context) {
    final manga = episode.manga.value;
    final url = episode.url;
    if (manga == null ||
        manga.isLocalArchive == true ||
        url == null ||
        manga.lang == null ||
        manga.source == null) {
      return const SizedBox.shrink();
    }
    final source = getSource(
      manga.lang!,
      manga.source!,
      manga.sourceId,
      installedOnly: true,
    );
    if (source == null ||
        !(source.sourceCode?.contains('getEpisodeLinks(') ?? false)) {
      return const SizedBox.shrink();
    }
    return TextButton.icon(
      icon: const Icon(Icons.public),
      label: Text(
        Localizations.localeOf(context).languageCode == 'es'
            ? 'Servidores'
            : 'Servers',
      ),
      onPressed: () {
        final base = Uri.tryParse(source.baseUrl ?? '');
        final ref =
            (url.startsWith('/') && !url.startsWith('//')) ||
                url.startsWith('https://')
            ? base?.resolve(url)
            : null;
        final links = _load(source, url);
        final navigator = Navigator.of(context, rootNavigator: true);
        showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(episode.name ?? source.name ?? ''),
            content: SizedBox(
              width: 420,
              child: FutureBuilder(
                future: links,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const SizedBox(
                      height: 80,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final items = snapshot.data;
                  if (items == null || items.isEmpty) {
                    return Text(context.l10n.video_list_empty);
                  }
                  return ListView(
                    shrinkWrap: true,
                    children: [
                      for (final kind in ['online', 'download'])
                        if (items.any((item) => item.kind == kind)) ...[
                          ListTile(
                            title: Text(
                              kind == 'online'
                                  ? 'Online'
                                  : context.l10n.downloads,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          for (final item in items.where(
                            (item) => item.kind == kind,
                          ))
                            ListTile(
                              leading: Icon(
                                kind == 'online'
                                    ? Icons.public
                                    : Icons.download_outlined,
                              ),
                              title: Text(item.label),
                              subtitle: Text(item.uri.host),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () {
                                Navigator.pop(context);
                                pausePlayback?.call();
                                navigator.push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => EpisodePlayerPage(
                                      label: item.label,
                                      uri: item.uri,
                                      referer: ref,
                                    ),
                                  ),
                                );
                              },
                            ),
                        ],
                    ],
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(MaterialLocalizations.of(context).closeButtonLabel),
              ),
            ],
          ),
        );
      },
    );
  }

  static Future<List<({String label, String kind, Uri uri})>> _load(
    Source source,
    String url,
  ) async {
    final service = JsExtensionService(source);
    try {
      return await service.getEpisodeLinks(url);
    } finally {
      service.dispose();
    }
  }
}

/// Retry once on the provider's original episode page. Third-party frames
/// frequently return errors for unrelated content and must not replace video.
bool useEpisodePageAfterFailure({
  required Uri player,
  required Uri? episode,
  required bool onEpisodePage,
  required bool mainFrame,
  required int status,
}) {
  if (!mainFrame ||
      onEpisodePage ||
      !allowPlayerNavigation(episode) ||
      !allowPlayerNavigation(player) ||
      player == episode)
    return false;
  return status == 403 ||
      status == 404 ||
      status == 410 ||
      (status >= 500 && status < 600);
}

bool allowPlayerNavigation(Uri? uri) {
  return uri != null &&
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty &&
      (!uri.hasPort || uri.port == 443);
}

/// Some extensions supply the provider's HTML player instead of a stream.
/// The page is opened only on selection, separately from native playback.
class EpisodePlayerPage extends StatefulWidget {
  const EpisodePlayerPage({
    super.key,
    required this.label,
    required this.uri,
    this.referer,
  });
  final String label;
  final Uri uri;
  final Uri? referer;
  @override
  State<EpisodePlayerPage> createState() => _EpisodePlayerPageState();
}

class _EpisodePlayerPageState extends State<EpisodePlayerPage> {
  bool failed = false;
  int progress = 0;
  int retry = 0;
  bool showEpisode = false;

  void reopen(bool original) {
    setState(() {
      retry++;
      failed = false;
      progress = 0;
      showEpisode = original;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ref = widget.referer;
    final canSwitch = allowPlayerNavigation(ref) && ref != widget.uri;
    final page = showEpisode && canSwitch ? ref! : widget.uri;

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.label} · ${page.host}'),
        actions: [
          if (canSwitch)
            TextButton.icon(
              icon: const Icon(Icons.switch_video_outlined),
              label: Text(
                showEpisode
                    ? widget.label
                    : Localizations.localeOf(context).languageCode == 'es'
                    ? 'Página del episodio'
                    : 'Episode page',
              ),
              onPressed: () => reopen(!showEpisode),
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: context.l10n.retry,
            onPressed: () => reopen(showEpisode),
          ),
        ],
      ),
      body: !allowPlayerNavigation(page) || failed
          ? Center(child: Text(context.l10n.server_error))
          : SafeArea(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  InAppWebView(
                    key: ValueKey(retry),
                    webViewEnvironment: webViewEnvironment,
                    initialUrlRequest: URLRequest(
                      url: WebUri(page.toString()),
                      headers: {
                        if (!showEpisode &&
                            ref != null &&
                            allowPlayerNavigation(ref))
                          'Referer': ref.toString(),
                      },
                    ),
                    initialSettings: InAppWebViewSettings(
                      allowsInlineMediaPlayback: true,
                      mediaPlaybackRequiresUserGesture: true,
                      javaScriptCanOpenWindowsAutomatically: false,
                      supportMultipleWindows: true,
                      useShouldOverrideUrlLoading: true,
                      useOnDownloadStart: true,
                      allowFileAccess: false,
                      allowFileAccessFromFileURLs: false,
                      allowUniversalAccessFromFileURLs: false,
                    ),
                    onCreateWindow: (_, action) async => false,
                    onPermissionRequest: (_, request) async =>
                        PermissionResponse(
                          resources: request.resources,
                          action: PermissionResponseAction.DENY,
                        ),
                    shouldOverrideUrlLoading: (_, action) async {
                      final uri = action.request.url;
                      if (!allowPlayerNavigation(uri)) {
                        return NavigationActionPolicy.CANCEL;
                      }
                      if (action.isForMainFrame && uri!.host != page.host) {
                        return NavigationActionPolicy.CANCEL;
                      }
                      return NavigationActionPolicy.ALLOW;
                    },
                    onReceivedError: (_, request, error) {
                      if (mounted && request.isForMainFrame == true) {
                        setState(() => failed = true);
                      }
                    },
                    onReceivedHttpError: (_, request, response) {
                      if (mounted &&
                          request.isForMainFrame == true &&
                          (response.statusCode ?? 0) >= 400) {
                        if (useEpisodePageAfterFailure(
                          player: widget.uri,
                          episode: ref,
                          onEpisodePage: showEpisode,
                          mainFrame: request.isForMainFrame == true,
                          status: response.statusCode!,
                        )) {
                          reopen(true);
                        } else {
                          setState(() => failed = true);
                        }
                      }
                    },
                    onProgressChanged: (_, p) {
                      if (mounted) setState(() => progress = p);
                    },
                  ),
                  if (progress < 100)
                    Align(
                      alignment: Alignment.topCenter,
                      child: LinearProgressIndicator(
                        value: progress == 0 ? null : progress / 100,
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
