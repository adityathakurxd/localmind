import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';

class ChatComposer extends StatefulWidget {
  const ChatComposer({
    required this.isGenerating,
    required this.onSend,
    required this.onStop,
    this.hintText = 'Message LocalMind',
    super.key,
  });

  final bool isGenerating;
  final ValueChanged<String> onSend;
  final VoidCallback onStop;
  final String hintText;

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.isGenerating || _controller.text.trim().isEmpty) return;
    widget.onSend(_controller.text);
    _controller.clear();
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.enter): _submit},
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        autofocus: true,
        minLines: 1,
        maxLines: 6,
        textInputAction: TextInputAction.newline,
        decoration: InputDecoration(
          hintText:
              '${widget.hintText} · Enter to send, Shift+Enter for a '
              'new line',
          filled: true,
          fillColor: AppColors.background,
          contentPadding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.radius * 1.4),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.radius * 1.4),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          suffixIcon: Padding(
            padding: const EdgeInsets.all(6),
            child: widget.isGenerating
                ? IconButton.filledTonal(
                    tooltip: 'Stop',
                    onPressed: widget.onStop,
                    icon: const Icon(Icons.stop),
                  )
                : IconButton.filled(
                    tooltip: 'Send',
                    onPressed: _submit,
                    icon: const Icon(Icons.arrow_upward),
                  ),
          ),
        ),
      ),
    );
  }
}
