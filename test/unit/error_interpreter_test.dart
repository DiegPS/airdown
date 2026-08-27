import 'package:flutter_test/flutter_test.dart';
import 'package:airdown/core/downloader/error_interpreter.dart';

void main() {
  late ErrorInterpreter errorInterpreter;

  setUp(() {
    errorInterpreter = const ErrorInterpreter();
  });

  group('ErrorInterpreter - Classification Tests', () {
    test('detects OutdatedExtractorException on signature / nsig / JS player errors', () {
      const stderrNsig =
          'ERROR: [youtube] dQw4w9WgXcQ: nsig extraction failed: Some JS challenge failed';
      final ex1 = errorInterpreter.interpret(stderrNsig, exitCode: 1);
      expect(ex1, isA<OutdatedExtractorException>());
      expect(ex1.userFriendlyMessage, contains('compatibilidad'));

      const stderrSig = 'ERROR: Signature extraction failed: trace...';
      final ex2 = errorInterpreter.interpret(stderrSig, exitCode: 1);
      expect(ex2, isA<OutdatedExtractorException>());

      const stderrChallenge =
          'ERROR: [youtube] JavaScript challenge failed while solving player signature';
      final ex3 = errorInterpreter.interpret(stderrChallenge, exitCode: 1);
      expect(ex3, isA<OutdatedExtractorException>());
    });

    test(
      'does not treat generic extraction failures as an outdated engine',
      () {
        final playerResponse = errorInterpreter.interpret(
          'ERROR: Unable to extract player response: malformed data',
        );
        final genericExtractor = errorInterpreter.interpret(
          'ERROR: Unable to extract uploader id',
        );

        expect(playerResponse, isA<UnknownDownloadException>());
        expect(genericExtractor, isA<UnknownDownloadException>());
      },
    );

    test('detects PrivateVideoException', () {
      const stderr =
          'ERROR: [youtube] dQw4w9WgXcQ: Private video. Sign in if you have been granted access to this video';
      final ex = errorInterpreter.interpret(stderr, exitCode: 1);
      expect(ex, isA<PrivateVideoException>());
      expect(ex.userFriendlyMessage, contains('privado'));
    });

    test('detects VideoUnavailableException', () {
      const stderr =
          'ERROR: [youtube] dQw4w9WgXcQ: Video unavailable. This video has been removed by the uploader';
      final ex = errorInterpreter.interpret(stderr, exitCode: 1);
      expect(ex, isA<VideoUnavailableException>());
      expect(ex.userFriendlyMessage, contains('no está disponible'));
    });

    test('detects GeoBlockedException', () {
      const stderr =
          'ERROR: [youtube] The uploader has not made this video available in your country';
      final ex = errorInterpreter.interpret(stderr, exitCode: 1);
      expect(ex, isA<GeoBlockedException>());
      expect(ex.userFriendlyMessage, contains('región'));
    });

    test('detects LoginRequiredException', () {
      const stderr =
          'ERROR: [youtube] Sign in to confirm your age. This video may be inappropriate for some users';
      final ex = errorInterpreter.interpret(stderr, exitCode: 1);
      expect(ex, isA<LoginRequiredException>());
      expect(ex.userFriendlyMessage, contains('iniciar sesión'));
    });

    test('detects NetworkException', () {
      const stderr =
          'ERROR: <urlopen error [Errno 11001] getaddrinfo failed> or Connection timed out';
      final ex = errorInterpreter.interpret(stderr, exitCode: 1);
      expect(ex, isA<NetworkException>());
      expect(ex.userFriendlyMessage, contains('conexión a internet'));
    });

    test('detects UnsupportedUrlException', () {
      const stderr = 'ERROR: Unsupported URL: https://invalid-url.fake/xyz';
      final ex = errorInterpreter.interpret(stderr, exitCode: 1);
      expect(ex, isA<UnsupportedUrlException>());
      expect(ex.userFriendlyMessage, contains('no es compatible'));
    });

    test('wraps general unknown error with clean message instead of raw exit code 1', () {
      const stderr = 'ERROR: Some weird unknown failure happened';
      final ex = errorInterpreter.interpret(stderr, exitCode: 1);
      expect(ex, isA<DownloadException>());
      expect(ex.userFriendlyMessage, isNotEmpty);
    });
  });
}
