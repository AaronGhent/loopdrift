import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/features/share/shared_media.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('nz.aghent.loopdrift/share');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('parses a shared media map and builds a playback clip', () {
    final media = SharedMedia.fromMap({
      'uri': 'content://media/external/video/media/7',
      'name': 'holiday.mp4',
      'mimeType': 'video/mp4',
      'sizeBytes': 2048,
      'durationMs': 9000,
    });

    expect(media.uri, 'content://media/external/video/media/7');
    expect(media.name, 'holiday.mp4');
    expect(media.mimeType, 'video/mp4');
    expect(media.sizeBytes, 2048);
    expect(media.durationMs, 9000);
    final clip = media.toPlaybackClip();
    expect(clip.key, 'share:content://media/external/video/media/7');
    expect(clip.locator, 'content://media/external/video/media/7');
    expect(clip.name, 'holiday.mp4');
    expect(clip.savePosition, isFalse);
  });

  test('uses a fallback name when the share name is missing', () {
    final media = SharedMedia.fromMap({
      'uri': 'content://media/external/video/media/8',
    });
    expect(media.name, 'Shared video');
  });

  test('takes a pending share and delivers later shares', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'takePending') {
        return {
          'uri': 'content://media/external/video/media/9',
          'name': 'pending.mp4',
        };
      }
      return null;
    });

    final inbox = SharedMediaInbox();
    addTearDown(inbox.dispose);
    final pending = await inbox.takePending();
    expect(pending?.name, 'pending.mp4');

    final received = <SharedMedia>[];
    inbox.listen(received.add);
    await messenger.handlePlatformMessage(
      'nz.aghent.loopdrift/share',
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('sharedMedia', {
          'uri': 'content://media/external/video/media/10',
          'name': 'incoming.mp4',
        }),
      ),
      (_) {},
    );
    await Future<void>.delayed(Duration.zero);
    expect(received.single.name, 'incoming.mp4');
  });
}
