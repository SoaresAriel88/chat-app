// lib/components/message_input.dart

import 'dart:async';
import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import '../types/chat.dart';

class MessageInput extends StatefulWidget {
  final bool disabled;
  final Function(String) onSendMessage;
  final VoidCallback onTypingStart;
  final VoidCallback onTypingStop;
  final Function(MobileFile) onSelectAttachment;

  const MessageInput({
    super.key,
    required this.disabled,
    required this.onSendMessage,
    required this.onTypingStart,
    required this.onTypingStop,
    required this.onSelectAttachment,
  });

  @override
  State<MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> {
  final TextEditingController _controller = TextEditingController();
  final AudioRecorder _audioRecorder = AudioRecorder();
  Timer? _typingTimeout;

  bool _isRecording = false;
  String _recordingError = '';

  @override
  void dispose() {
    _controller.dispose();
    _typingTimeout?.cancel();
    _audioRecorder.dispose();
    super.dispose();
  }

  void _handleTyping(String value) {
    widget.onTypingStart();

    if (_typingTimeout != null) {
      _typingTimeout!.cancel();
    }

    _typingTimeout = Timer(const Duration(milliseconds: 700), () {
      widget.onTypingStop();
    });
  }

  void _handleSubmit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    widget.onSendMessage(text);
    _controller.clear();
    widget.onTypingStop();
  }

  /// Mapeia a extensão do arquivo para EXATAMENTE um dos mimetypes que o
  /// backend aceita (allowedMimeTypes em chat-upload.controller.ts).
  /// Retorna 'application/octet-stream' para extensões não suportadas —
  /// tratado como erro antes de tentar o upload.
  String _resolveMimeType(String fileName) {
    final extension = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';

    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'pdf':
        return 'application/pdf';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      default:
        return 'application/octet-stream';
    }
  }

  Future<void> _handlePickFile({bool onlyImages = false}) async {
    if (widget.disabled) return;
    setState(() => _recordingError = '');

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: onlyImages ? FileType.image : FileType.any,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final platformFile = result.files.first;

        if (platformFile.path != null) {
          debugPrint('NOME: ${platformFile.name}');
          debugPrint('EXTENSÃO: ${platformFile.extension}');
          debugPrint('CAMINHO: ${platformFile.path}');

          File selectedFile = File(platformFile.path!);
          String fileName = platformFile.name;

          final extension = platformFile.extension?.toLowerCase();

          // Converte HEIC/HEIF para JPEG
          if (extension == 'heic' || extension == 'heif') {
            final convertedFile = await _convertHeicToJpeg(selectedFile);

            if (convertedFile == null) {
              setState(() {
                _recordingError = 'Erro ao converter imagem HEIC.';
              });
              return;
            }

            selectedFile = convertedFile;
            fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';

            debugPrint('Imagem convertida para JPEG: ${selectedFile.path}');
          }

          final mimeType = _resolveMimeType(fileName);

          if (mimeType == 'application/octet-stream') {
            setState(
              () => _recordingError =
                  'Tipo de arquivo não suportado. Use imagens, PDF, DOCX ou XLSX.',
            );
            return;
          }

          widget.onSelectAttachment(
            MobileFile(uri: selectedFile.path, name: fileName, type: mimeType),
          );
        }
      }
    } catch (e) {
      debugPrint(e.toString());
      setState(() => _recordingError = 'Erro ao selecionar arquivo.');
    }
  }

  Future<void> _startRecording() async {
    if (widget.disabled || _isRecording) return;
    setState(() => _recordingError = '');

    try {
      if (await _audioRecorder.hasPermission()) {
        final tempDir = await getTemporaryDirectory();
        final path =
            '${tempDir.path}/audio-${DateTime.now().millisecondsSinceEpoch}.m4a';

        await _audioRecorder.start(
          const RecordConfig(encoder: AudioEncoder.aacLc),
          path: path,
        );

        setState(() {
          _isRecording = true;
        });
      } else {
        setState(() => _recordingError = 'Permissão do microfone negada.');
      }
    } catch (e) {
      debugPrint(e.toString());
      setState(() {
        _recordingError = 'Não foi possível acessar o microfone.';
        _isRecording = false;
      });
    }
  }

  Future<void> _stopRecording() async {
    if (!_isRecording) return;

    try {
      final path = await _audioRecorder.stop();
      setState(() {
        _isRecording = false;
      });

      if (path != null) {
        // 'audio/mp4' bate exatamente com a allowlist do backend para .m4a (AAC-LC).
        widget.onSelectAttachment(
          MobileFile(
            uri: path,
            name: 'audio-${DateTime.now().millisecondsSinceEpoch}.m4a',
            type: 'audio/mp4',
          ),
        );
      }
    } catch (e) {
      debugPrint(e.toString());
      setState(() => _recordingError = 'Erro ao finalizar gravação.');
    }
  }

  Future<File?> _convertHeicToJpeg(File file) async {
    final directory = await getTemporaryDirectory();

    final targetPath =
        '${directory.path}/${DateTime.now().millisecondsSinceEpoch}.jpg';

    final result = await FlutterImageCompress.compressAndGetFile(
      file.absolute.path,
      targetPath,
      format: CompressFormat.jpeg,
      quality: 90,
    );

    if (result == null) {
      return null;
    }

    return File(result.path);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFF111827),
        border: Border(top: BorderSide(color: Color(0xFF1F2937), width: 1)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_recordingError.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Text(
                _recordingError,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF020617),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.attach_file,
                          color: widget.disabled
                              ? const Color(0xFF4B5563)
                              : const Color(0xFF9CA3AF),
                          size: 20,
                        ),
                        onPressed: widget.disabled
                            ? null
                            : () => _handlePickFile(onlyImages: false),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.image_outlined,
                          color: widget.disabled
                              ? const Color(0xFF4B5563)
                              : const Color(0xFF9CA3AF),
                          size: 20,
                        ),
                        onPressed: widget.disabled
                            ? null
                            : () => _handlePickFile(onlyImages: true),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          enabled: !widget.disabled,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                          maxLines: null,
                          keyboardType: TextInputType.multiline,
                          decoration: InputDecoration(
                            hintText: widget.disabled
                                ? "Conversa desativada"
                                : "Digite sua mensagem...",
                            hintStyle: const TextStyle(
                              color: Color(0xFF6B7280),
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 10,
                            ),
                          ),
                          onChanged: _handleTyping,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onLongPress: widget.disabled ? null : _startRecording,
                    onLongPressUp: widget.disabled ? null : _stopRecording,
                    child: IconButton(
                      icon: Icon(
                        Icons.mic,
                        color: _isRecording
                            ? Colors.red
                            : (widget.disabled
                                  ? const Color(0xFF4B5563)
                                  : const Color(0xFF9CA3AF)),
                        size: 20,
                      ),
                      onPressed: widget.disabled
                          ? null
                          : () {
                              if (_isRecording) {
                                _stopRecording();
                              } else {
                                _startRecording();
                              }
                            },
                    ),
                  ),
                  const SizedBox(width: 4),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _controller,
                    builder: (context, value, child) {
                      final isTextEmpty = value.text.trim().isEmpty;
                      return SizedBox(
                        width: 40,
                        height: 40,
                        child: ElevatedButton(
                          onPressed: (widget.disabled || isTextEmpty)
                              ? null
                              : _handleSubmit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            disabledBackgroundColor: const Color(0xFF1F2937),
                            padding: EdgeInsets.zero,
                            shape: const CircleBorder(),
                          ),
                          child: const Icon(
                            Icons.send,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
