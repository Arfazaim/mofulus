import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class MlKitOcrService {
  const MlKitOcrService();

  Future<String?> extractLatinText(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final recognized = await recognizer.processImage(inputImage);
      final text = recognized.text.trim();
      return text.isEmpty ? null : text;
    } catch (_) {
      // Fail gracefully so backend OCR fallback can still process the image.
      return null;
    } finally {
      try {
        await recognizer.close();
      } catch (_) {}
    }
  }
}
