import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mangayomi/eval/javascript/service.dart';
import 'package:mangayomi/models/source.dart';

void main() {
  test(
    'MP4Upload keeps headers and resolves HTML and player scripts',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final base = 'http://127.0.0.1:${server.port}';
      final seen = <String?>[];
      server.listen((req) async {
        seen.add(req.headers.value('x-fixture'));
        req.response.headers.contentType = ContentType.html;
        req.response.write(switch (req.uri.path) {
          '/html' => '<video><source src="$base/sample.mp4"></video>',
          '/script' => '<script>player.src({src:"$base/sample.mp4"});</script>',
          '/malformed' => '<script>player.src({src:"not a URL"});</script>',
          _ => '<p>File not found</p>',
        });
        await req.response.close();
      });
      final svc = JsExtensionService(
        Source(id: 51, name: 'fixture')
          ..sourceCode = r"""
class DefaultExtension extends MProvider {
  async getVideoList(url) {
    const headers = {'x-fixture':'ok'};
    return mp4UploadExtractor(url, url.endsWith('/script') ? JSON.stringify(headers) : headers);
  }
}
""",
      );
      try {
        for (final path in ['/html', '/script']) {
          final result = await svc.getVideoList('$base$path');
          expect(result.single.url, '$base/sample.mp4');
          expect(result.single.headers?['x-fixture'], 'ok');
        }
        expect(await svc.getVideoList('$base/missing'), isEmpty);
        expect(await svc.getVideoList('$base/malformed'), isEmpty);
        expect(seen, ['ok', 'ok', 'ok', 'ok']);
      } finally {
        svc.dispose();
      }
      await Future<void>.delayed(Duration.zero);
    },
  );
}
