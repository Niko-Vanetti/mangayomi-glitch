import 'package:flutter_test/flutter_test.dart';
import 'package:mangayomi/eval/javascript/service.dart';
import 'package:mangayomi/models/source.dart';

void main() {
  test('one invalid host does not discard working mirrors', () async {
    final service = JsExtensionService(
      Source(id: 52, name: 'fixture')
        ..sourceCode = r"""
 class DefaultExtension extends MProvider{
   async getVideoList() {
     const url='https://example.invalid/ep.m3u8';
     return [
       null, false, {}, {url:'javascript:void(0)'}, {url:'https://'}, {url:'  ',originalUrl:'blank'}, {url:'https://invalid.example',headers:'bad-json'},
       {url,headers: JSON.stringify({'Referer':'https://example.invalid/'}),quality:'HD', subtitles:[null,{file:'valid.vtt'}]},
       {url,originalUrl:url,quality:'duplicate'},
       {url:url+'?mirror=2',originalUrl:url,quality:'SD',audios:'bad'}
     ];
   }
 }
 """,
    );
    try {
      final list = await service.getVideoList('/episode');
      expect(list, hasLength(2));
      expect(list.first.originalUrl, list.first.url);
      expect(list.first.headers?['Referer'], 'https://example.invalid/');
      expect(list.first.subtitles!.single.file, 'valid.vtt');
      expect(list.last.audios, isEmpty);
    } finally {
      service.dispose();
    }
    await Future<void>.delayed(Duration.zero);
  });
}
