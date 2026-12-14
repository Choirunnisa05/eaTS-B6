import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Foto yang dipilih dari galeri, siap diunggah.
class PickedPhoto {
  const PickedPhoto(this.bytes, this.fileName);

  final Uint8List bytes;
  final String fileName;
}

/// Membuka galeri HP. Ukuran diperkecil supaya unggahan cepat
/// dan hemat kuota Storage. Mengembalikan null kalau dibatalkan.
Future<PickedPhoto?> pickPhotoFromGallery() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1080,
    maxHeight: 1080,
    imageQuality: 80,
  );
  if (file == null) return null;
  return PickedPhoto(await file.readAsBytes(), file.name);
}
