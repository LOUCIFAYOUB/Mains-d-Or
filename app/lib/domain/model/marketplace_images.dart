import 'dart:typed_data';

import 'marketplace_failure.dart';

enum ImageTargetKind { product, boutiqueLogo, boutiqueImage }

typedef ImageTarget = ({ImageTargetKind kind, int id});
typedef ImageFile = ({Uint8List bytes, String mimeType});

class ImageLimits {
  const ImageLimits({required this.mimeTypes, required this.maxBytes});

  final Set<String> mimeTypes;
  final int maxBytes;

  void validate(ImageFile file) {
    if (file.bytes.isEmpty ||
        file.bytes.lengthInBytes > maxBytes ||
        !mimeTypes.contains(file.mimeType)) {
      throw MarketplaceFailure.invalidInput;
    }
  }
}

const catalogueLimits = ImageLimits(
  mimeTypes: {'image/jpeg', 'image/png', 'image/webp'},
  maxBytes: 5242880,
);

String imageBucket(ImageTargetKind kind) =>
    kind == ImageTargetKind.product ? 'images-produits' : 'images-boutiques';

String relativeImagePath(String path) {
  if (path.trim() != path ||
      path.contains(RegExp(r'[\\%?#:\x00-\x1f]')) ||
      path.split('/').any((s) => s.isEmpty || s == '.' || s == '..')) {
    throw MarketplaceFailure.invalidInput;
  }
  return path;
}

abstract interface class MarketplaceImages {
  Future<Uri?> resolve(ImageTargetKind kind, String path, {bool force});
  Future<void> replace(ImageTarget target, ImageFile file);
  Future<void> delete(ImageTarget target, String expectedPath);
}

/// An approved adapter must allocate a fresh path and atomically bind it.
/// No deletion or compensating write on ambiguous failures.
abstract interface class ImageWriter {
  Future<String> uploadNew(ImageTarget target, ImageFile file);
  Future<void> bind(ImageTarget target, String relativePath);

  /// The adapter must check ownership and the current binding before removal.
  Future<void> removeIfCurrent(ImageTarget target, String expectedPath);
}
