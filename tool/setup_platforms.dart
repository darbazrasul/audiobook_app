// Generates the Android and iOS projects (if missing) and applies the native
// configuration that background audio needs. Safe to run more than once.
//
//   dart run tool/setup_platforms.dart
//
// What it changes:
// * Android: INTERNET/WAKE_LOCK/FOREGROUND_SERVICE permissions, the
//   audio_service <service> and <receiver>, MainActivity → AudioServiceActivity,
//   app label.
// * iOS: UIBackgroundModes = audio, display name.

import 'dart:io';

const String appLabel = 'Folio';

Future<void> main() async {
  if (!File('pubspec.yaml').existsSync()) {
    _fail('Run this from the project root (the folder with pubspec.yaml).');
  }

  if (!Directory('android').existsSync() || !Directory('ios').existsSync()) {
    stdout.writeln('• Generating platform folders with `flutter create` …');
    final result = await Process.run(
      'flutter',
      ['create', '--project-name', 'audiobook_app', '--org', 'com.example', '--platforms', 'android,ios', '.'],
      runInShell: true,
    );
    stdout.write(result.stdout);
    if (result.exitCode != 0) {
      stderr.write(result.stderr);
      _fail('`flutter create` failed. Is Flutter on your PATH?');
    }
  }

  _patchAndroidManifest();
  _patchMainActivity();
  _patchInfoPlist();

  stdout.writeln('\n✓ Done. Next: flutter pub get && flutter run');
}

void _patchAndroidManifest() {
  final file = File('android/app/src/main/AndroidManifest.xml');
  if (!file.existsSync()) return _skip('AndroidManifest.xml not found');
  var xml = file.readAsStringSync();
  final original = xml;

  if (!xml.contains('xmlns:tools=')) {
    xml = xml.replaceFirst('<manifest', '<manifest xmlns:tools="http://schemas.android.com/tools"');
  }

  const permissions = [
    'android.permission.INTERNET',
    'android.permission.WAKE_LOCK',
    'android.permission.FOREGROUND_SERVICE',
    'android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK',
    'android.permission.POST_NOTIFICATIONS',
  ];
  final missing = permissions.where((p) => !xml.contains('"$p"')).toList();
  if (missing.isNotEmpty) {
    final manifestTagEnd = xml.indexOf('>', xml.indexOf('<manifest')) + 1;
    final lines = missing.map((p) => '\n    <uses-permission android:name="$p"/>').join();
    xml = xml.replaceRange(manifestTagEnd, manifestTagEnd, lines);
  }

  if (!xml.contains('com.ryanheise.audioservice.AudioService"')) {
    const components = '''
        <!-- Background playback (audio_service) -->
        <service android:name="com.ryanheise.audioservice.AudioService"
            android:foregroundServiceType="mediaPlayback"
            android:exported="true" tools:ignore="Instantiatable">
            <intent-filter>
                <action android:name="android.media.browse.MediaBrowserService" />
            </intent-filter>
        </service>
        <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver"
            android:exported="true" tools:ignore="Instantiatable">
            <intent-filter>
                <action android:name="android.intent.action.MEDIA_BUTTON" />
            </intent-filter>
        </receiver>
    ''';
    final end = xml.lastIndexOf('</application>');
    if (end == -1) return _skip('No </application> in AndroidManifest.xml');
    xml = xml.replaceRange(end, end, components);
  }

  xml = xml.replaceFirst(RegExp(r'android:label="[^"]*"'), 'android:label="$appLabel"');

  if (xml != original) {
    file.writeAsStringSync(xml);
    stdout.writeln('• Patched AndroidManifest.xml');
  } else {
    stdout.writeln('• AndroidManifest.xml already configured');
  }
}

void _patchMainActivity() {
  final root = Directory('android/app/src/main');
  if (!root.existsSync()) return _skip('android/app/src/main not found');

  final candidates = root
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('MainActivity.kt') || f.path.endsWith('MainActivity.java'));

  for (final file in candidates) {
    var source = file.readAsStringSync();
    if (source.contains('AudioServiceActivity')) {
      stdout.writeln('• MainActivity already extends AudioServiceActivity');
      continue;
    }
    source = source
        .replaceAll(
          'import io.flutter.embedding.android.FlutterActivity',
          'import com.ryanheise.audioservice.AudioServiceActivity',
        )
        .replaceAll(': FlutterActivity()', ': AudioServiceActivity()')
        .replaceAll('extends FlutterActivity', 'extends AudioServiceActivity');
    file.writeAsStringSync(source);
    stdout.writeln('• MainActivity now extends AudioServiceActivity');
  }
}

void _patchInfoPlist() {
  final file = File('ios/Runner/Info.plist');
  if (!file.existsSync()) return _skip('Info.plist not found');
  var plist = file.readAsStringSync();
  final original = plist;

  if (!plist.contains('<key>UIBackgroundModes</key>')) {
    const modes = '\t<key>UIBackgroundModes</key>\n\t<array>\n\t\t<string>audio</string>\n\t</array>\n';
    final end = plist.lastIndexOf('</dict>');
    plist = plist.replaceRange(end, end, modes);
  }

  plist = plist.replaceFirst(
    RegExp(r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)'),
    '<key>CFBundleDisplayName</key>\n\t<string>$appLabel</string>',
  );

  if (plist != original) {
    file.writeAsStringSync(plist);
    stdout.writeln('• Patched Info.plist');
  } else {
    stdout.writeln('• Info.plist already configured');
  }
}

void _skip(String reason) => stdout.writeln('! Skipped: $reason');

Never _fail(String message) {
  stderr.writeln('✗ $message');
  exit(1);
}
