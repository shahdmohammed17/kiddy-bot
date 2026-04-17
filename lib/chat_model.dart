
import 'package:flutter/material.dart';

class ChatMessage {
  final String text;
  final bool isUserMessage;
  final Widget? mediaWidget;
  final bool isLoading;

  ChatMessage({
    required this.text,
    required this.isUserMessage,
    this.mediaWidget,
    this.isLoading = false,
  });
}
