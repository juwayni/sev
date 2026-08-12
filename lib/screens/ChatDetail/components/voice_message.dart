import 'package:flutter/material.dart';
import '../../../models/message_model.dart';
import '../../../widgets/custom_audio_player_widget.dart';

class VoiceMessage extends StatelessWidget {
  final MessageModel message;
  final bool isMe;

  const VoiceMessage({
    super.key,
    required this.message,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 250.0),
      child: CustomAudioPlayerWidget(
        url: message.media,
        backgroundColor: isMe ? const Color(0xFFFE3C72).withOpacity(0.1) : Colors.grey.shade100,
        color: isMe ? const Color(0xFFFE3C72) : Colors.grey.shade600,
      ),
    );
  }
}
