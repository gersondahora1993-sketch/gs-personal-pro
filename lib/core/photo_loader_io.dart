import 'dart:io';
import 'package:flutter/material.dart';

/// Retorna o ImageProvider para um arquivo local (Android/iOS/Windows).
ImageProvider imagemDeArquivo(String path) =>
    FileImage(File(path.replaceFirst('file://', '')));
