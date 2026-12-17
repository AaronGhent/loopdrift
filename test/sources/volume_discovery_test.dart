import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/sources/volumes/volume_discovery.dart';

void main() {
  test('parses user mounts from mountinfo', () {
    const source = r'''
36 25 8:1 / /media/user/USB rw,relatime shared:1 - exfat /dev/sda1 rw
37 25 8:2 / /run/media/user/Card\040Reader rw,relatime shared:2 - vfat /dev/sdb1 rw
38 25 8:3 / /proc rw,nosuid - proc proc rw
39 25 8:4 / / rw,relatime - ext4 /dev/sda2 rw
''';

    final volumes = VolumeDiscovery.fromMountInfo(source);

    expect(volumes, hasLength(2));
    expect(volumes.first.path, '/media/user/USB');
    expect(volumes.first.name, 'USB');
    expect(volumes.first.kind, 'exfat');
    expect(volumes.last.path, '/run/media/user/Card Reader');
  });

  test('ignores system mounts and short lines', () {
    const source = '''
36 25 8:1 / /sys rw - sysfs sysfs rw
37 25 8:2 / /mnt/data rw - ntfs /dev/sdc1 rw
bad line
''';

    final volumes = VolumeDiscovery.fromMountInfo(source);

    expect(volumes.single.path, '/mnt/data');
  });

  test('builds Windows drive volumes', () {
    final volumes = VolumeDiscovery.fromWindowsDrives(['C', 'D']);

    expect(volumes.map((volume) => volume.path), ['C:\\', 'D:\\']);
    expect(volumes.map((volume) => volume.name), ['C:', 'D:']);
  });

  test('builds macOS volume paths', () {
    final volumes = VolumeDiscovery.fromMacVolumes(['Macintosh HD', 'USB']);

    expect(volumes.map((volume) => volume.path), [
      '/Volumes/Macintosh HD',
      '/Volumes/USB',
    ]);
  });
}
