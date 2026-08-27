abstract class DownloadException implements Exception {
  final String rawError;
  final int exitCode;
  final String code;
  final String userFriendlyMessage;

  const DownloadException({
    required this.rawError,
    required this.exitCode,
    required this.code,
    required this.userFriendlyMessage,
  });

  @override
  String toString() => '$runtimeType: $userFriendlyMessage';
}

class OutdatedExtractorException extends DownloadException {
  const OutdatedExtractorException({
    required super.rawError,
    required super.exitCode,
    super.code = 'outdatedExtractor',
    super.userFriendlyMessage = 'El motor de compatibilidad parece estar desactualizado. AirDown buscará una actualización automáticamente.',
  });
}

class PrivateVideoException extends DownloadException {
  const PrivateVideoException({
    required super.rawError,
    required super.exitCode,
    super.code = 'privateVideo',
    super.userFriendlyMessage =
        'Este video es privado o requiere permisos de acceso especiales.',
  });
}

class VideoUnavailableException extends DownloadException {
  const VideoUnavailableException({
    required super.rawError,
    required super.exitCode,
    super.code = 'unavailableVideo',
    super.userFriendlyMessage = 'El video o contenido ya no está disponible (ha sido eliminado o retirado).',
  });
}

class GeoBlockedException extends DownloadException {
  const GeoBlockedException({
    required super.rawError,
    required super.exitCode,
    super.code = 'geoBlocked',
    super.userFriendlyMessage =
        'Este contenido está bloqueado en tu región geográfica.',
  });
}

class LoginRequiredException extends DownloadException {
  const LoginRequiredException({
    required super.rawError,
    required super.exitCode,
    super.code = 'loginRequired',
    super.userFriendlyMessage =
        'El contenido requiere iniciar sesión o verificación de edad.',
  });
}

class NetworkException extends DownloadException {
  const NetworkException({
    required super.rawError,
    required super.exitCode,
    super.code = 'network',
    super.userFriendlyMessage =
        'Ocurrió un error de conexión a internet durante la operación.',
  });
}

class UnsupportedUrlException extends DownloadException {
  const UnsupportedUrlException({
    required super.rawError,
    required super.exitCode,
    super.code = 'unsupportedUrl',
    super.userFriendlyMessage =
        'El enlace ingresado no es compatible o no es válido.',
  });
}

class UnknownDownloadException extends DownloadException {
  const UnknownDownloadException({
    required super.rawError,
    required super.exitCode,
    super.code = 'unknown',
    super.userFriendlyMessage =
        'Ocurrió un error inesperado al procesar la descarga.',
  });
}

class ErrorInterpreter {
  const ErrorInterpreter();

  DownloadException interpret(String stderr, {int exitCode = 1}) {
    final lower = stderr.toLowerCase();

    // 1. Outdated Extractor / Signature / NSIG / JS Challenge
    if (lower.contains('nsig extraction failed') ||
        lower.contains('signature extraction failed') ||
        lower.contains('signature solving failed') ||
        lower.contains('failed to decrypt signature') ||
        lower.contains('javascript challenge failed') ||
        lower.contains('js challenge failed')) {
      return OutdatedExtractorException(rawError: stderr, exitCode: exitCode);
    }

    // 2. Private Video
    if (lower.contains('private video') ||
        lower.contains('this video is private')) {
      return PrivateVideoException(rawError: stderr, exitCode: exitCode);
    }

    // 3. Unavailable / Deleted
    if (lower.contains('video unavailable') ||
        lower.contains('removed by the uploader') ||
        lower.contains('has been removed') ||
        lower.contains('this video is not available')) {
      return VideoUnavailableException(rawError: stderr, exitCode: exitCode);
    }

    // 4. Geo-blocked
    if (lower.contains('not made this video available in your country') ||
        lower.contains('blocked in your country') ||
        lower.contains('geo-restricted') ||
        lower.contains('georestricted')) {
      return GeoBlockedException(rawError: stderr, exitCode: exitCode);
    }

    // 5. Login / Age verification
    if (lower.contains('sign in to confirm') ||
        lower.contains('sign in if you') ||
        lower.contains('login required') ||
        lower.contains('age verification')) {
      return LoginRequiredException(rawError: stderr, exitCode: exitCode);
    }

    // 6. Network issues
    if (lower.contains('getaddrinfo failed') ||
        lower.contains('connection timed out') ||
        lower.contains('timed out') ||
        lower.contains('connection refused') ||
        lower.contains('temporary failure in name resolution') ||
        lower.contains('unable to download webpage') ||
        lower.contains('network is unreachable')) {
      return NetworkException(rawError: stderr, exitCode: exitCode);
    }

    // 7. Unsupported URL
    if (lower.contains('unsupported url') ||
        lower.contains('is not a valid url')) {
      return UnsupportedUrlException(rawError: stderr, exitCode: exitCode);
    }

    return UnknownDownloadException(
      rawError: stderr,
      exitCode: exitCode,
      userFriendlyMessage: stderr.isNotEmpty
          ? 'Error en la descarga: ${stderr.trim().split('\n').last}'
          : 'Ocurrió un error inesperado.',
    );
  }
}
