import 'package:equatable/equatable.dart';

enum ComponentType { ytDlp, ffmpeg, deno }

enum CapabilityRequirement { downloadEngine, mediaTools, webCompatibility }

enum ComponentStatus {
  notInstalled,
  installed,
  downloading,
  verifying,
  updating,
  error,
}

class ComponentInfo extends Equatable {
  final ComponentType type;
  final String displayName;
  final String description;
  final String? version;
  final ComponentStatus status;
  final String? path;
  final String? error;
  final int sizeEstimateMb;
  final String? latestVersion;
  final bool updateAvailable;
  final String? sourceReleaseTag;
  final String? releaseChannel;
  final bool rollbackAvailable;

  const ComponentInfo({
    required this.type,
    required this.displayName,
    required this.description,
    this.version,
    this.status = ComponentStatus.notInstalled,
    this.path,
    this.error,
    required this.sizeEstimateMb,
    this.latestVersion,
    this.updateAvailable = false,
    this.sourceReleaseTag,
    this.releaseChannel,
    this.rollbackAvailable = false,
  });

  bool get isInstalled => status == ComponentStatus.installed;

  ComponentInfo copyWith({
    String? version,
    ComponentStatus? status,
    String? path,
    String? error,
    String? latestVersion,
    bool? updateAvailable,
    String? sourceReleaseTag,
    String? releaseChannel,
    bool? rollbackAvailable,
    bool clearLatestVersion = false,
    bool clearSourceReleaseTag = false,
    bool clearReleaseChannel = false,
    bool clearVersion = false,
    bool clearPath = false,
  }) {
    return ComponentInfo(
      type: type,
      displayName: displayName,
      description: description,
      version: clearVersion ? null : (version ?? this.version),
      status: status ?? this.status,
      path: clearPath ? null : (path ?? this.path),
      error: error ?? this.error,
      sizeEstimateMb: sizeEstimateMb,
      latestVersion: clearLatestVersion
          ? null
          : (latestVersion ?? this.latestVersion),
      updateAvailable: updateAvailable ?? this.updateAvailable,
      sourceReleaseTag: clearSourceReleaseTag
          ? null
          : (sourceReleaseTag ?? this.sourceReleaseTag),
      releaseChannel: clearReleaseChannel
          ? null
          : (releaseChannel ?? this.releaseChannel),
      rollbackAvailable: rollbackAvailable ?? this.rollbackAvailable,
    );
  }

  @override
  List<Object?> get props => [
    type,
    displayName,
    description,
    version,
    status,
    path,
    error,
    sizeEstimateMb,
    latestVersion,
    updateAvailable,
    sourceReleaseTag,
    releaseChannel,
    rollbackAvailable,
  ];
}

class ComponentInstallationMetadata extends Equatable {
  final String binaryVersion;
  final String? sourceReleaseTag;
  final String? releaseChannel;
  final String? assetName;
  final String? sha256;
  final DateTime installedAt;

  const ComponentInstallationMetadata({
    required this.binaryVersion,
    this.sourceReleaseTag,
    this.releaseChannel,
    this.assetName,
    this.sha256,
    required this.installedAt,
  });

  factory ComponentInstallationMetadata.fromJson(Map<String, dynamic> json) {
    return ComponentInstallationMetadata(
      binaryVersion: (json['binaryVersion'] ?? json['version'] ?? 'desconocida')
          .toString(),
      sourceReleaseTag: json['sourceReleaseTag'] as String?,
      releaseChannel: json['releaseChannel'] as String?,
      assetName: json['assetName'] as String?,
      sha256: json['sha256'] as String?,
      installedAt:
          DateTime.tryParse(json['installedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toJson() => {
    'schemaVersion': 2,
    'binaryVersion': binaryVersion,
    'sourceReleaseTag': sourceReleaseTag,
    'releaseChannel': releaseChannel,
    'assetName': assetName,
    'sha256': sha256,
    'installedAt': installedAt.toIso8601String(),
  };

  @override
  List<Object?> get props => [
    binaryVersion,
    sourceReleaseTag,
    releaseChannel,
    assetName,
    sha256,
    installedAt,
  ];
}

class InstallationResult extends Equatable {
  final bool success;
  final String version;
  final String? error;

  const InstallationResult({
    required this.success,
    required this.version,
    this.error,
  });

  @override
  List<Object?> get props => [success, version, error];
}

class ComponentHashMismatchException implements Exception {
  final String expected;
  final String actual;
  ComponentHashMismatchException({
    required this.expected,
    required this.actual,
  });

  @override
  String toString() =>
      'ComponentHashMismatchException: Expected SHA-256 $expected, but got $actual';
}

class ComponentValidationException implements Exception {
  final String message;
  ComponentValidationException(this.message);

  @override
  String toString() => 'ComponentValidationException: $message';
}

class ComponentNotFoundException implements Exception {
  final ComponentType type;
  ComponentNotFoundException(this.type);

  @override
  String toString() =>
      'ComponentNotFoundException: ${type.name} is not installed or path does not exist';
}
