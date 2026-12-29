import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:isar_community/isar.dart';
import 'package:mangayomi/l10n/generated/app_localizations.dart';
import 'package:mangayomi/l10n/l10n_delegates.dart';
import 'package:mangayomi/main.dart' as app;
import 'package:mangayomi/models/category.dart';
import 'package:mangayomi/models/chapter.dart';
import 'package:mangayomi/models/history.dart';
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/models/settings.dart';
import 'package:mangayomi/models/source.dart';
import 'package:mangayomi/models/update.dart';
import 'package:mangayomi/modules/browse/browse_screen.dart';
import 'package:mangayomi/modules/library/widgets/continue_shelf.dart';
import 'package:mangayomi/modules/main_view/nav_groups.dart';
import 'package:mangayomi/modules/library/widgets/aniyomi_library_badges.dart';
import 'package:mangayomi/modules/library/widgets/aniyomi_library_prefs.dart';
import 'package:mangayomi/modules/more/settings/appearance/providers/theme_provider.dart';
import 'package:mangayomi/providers/flex_scheme_color_state_provider.dart';
import 'package:mangayomi/providers/storage_provider.dart';
import 'package:mangayomi/router/router.dart';
import 'package:mangayomi/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';

/// The desktop interface: Aniyomi's.
///
/// Set `MG_SHOTS` to a folder to also write what each screen looks like.
void main() {
  late Directory dir;
  late Isar db;
  final shots = Platform.environment['MG_SHOTS'];
  final boundary = GlobalKey();

  Future<Uint8List> cover(int i) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const size = Size(200, 290);
    final hue = (i * 47) % 360.0;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, const Offset(200, 290), [
          HSVColor.fromAHSV(1, hue, .55, .85).toColor(),
          HSVColor.fromAHSV(1, (hue + 50) % 360, .7, .35).toColor(),
        ]),
    );
    canvas.drawCircle(
      const Offset(110, 120),
      55,
      Paint()..color = const Color(0x55FFFFFF),
    );
    final image = await recorder.endRecording().toImage(200, 290);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  Future<void> loadFonts() async {
    final manifest =
        json.decode(await rootBundle.loadString('FontManifest.json')) as List;
    for (final family in manifest.cast<Map<String, dynamic>>()) {
      final loader = FontLoader(family['family'] as String);
      for (final font in family['fonts'] as List) {
        loader.addFont(rootBundle.load(font['asset'] as String));
      }
      await loader.load();
    }
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Isar.initializeIsarCore(download: true);
    if (shots != null) await loadFonts();
    aniyomiUi = true;
    dir = await Directory.systemTemp.createTemp('mangayomi-aniyomi-');
    db = await StorageProvider().initDB(dir.path);
    app.isar = db;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => dir.path,
        );
    final covers = [for (var i = 0; i < 14; i++) await cover(i)];
    const names = [
      'La ciudad de los vientos', 'Crónicas del faro', 'Séptimo refugio',
      'El último tren a Kioto', 'Jardín de medianoche', 'Los hijos del mar',
      'Academia de relojeros', 'Nieve sobre el puente', 'Corazón de hojalata',
      'El mapa de las estrellas', 'Verano en la azotea', 'Club de misterios',
      'Dragón de papel', 'Una taza más',
    ];
    db.writeTxnSync(() {
      db.categorys.putAllSync([
        Category(id: 1, name: 'Viendo', forItemType: ItemType.anime, pos: 0),
        Category(id: 2, name: 'Pendientes', forItemType: ItemType.anime, pos: 1),
      ]);
      for (var i = 0; i < names.length; i++) {
        final manga = Manga(
          id: i + 1,
          source: 'Demo',
          author: 'Estudio Demo',
          artist: null,
          genre: const ['Aventura', 'Drama', 'Fantasía'],
          imageUrl: null,
          lang: 'es',
          link: '/demo/$i',
          name: names[i],
          status: Status.ongoing,
          description: 'Una historia de prueba para ver la ficha completa.',
          sourceId: 1,
          itemType: ItemType.anime,
          favorite: true,
          customCoverImage: covers[i],
          categories: [i % 3 == 2 ? 2 : 1],
          dateAdded: 1,
          lastUpdate: 1,
        );
        db.mangas.putSync(manga);
        for (var c = 1; c <= 3 + i % 9; c++) {
          final chapter = Chapter(
            mangaId: manga.id,
            name: 'Episodio $c',
            url: '/demo/$i/$c',
            isRead: c <= 2,
            dateUpload: '${DateTime(2026, 12, c).millisecondsSinceEpoch}',
          )..manga.value = manga;
          db.chapters.putSync(chapter);
          chapter.manga.saveSync();
          if (c == 2 && i < 5) {
            final history = History(
              mangaId: manga.id,
              chapterId: chapter.id,
              itemType: ItemType.anime,
              date: '${DateTime.now().millisecondsSinceEpoch - i * 9000000}',
            )..chapter.value = chapter;
            db.historys.putSync(history);
            history.chapter.saveSync();
          }
          if (c == 3 && i < 6) {
            final update = Update(
              mangaId: manga.id,
              chapterName: chapter.name,
              date: '${DateTime.now().millisecondsSinceEpoch - i * 9000000}',
            )..chapter.value = chapter;
            db.updates.putSync(update);
            update.chapter.saveSync();
          }
        }
      }
      for (final (i, type) in ItemType.values.indexed) {
        for (final (j, name) in ['MetroSeries', 'LatAnime'].indexed) {
          db.sources.putSync(
            Source(
              id: i * 2 + j + 1,
              name: name,
              lang: 'es',
              isAdded: true,
              isActive: true,
              version: '0.0.1',
              versionLast: j == 0 ? '0.0.2' : '0.0.1',
              itemType: type,
            ),
          );
        }
      }
      final settings = db.settings.getSync(227) ?? Settings();
      db.settings.putSync(
        settings
          ..id = 227
          ..locale = (L10nLocale()
            ..languageCode = 'es'
            ..countryCode = '419')
          ..animeLibraryShowCategoryTabs = true
          ..animeLibraryShowNumbersOfItems = true
          ..animeLibraryShowLanguage = true,
      );
    });
  });

  tearDownAll(() async {
    aniyomiUi = false;
    await db.close(deleteFromDisk: true);
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  Future<void> settle(WidgetTester tester, [int times = 10]) async {
    for (var i = 0; i < times; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> shoot(WidgetTester tester, String name) async {
    if (shots == null) return;
    await tester.runAsync(() async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$shots/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  test('an Aniyomi theme is the palette a desktop starts with, and is listed first', () {
    expect(ThemeAA.schemes[ThemeAA.defaultIndex].name, 'Teal & Turquoise');
    expect(ThemeAA.displayOrder.first, ThemeAA.defaultIndex);
    expect(ThemeAA.displayOrder.toSet().length, ThemeAA.schemes.length);
    for (var i = 0; i < ThemeAA.schemes.length; i++) {
      final own = ThemeAA.aniyomi(i);
      if (own != null) expect(ThemeAA.schemes[i].name, own.name);
    }
    // A phone restoring a desktop's backup has fewer palettes.
    final last = ThemeAA.schemes.length - 1;
    aniyomiUi = false;
    addTearDown(() => aniyomiUi = true);
    expect(ThemeAA.valid(last), ThemeAA.defaultIndex);
    expect(ThemeAA.aniyomi(ThemeAA.defaultIndex), isNull);
  });

  testWidgets('every screen follows Aniyomi', (tester) async {
    tester.view.physicalSize = const Size(1280, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late WidgetRef ref;
    late GoRouter router;
    await tester.pumpWidget(
      ProviderScope(
        child: Consumer(
          builder: (context, r, _) {
            ref = r;
            router = r.watch(routerProvider);
            return RepaintBoundary(
              key: boundary,
              child: MaterialApp.router(
                debugShowCheckedModeBanner: false,
                routerConfig: router,
                theme: r.watch(lightThemeProvider),
                darkTheme: r.watch(darkThemeProvider),
                themeMode: Platform.environment['MG_LIGHT'] == null
                    ? ThemeMode.dark
                    : ThemeMode.light,
                locale: const Locale('es', '419'),
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
              ),
            );
          },
        ),
      ),
    );
    await settle(tester, 20);

    // One destination each, anime first; no shelf over the covers.
    expect(ref.read(navGroupingProvider), isFalse);
    expect(ref.read(continueShelfProvider), isFalse);
    expect(ref.read(visibleNavDestinationsProvider), [
      '/AnimeLibrary',
      '/MangaLibrary',
      '/NovelLibrary',
      '/updates',
      '/history',
      '/browse',
      '/more',
    ]);
    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.destinations.length, 7);
    expect(tester.getSize(find.byType(NavigationRail)).width, 80);
    expect(find.text('Séptimo refugio'), findsNothing);
    expect(find.text('Crónicas del faro'), findsOneWidget);
    expect(find.byType(AniyomiLibraryTabs), findsOneWidget);
    await shoot(tester, '1-anime');

    // Searching keeps the tabs and offers the sources.
    await tester.tap(find.byIcon(Symbols.search_rounded).first);
    await settle(tester);
    await tester.enterText(find.byType(EditableText).first, 'hh');
    await settle(tester);
    expect(find.textContaining('hh» en todas las fuentes'), findsOneWidget);
    await shoot(tester, 'a-buscar-vacio');
    await tester.enterText(find.byType(EditableText).first, 'faro');
    await settle(tester);
    expect(find.text('Crónicas del faro'), findsOneWidget);
    await shoot(tester, 'b-buscar');
    await tester.tap(find.textContaining('en todas las fuentes'));
    await settle(tester, 20);
    await shoot(tester, 'c-global');
    router.pop();
    await settle(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    router.go('/AnimeLibrary');
    await settle(tester);
    await tester.tap(find.byIcon(Symbols.filter_list_rounded).first);
    await settle(tester);
    await shoot(tester, 'd-filtros');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    router.push('/categories', extra: (false, ItemType.anime.index));
    await settle(tester);
    await shoot(tester, 'e-categorias');
    router.pop();
    await settle(tester);
    expect(tester.takeException(), isNull);

    for (final (route, name) in [
      ('/MangaLibrary', '2-manga-vacio'),
      ('/updates', '3-actualizaciones'),
      ('/history', '4-historial'),
      ('/browse', '5-explorar'),
      ('/more', '7-mas'),
    ]) {
      router.go(route);
      await settle(tester);
      await shoot(tester, name);
      if (route == '/browse') {
        // Every media's sources, then every media's extensions.
        final tabs = tester.widget<TabBar>(
          find.descendant(
            of: find.byType(BrowseScreen),
            matching: find.byType(TabBar),
          ),
        );
        expect(tabs.tabs.length, 6);
        tabs.controller!.animateTo(3);
        await settle(tester);
        await shoot(tester, '6-extensiones');
      }
    }
    expect(tester.takeException(), isNull);

    router.push('/settings');
    await settle(tester);
    await shoot(tester, '8-ajustes');
    router.pop();
    await settle(tester);
    router.push('/appearance');
    await settle(tester);
    await shoot(tester, '9-apariencia');
    router.pop();
    await settle(tester);

    router.push('/manga-reader/detail', extra: 7);
    await settle(tester, 16);
    await shoot(tester, '10-ficha');
    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Two covers picked, back in the library.
    router.pop();
    await settle(tester);
    router.go('/AnimeLibrary');
    await settle(tester, 20);
    await tester.longPress(find.text('Crónicas del faro'));
    await settle(tester);
    await tester.tap(find.text('Academia de relojeros'));
    await settle(tester);
    await shoot(tester, '11-seleccion');
    expect(tester.takeException(), isNull);
    expect(find.byType(AniyomiBadgeGroup), findsWidgets);
    await tester.tap(find.byIcon(Symbols.close_rounded));
    await settle(tester);

    // A short window: the rail scrolls instead of overflowing.
    tester.view.physicalSize = const Size(900, 380);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(context(tester).shiori.aniyomi, isTrue);

    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });
}

BuildContext context(WidgetTester tester) =>
    tester.element(find.byType(NavigationRail).first);
