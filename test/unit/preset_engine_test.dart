import 'package:flutter_test/flutter_test.dart';
import 'package:airdown/core/components/component_models.dart';
import 'package:airdown/core/downloader/media_info.dart';
import 'package:airdown/core/downloader/preset_engine.dart';

void main() {
  late PresetEngine presetEngine;

  setUp(() {
    presetEngine = const PresetEngine();
  });

  group('PresetEngine - Standard Presets & Format Selectors', () {
    test('Best Compatibility 1080p generates H.264 + AAC format string and MP4 container', () {
      final preset = Preset.videoCompatibility1080p;
      final formatSelector = presetEngine.buildFormatSelector(preset);
      final cliArgs = presetEngine.buildYtDlpArguments(
        preset,
        outputPath: 'C:/Downloads/video.mp4',
      );

      expect(formatSelector, contains('1080'));
      expect(cliArgs, contains('--merge-output-format'));
      expect(cliArgs, contains('mp4'));
    });

    test('Best Quality 4K generates highest video + audio selector', () {
      final preset = Preset.videoBestQuality4K;
      final formatSelector = presetEngine.buildFormatSelector(preset);
      expect(
        formatSelector,
        equals('bv*[height<=2160]+ba/b[height<=2160]/bv*+ba/b'),
      );
    });

    test('Audio Only MP3 generates audio extraction arguments', () {
      final preset = Preset.audioMp3;
      final cliArgs = presetEngine.buildYtDlpArguments(
        preset,
        outputPath: 'C:/Downloads/audio.mp3',
      );

      expect(cliArgs, contains('-x'));
      expect(cliArgs, contains('--audio-format'));
      expect(cliArgs, contains('mp3'));
      expect(cliArgs, contains('--audio-quality'));
      expect(cliArgs, contains('320K'));
    });

    test('Original audio keeps the source extension and skips conversion', () {
      final preset = Preset.audioBestOriginal;
      final cliArgs = presetEngine.buildYtDlpArguments(
        preset,
        outputPath: r'C:\Downloads\audio.%(ext)s',
      );

      expect(preset.preserveOriginalExtension, isTrue);
      expect(cliArgs, contains('-x'));
      expect(cliArgs, isNot(contains('--audio-format')));
    });

    test('Detects required capabilities for presets', () {
      // 1080p video merge requires MediaTools (FFmpeg) and DownloadEngine (yt-dlp)
      final videoReqs = presetEngine.getRequiredCapabilities(
        Preset.videoCompatibility1080p,
      );
      expect(
        videoReqs,
        containsAll([
          CapabilityRequirement.downloadEngine,
          CapabilityRequirement.mediaTools,
        ]),
      );

      // Audio MP3 conversion requires MediaTools
      final audioReqs = presetEngine.getRequiredCapabilities(Preset.audioMp3);
      expect(
        audioReqs,
        containsAll([
          CapabilityRequirement.downloadEngine,
          CapabilityRequirement.mediaTools,
        ]),
      );
    });

    test('Generates advanced yt-dlp arguments for subtitles, sponsorblock, cutting, turbo and cookies', () {
      final preset = Preset.videoCompatibility1080p;
      final args = presetEngine.buildYtDlpArguments(
        preset,
        outputPath: 'C:/Downloads/video.mp4',
        embedMetadata: true,
        embedThumbnail: true,
        embedSubtitles: true,
        subtitleLanguages: 'es,en.*',
        sponsorblockRemove: true,
        downloadSection: '*00:01:30-00:03:45',
        concurrentFragments: 4,
        browserCookies: 'edge',
      );

      expect(args, contains('--embed-metadata'));
      expect(args, contains('--embed-thumbnail'));
      expect(args, contains('--embed-subs'));
      expect(args, contains('--write-subs'));
      expect(args, contains('--sub-langs'));
      expect(args, contains('es,en.*'));
      expect(args, contains('--sponsorblock-remove'));
      expect(args, contains('sponsor,intro,outro,selfpromo'));
      expect(args, contains('--download-sections'));
      expect(args, contains('*00:01:30-00:03:45'));
      expect(args, contains('-N'));
      expect(args, contains('4'));
      expect(args, contains('--cookies-from-browser'));
      expect(args, contains('edge'));
    });

    test(
      'Includes --js-runtimes deno:<path> when denoLocation is provided',
      () {
        final preset = Preset.videoCompatibility1080p;
        final args = presetEngine.buildYtDlpArguments(
          preset,
          outputPath: 'C:/Downloads/video.mp4',
          denoLocation: 'C:/AirDown/components/deno/current/deno.exe',
        );

        expect(args, contains('--js-runtimes'));
        expect(
          args,
          contains('deno:C:/AirDown/components/deno/current/deno.exe'),
        );
      },
    );

    test('Generates split-chapters, rate limit, archive, concat, and custom format arguments', () {
      final preset = Preset.videoCompatibility1080p;
      final args = presetEngine.buildYtDlpArguments(
        preset,
        outputPath: 'C:/Downloads/video.mp4',
        splitChapters: true,
        rateLimit: '10M',
        downloadArchive: 'C:/Downloads/.archive.txt',
        concatPlaylist: true,
        customFormatSelector: '137+140',
      );

      expect(args, contains('--split-chapters'));
      expect(args.any((arg) => arg.startsWith('chapter:')), isTrue);
      expect(args, contains('-r'));
      expect(args, contains('10M'));
      expect(args, contains('--download-archive'));
      expect(args, contains('C:/Downloads/.archive.txt'));
      expect(args, contains('--concat-playlist'));
      final concatIndex = args.indexOf('--concat-playlist');
      expect(args[concatIndex + 1], 'always');
      expect(args, contains('pl_video:C:/Downloads/video.mp4'));
      expect(args, contains('137+140'));
      expect(args.contains('--no-playlist'), isFalse);
    });

    test('Generates multiaudio and playlist filter arguments', () {
      final preset = Preset.videoCompatibility1080p;

      // Multiaudio
      final multiArgs = presetEngine.buildYtDlpArguments(
        preset,
        outputPath: 'C:/Downloads/multiaudio.mkv',
        audioMultiStreams: true,
      );
      expect(multiArgs, contains('--audio-multistreams'));
      expect(multiArgs, contains('bv*+mergeall[vcodec=none]'));
      expect(multiArgs, contains('mkv'));

      // Selected audio language
      final langArgs = presetEngine.buildYtDlpArguments(
        preset,
        outputPath: 'C:/Downloads/video_es.mp4',
        selectedAudioLanguage: 'es',
      );
      expect(langArgs.any((a) => a.contains('[language=es]')), isTrue);

      // Playlist items and match filters
      final playlistArgs = presetEngine.buildYtDlpArguments(
        preset,
        outputPath: 'C:/Downloads/video.mp4',
        playlistItems: '1:25',
        matchFilters: 'duration > 600 & !is_live',
      );
      expect(playlistArgs, contains('-I'));
      expect(playlistArgs, contains('1:25'));
      expect(playlistArgs, contains('--match-filters'));
      expect(playlistArgs, contains('duration > 600 & !is_live'));
    });
  });

  group('MediaInfo & Format Parsing', () {
    test('parses raw yt-dlp JSON metadata accurately', () {
      final rawJson = {
        'id': 'dQw4w9WgXcQ',
        'title': 'Never Gonna Give You Up',
        'uploader': 'Rick Astley',
        'duration': 213,
        'thumbnail': 'https://i.ytimg.com/vi/dQw4w9WgXcQ/maxresdefault.jpg',
        'webpage_url': 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
        'extractor_key': 'Youtube',
        '_type': 'video',
        'formats': [
          {
            'format_id': '18',
            'ext': 'mp4',
            'resolution': '640x360',
            'vcodec': 'avc1.42001E',
            'acodec': 'mp4a.40.2',
            'filesize': 15000000,
            'height': 360,
          },
          {
            'format_id': '137',
            'ext': 'mp4',
            'resolution': '1920x1080',
            'vcodec': 'avc1.640028',
            'acodec': 'none',
            'height': 1080,
            'fps': 30,
          },
          {
            'format_id': '140',
            'ext': 'm4a',
            'vcodec': 'none',
            'acodec': 'mp4a.40.2',
            'abr': 128,
            'language': 'es',
          },
          {
            'format_id': '141',
            'ext': 'm4a',
            'vcodec': 'none',
            'acodec': 'mp4a.40.2',
            'abr': 128,
            'language': 'en',
          },
        ],
      };

      final mediaInfo = MediaInfo.fromJson(rawJson);

      expect(mediaInfo.id, equals('dQw4w9WgXcQ'));
      expect(mediaInfo.title, equals('Never Gonna Give You Up'));
      expect(mediaInfo.uploader, equals('Rick Astley'));
      expect(mediaInfo.durationSeconds, equals(213));
      expect(mediaInfo.formattedDuration, equals('03:33'));
      expect(mediaInfo.formats.length, equals(4));
      expect(mediaInfo.isPlaylist, isFalse);
      expect(mediaInfo.availableAudioLanguages, containsAll(['es', 'en']));
    });

    test('parses playlist metadata with multiple entries', () {
      final rawJson = {
        'id': 'PL12345',
        'title': 'Curso Flutter',
        'uploader': 'Google',
        '_type': 'playlist',
        'entries': [
          {
            'id': 'v1',
            'title': '01 Introducción',
            'duration': 300,
            'webpage_url': 'https://youtube.com/watch?v=v1',
          },
          {
            'id': 'v2',
            'title': '02 Widgets',
            'duration': 450,
            'webpage_url': 'https://youtube.com/watch?v=v2',
          },
        ],
      };

      final playlistInfo = MediaInfo.fromJson(rawJson);
      expect(playlistInfo.isPlaylist, isTrue);
      expect(playlistInfo.playlistEntries?.length, equals(2));
      expect(playlistInfo.playlistEntries?[0].title, equals('01 Introducción'));
      expect(playlistInfo.playlistEntries?[1].title, equals('02 Widgets'));
    });
  });
}
