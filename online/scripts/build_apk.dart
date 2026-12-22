// Fork helper script: analyze, test, build split arm64-v8a release APK, and copy to ../deliverables/.
import 'dart:io';

Future<void> main(List<String> args) async {
  final offline = args.contains('--offline');
  final skipTests = args.contains('--skip-tests');
  final flutter = Platform.isWindows ? 'flutter.bat' : 'flutter';

  Future<void> runStep(String label, List<String> cmd) async {
    stdout.writeln('==> $label');
    final proc = await Process.start(
      cmd.first,
      cmd.sublist(1),
      mode: ProcessStartMode.inheritStdio,
      runInShell: Platform.isWindows,
    );
    final code = await proc.exitCode;
    if (code != 0) {
      stderr.writeln('FAILED ($code): $label');
      exit(code);
    }
  }

  if (!skipTests) {
    await runStep('Analyze', <String>[flutter, 'analyze', '--no-pub']);
    await runStep('Test', <String>[flutter, 'test', '--no-pub']);
  }

  await runStep('Build arm64-v8a Release APK', <String>[
    flutter,
    'build',
    'apk',
    '--release',
    '--flavor',
    'github',
    '--split-per-abi',
    '--target-platform',
    'android-arm64',
    '--dart-define=UPDATE_CHECK=false',
    '-Dorg.gradle.project.force-version-code-ignoring-abi=true',
    if (offline) '--offline',
  ]);

  final built = File(
    'build/app/outputs/flutter-apk/app-arm64-v8a-github-release.apk',
  );
  if (!built.existsSync()) {
    stderr.writeln('Built APK not found at: ${built.path}');
    exit(1);
  }
  final outDir = Directory('../deliverables')..createSync(recursive: true);
  final dest = File('${outDir.path}/xiaozhangben-online-v1.20.17.apk');
  built.copySync(dest.path);
  stdout.writeln(
    'Copied APK (${(dest.lengthSync() / 1048576).toStringAsFixed(2)} MB) -> ${dest.path}',
  );
}
