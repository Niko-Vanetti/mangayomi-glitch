import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mangayomi/services/anime_extractors/sendvid_extractor.dart';

void main() {
  const page = 'https://sendvid.example/embed/demo';
  const file = 'https://cdn.example/episode.mp4?test=1&lang=es';
  const user = {'User-Agent': 'Fixture', 'Cookie': 'local=1'};
  test(
    'keeps a relative HLS master URL intact, including its port and query',
    () async {
      final client = MockClient((req) async {
        expect(req.method, 'GET');
        expect(req.url.toString(), page);
        return http.Response(
          '<video><source id="video_source" src="//media.example:8443/show/master.m3u8?a=b&amp;c=d"></video>',
          200,
        );
      });
      final video = (await SendvidExtractor(
        user,
        client: client,
      ).videosFromUrl(page)).single;
      expect(video.url, 'https://media.example:8443/show/master.m3u8?a=b&c=d');
      expect(video.headers?['Referer'], page);
      expect(video.headers?['User-Agent'], 'Fixture');
      expect(video.headers?.containsKey('Cookie'), false);
      expect(video.headers?.containsKey('Host'), false);
    },
  );

  test('uses only HEAD for a direct MP4 and discards definite error responses', () async {
    var status = 200;
    var size = '36789';
    var mime = 'video/mp4';
    final client = MockClient((req) async {
      if (req.url.toString() == page) {
        return http.Response(
          '<meta property="og:video" content="$file"><meta property="og:video:height" content="720">',
          200,
        );
      }
      expect(req.method, 'HEAD');
      expect(req.url.toString(), file);
      return http.Response(
        '',
        status,
        headers: {'content-length': size, 'content-type': mime},
      );
    });
    final ext = SendvidExtractor(user, client: client);
    expect(await ext.videosFromUrl(page), isEmpty);
    size = '130000000';
    expect((await ext.videosFromUrl(page)).single.quality, contains('720p'));
    mime = 'text/html';
    expect(await ext.videosFromUrl(page), isEmpty);
    for (final code in [404, 410]) {
      status = code;
      expect(await ext.videosFromUrl(page), isEmpty);
    }
    status = 405;
    expect((await ext.videosFromUrl(page)).single.url, file);
  });

  test(
    'never passes an HTML error or a non-network source to the player',
    () async {
      for (final src in [
        'javascript:void(0)',
        'data:text/html,removed',
        '/error.html',
        '',
      ]) {
        final client = MockClient(
          (_) async => http.Response('<video src="$src"></video>', 200),
        );
        expect(
          await SendvidExtractor({}, client: client).videosFromUrl(page),
          isEmpty,
        );
      }
    },
  );
}
