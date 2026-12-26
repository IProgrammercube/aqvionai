import 'package:flutter/material.dart';

SnackBar errorSnackBar(String message) => SnackBar(
      content: Text(message, style: const TextStyle(color: Colors.white)),
      backgroundColor: Colors.red.shade700,
    );

void showErrorMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context).showSnackBar(errorSnackBar(message));
