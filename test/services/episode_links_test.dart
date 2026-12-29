import 'package:mangayomi/modules/anime/widgets/episode_links.dart'
    show allowPlayerNavigation, useEpisodePageAfterFailure;
import 'package:flutter_test/flutter_test.dart';
import 'package:mangayomi/eval/javascript/service.dart';
import 'package:mangayomi/models/source.dart';

void main() {
  test(
    'failed embed returns to the original episode once and ignores subframes',
    () {
      final page = Uri.parse('https://catalog.invalid/episode-10');
      bool fallback(
        int status, {
        bool main = true,
        bool opened = false,
        Uri? original,
      }) => useEpisodePageAfterFailure(
        player: Uri.parse('https://server.invalid/embed'),
        episode: original ?? page,
        onEpisodePage: opened,
        mainFrame: main,
        status: status,
      );
      for (final status in [403, 404, 410, 502]) {
        expect(fallback(status), isTrue);
        expect(fallback(status, opened: true), isFalse);
        expect(fallback(status, main: false), isFalse);
        expect(fallback(status, original: Uri.parse('file:///foo')), isFalse);
      }
      for (final status in [200, 302, 401, 429]) {
        expect(fallback(status), isFalse);
      }
    },
  );
  test('restrict embedded player navigation to HTTPS', () {
    expect(
      allowPlayerNavigation(Uri.parse('https://host.invalid/embed?id=2')),
      isTrue,
    );
    expect(allowPlayerNavigation(null), isFalse);
    for (final value in [
      'file:///test',
      'javascript:alert(1)',
      'http://host.invalid',
      'app:foo',
      'https://name@host.invalid',
      'https://host.invalid:1234/',
    ]) {
      expect(allowPlayerNavigation(Uri.parse(value)), isFalse, reason: value);
    }
  });
  test(
    'episode pages stay separate from playable videos and unsafe links',
    () async {
      final source = Source(id: 52, name: 'fixture')
        ..sourceCode = r"""
class DefaultExtension extends MProvider {
  async getEpisodeLinks(url) {
    const page = 'https://example.invalid/watch';
    return [
      {kind:'online', url:page, label:'Player'},
      {kind:'online', url:page, label:'Copy'},
      {kind:'download', url:page, label:'File'},
      {kind:'download', url:'file:///C:/temp/example.mp4'},
      {kind:'online', url:'https://trusted.invalid@other.invalid/'},
      {kind:'online', url:'javascript:alert(1)'},
      {kind:'other', url:page},
      null,
    ];
  }
  async getVideoList(url) { return []; }
}
""";
      final service = JsExtensionService(source);
      try {
        final links = await service.getEpisodeLinks('/episode');
        expect(links.map((e) => e.label), ['Player', 'File']);
        expect(links.map((e) => e.kind), ['online', 'download']);
        expect(await service.getVideoList('/episode'), isEmpty);
      } finally {
        service.dispose();
      }
      await Future<void>.delayed(Duration.zero);
    },
  );
}
