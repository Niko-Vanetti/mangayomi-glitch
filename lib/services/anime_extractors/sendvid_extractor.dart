import 'package:html/parser.dart' as parser;
import 'package:http/http.dart' as http;
import 'package:mangayomi/models/video.dart';
import 'package:mangayomi/services/http/m_client.dart';

import 'package:mangayomi/utils/error_toast.dart';

class SendvidExtractor {
  SendvidExtractor(this.headers, {http.Client? client})
    : client = client ?? MClient.init(reqcopyWith: {'useDartHttpClient': true});

  final http.Client client;
  final Map<String, String> headers;

  Future<List<Video>> videosFromUrl(String url, {String prefix = ''}) async {
    try {
      final embed = Uri.parse(url);
      final response = await client.get(embed, headers: headers);
      if (response.statusCode != 200) return [];
      final document = parser.parse(response.body);
      final raw =
          document
              .querySelector('source#video_source[src]')
              ?.attributes['src'] ??
          document
              .querySelector('video[src], video source[src]')
              ?.attributes['src'] ??
          document
              .querySelector('meta[property="og:video"]')
              ?.attributes['content'];
      if (raw == null || raw.trim().isEmpty) return [];
      final uri = embed.resolve(raw.trim());
      if (!uri.isScheme('http') && !uri.isScheme('https') || uri.host.isEmpty) {
        return [];
      }
      final format = uri.path.toLowerCase();
      final playback = <String, String>{
        'Accept': '*/*',
        'Referer': embed.toString(),
        'Origin': embed.origin,
        for (final entry in headers.entries)
          if (entry.key.toLowerCase() == 'user-agent')
            'User-Agent': entry.value,
      };

      // Never decode an MP4 as a text playlist. Let mpv resolve HLS variants,
      // redirects, signed queries and relative segment URLs using the master URL.
      if (format.endsWith('.mp4')) {
        try {
          final info = await client
              .head(uri, headers: playback)
              .timeout(const Duration(seconds: 6));
          if (info.statusCode == 404 || info.statusCode == 410) return [];
          if (info.statusCode == 200) {
            final size = int.tryParse(info.headers['content-length'] ?? '');
            final type = info.headers['content-type']
                ?.split(';')
                .first
                .trim()
                .toLowerCase();
            // The host serves a small placeholder MP4 for removed episodes.
            if (type == 'text/html' ||
                (size != null && size >= 0 && size < 65536)) {
              return [];
            }
          }
        } on Exception {
          // HEAD is optional. Some CDNs only support GET.
        }
      } else if (!format.endsWith('.m3u8') && !format.endsWith('.m3u')) {
        return [];
      }
      final height = int.tryParse(
        document
                .querySelector('meta[property="og:video:height"]')
                ?.attributes['content'] ??
            '',
      );
      final quality = [
        if (prefix.trim().isNotEmpty) prefix.trim(),
        'Sendvid',
        if (height != null && height > 0) '${height}p',
      ].join(' ');
      return [
        Video(uri.toString(), quality, uri.toString(), headers: playback),
      ];
    } catch (error, stack) {
      recordError(error, stack: stack, source: 'sendvid_extractor');
      return [];
    }
  }
}
