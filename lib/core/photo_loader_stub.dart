import 'package:flutter/material.dart';

/// Versão web: usa a URL (http ou blob) diretamente.
ImageProvider imagemDeArquivo(String path) => NetworkImage(path);
