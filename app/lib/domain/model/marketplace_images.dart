import 'dart:typed_data';

import 'marketplace_failure.dart';

/// Storage integration requires an approved bucket, policies and URL write path.
abstract interface class MarketplaceImages {
  Future<Uri> upload(ImageTarget target, ImageFile file);
  Future<void> delete(ImageTarget target, Uri url);
}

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
