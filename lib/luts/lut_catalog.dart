class BundledLut {
  const BundledLut({
    required this.id,
    required this.name,
    required this.assetPath,
  });

  final String id;
  final String name;
  final String assetPath;
}

class LutCatalog {
  const LutCatalog._();

  static const List<BundledLut> bundled = [
    BundledLut(
      id: 'animate_diff_pop',
      name: 'AnimateDiff Pop',
      assetPath: 'assets/luts/animate_diff_pop.cube',
    ),
    BundledLut(
      id: 'teal_and_orange',
      name: 'Teal and Orange',
      assetPath: 'assets/luts/teal_and_orange.cube',
    ),
    BundledLut(
      id: 'cyberpunk_neon',
      name: 'Cyberpunk Neon',
      assetPath: 'assets/luts/cyberpunk_neon.cube',
    ),
    BundledLut(
      id: 'bleach_bypass',
      name: 'Bleach Bypass',
      assetPath: 'assets/luts/bleach_bypass.cube',
    ),
    BundledLut(
      id: 'warm_film',
      name: 'Warm Film',
      assetPath: 'assets/luts/warm_film.cube',
    ),
    BundledLut(
      id: 'cool_moonlight',
      name: 'Cool Moonlight',
      assetPath: 'assets/luts/cool_moonlight.cube',
    ),
  ];
}
