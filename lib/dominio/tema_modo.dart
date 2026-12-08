import 'package:flutter/material.dart';

/// Ajuste `tema` → modo de tema. Cualquier otro valor (o ninguno) sigue al sistema.
ThemeMode modoDeTema(String? valor) => switch (valor) {
      'claro' => ThemeMode.light,
      'oscuro' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
