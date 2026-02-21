import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class FruitAI {
  Interpreter? _interpreter;
  List<String> labels = [];

  Future loadModel() async {
    _interpreter = await Interpreter.fromAsset('fruit_model.tflite');

    final data = await rootBundle.loadString('assets/labels.txt');
    labels = data.split('\n');
  }

  Float32List _processImage(File imageFile) {
    img.Image image = img.decodeImage(imageFile.readAsBytesSync())!;
    img.Image resized = img.copyResize(image, width: 224, height: 224);

    var buffer = Float32List(1 * 224 * 224 * 3);
    int index = 0;

    for (int y = 0; y < 224; y++) {
      for (int x = 0; x < 224; x++) {
        final pixel = resized.getPixel(x, y);

        buffer[index++] = pixel.r / 255.0;
        buffer[index++] = pixel.g / 255.0;
        buffer[index++] = pixel.b / 255.0;
      }
    }

    return buffer;
  }

  Map predict(File imageFile) {
    final input = _processImage(imageFile);

    final output = List.generate(
      1,
      (_) => List<double>.filled(labels.length, 0.0),
    );

    _interpreter!.run(input.reshape([1, 224, 224, 3]), output);

    double maxScore = 0;
    int maxIndex = 0;

    for (int i = 0; i < labels.length; i++) {
      if (output[0][i] > maxScore) {
        maxScore = output[0][i];
        maxIndex = i;
      }
    }

    String label = labels[maxIndex];

    String fruit = label;
    String grade = "Unknown";

    if (label.contains("_")) {
      var parts = label.split("_");
      fruit = parts[0];
      grade = parts[1];
    }

    return {"fruit": fruit, "grade": grade, "confidence": maxScore};
  }
}
