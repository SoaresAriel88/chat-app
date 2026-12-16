// lib/components/message_bubble.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:url_launcher/url_launcher.dart';
import '../types/chat.dart';
import '../hooks/chat_provider.dart';
import '../environment.dart';
import 'avatar.dart';
import '../screens/image_view_page.dart';
import 'dart:async';

class MessageBubble extends StatefulWidget {
  final Message message;

  const MessageBubble({super.key, required this.message});

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {

  final AudioPlayer _audioPlayer = AudioPlayer();

  bool _isPlaying = false;

  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;


  @override
  void initState() {
    super.initState();


    _audioPlayer.onPlayerStateChanged.listen((state) {

      if (!mounted) return;

      setState(() {
        _isPlaying = state == PlayerState.playing;
      });

    });


    _audioPlayer.onPositionChanged.listen((position){

      if (!mounted) return;

      setState(() {
        _currentPosition = position;
      });

    });


    _audioPlayer.onDurationChanged.listen((duration){

      if (!mounted) return;

      setState(() {
        _totalDuration = duration;
      });

    });


    _audioPlayer.onPlayerComplete.listen((event){

      if (!mounted) return;

      setState(() {
        _isPlaying = false;
        _currentPosition = Duration.zero;
      });

    });

}

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  String _formatTime(String dateString) {
    try {
      final date = DateTime.parse(dateString).toLocal();
      final hours = date.hour.toString().padLeft(2, '0');
      final minutes = date.minute.toString().padLeft(2, '0');
      return '$hours:$minutes';
    } catch (_) {
      return '';
    }
  }

  String _formatFileSize(int? size) {
    if (size == null) return '';
    final sizeInKilobytes = size / 1024;
    if (sizeInKilobytes < 1024) {
      return '${sizeInKilobytes.toStringAsFixed(1)} KB';
    }
    final sizeInMegabytes = sizeInKilobytes / 1024;
    return '${sizeInMegabytes.toStringAsFixed(1)} MB';
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');

    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');

    return '$minutes:$seconds';
  }

  String _getFileUrl(String? fileUrl) {
    if (fileUrl == null) return '';
    if (fileUrl.startsWith('http://') || fileUrl.startsWith('https://')) {
      return fileUrl;
    }
    return '${Environment.apiUrl}$fileUrl';
  }

  Future<void> _handleOpenLink(String url) async {
    try {
      final uri = Uri.parse(url);

      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!opened) {
        debugPrint('Não foi possível abrir: $url');
      }
    } catch (e) {
      debugPrint('Erro ao abrir arquivo: $e');
    }
  }

  Future<void> _handlePlayPauseAudio(String url) async {
    if (url.isEmpty) return;

    try {
      debugPrint('🎵 TENTANDO TOCAR AUDIO: $url');

      if (_isPlaying) {
        await _audioPlayer.pause();

        debugPrint('⏸ AUDIO PAUSADO');
      } else {
        await _audioPlayer.play(UrlSource(url));

        debugPrint('▶️ AUDIO INICIADO');
      }
    } catch (e) {
      debugPrint('❌ ERRO AUDIO: $e');

      if (!mounted) return;

      setState(() {
        _isPlaying = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    final currentUser = chatProvider.currentUser;

    final isOwnMessage = currentUser != null
        ? widget.message.authorId == currentUser.id
        : false;

    // FIX: 'currentUser' é User? — o Dart não promove para não-nulo aqui.
    // Usar ?.name com fallback evita o erro estático que corrompia a resolução
    // de tipos do arquivo (e gerava os falsos erros em MessageList).
    final authorName = (widget.message.author?.name.isNotEmpty ?? false)
        ? widget.message.author!.name
        : (isOwnMessage ? (currentUser?.name ?? 'Você') : 'Usuário');

    final attachmentUrl = _getFileUrl(widget.message.fileUrl);

    return Align(
      alignment: isOwnMessage ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isOwnMessage) ...[
              Avatar(name: authorName, status: widget.message.author?.status),
              const SizedBox(width: 8),
            ],

            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isOwnMessage
                      ? const Color(0xFF2563EB)
                      : const Color(0xFF1F2937),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft: Radius.circular(isOwnMessage ? 16 : 4),
                    bottomRight: Radius.circular(isOwnMessage ? 4 : 16),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isOwnMessage)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4.0),
                        child: Text(
                          authorName,
                          style: const TextStyle(
                            color: Color(0xFF60A5FA),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                    if (widget.message.type == 'TEXT' &&
                        widget.message.content != null)
                      Text(
                        widget.message.content!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          height: 1.3,
                        ),
                      ),

                    if (widget.message.type == 'IMAGE' &&
                        attachmentUrl.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ImageViewPage(imageUrl: attachmentUrl),
                            ),
                          );
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            attachmentUrl,
                            width: 240,
                            height: 160,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                                  width: 240,
                                  height: 160,
                                  color: const Color(0xFF020617),
                                  child: const Icon(
                                    Icons.broken_image,
                                    color: Colors.grey,
                                  ),
                                ),
                          ),
                        ),
                      ),

                    if (widget.message.type == 'FILE' &&
                        attachmentUrl.isNotEmpty)
                      InkWell(
                        onTap: () => _handleOpenLink(attachmentUrl),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF020617),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.description,
                                size: 24,
                                color: Color(0xFF60A5FA),
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.message.fileName ??
                                          'Arquivo enviado',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (widget.message.fileSize != null)
                                      Text(
                                        _formatFileSize(
                                          widget.message.fileSize,
                                        ),
                                        style: const TextStyle(
                                          color: Color(0xFF9CA3AF),
                                          fontSize: 11,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    if (widget.message.type == 'AUDIO' &&
                        attachmentUrl.isNotEmpty)
                      InkWell(
                        onTap: () => _handlePlayPauseAudio(attachmentUrl),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF020617),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFF2563EB),
                                ),
                                child: Icon(
                                  _isPlaying ? Icons.pause : Icons.play_arrow,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _isPlaying
                                        ? 'Tocando áudio'
                                        : 'Mensagem de voz',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                    ),
                                  ),

                                  Text(
                                    '${_formatDuration(_currentPosition)} / ${_formatDuration(_totalDuration)}',
                                    style: const TextStyle(
                                      color: Color(0xFF9CA3AF),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              if (widget.message.audioDuration != null)
                                Text(
                                  ' (${widget.message.audioDuration}s)',
                                  style: const TextStyle(
                                    color: Color(0xFF9CA3AF),
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    if (widget.message.type != 'TEXT' &&
                        widget.message.content != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6.0),
                        child: Text(
                          widget.message.content!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Text(
                        _formatTime(widget.message.createdAt),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF9CA3AF),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
