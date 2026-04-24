import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:provider/provider.dart';
import '../models/media_item.dart';
import '../providers/gallery_provider.dart';

class VideoPlayerScreen extends StatefulWidget {
  final MediaItem mediaItem;

  const VideoPlayerScreen({super.key, required this.mediaItem});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late VideoPlayerController _videoPlayerController;
  ChewieController? _chewieController;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    _videoPlayerController = VideoPlayerController.file(
      File(widget.mediaItem.filePath),
    );

    await _videoPlayerController.initialize();

    _chewieController = ChewieController(
      videoPlayerController: _videoPlayerController,
      autoPlay: true,
      looping: false,
      aspectRatio: _videoPlayerController.value.aspectRatio,
      allowFullScreen: true,
      allowedScreenSleep: false,
      materialProgressColors: ChewieProgressColors(
        playedColor: Colors.blue,
        handleColor: Colors.white,
        backgroundColor: Colors.grey,
        bufferedColor: Colors.blue.withOpacity(0.3),
      ),
    );

    setState(() {
      _isInitialized = true;
    });
  }

  @override
  void dispose() {
    _videoPlayerController.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.mediaItem.fileName),
        actions: [
          IconButton(
            icon: Icon(
              widget.mediaItem.isFavorite
                  ? Icons.favorite
                  : Icons.favorite_border,
            ),
            onPressed: () {
              context.read<GalleryProvider>().toggleFavorite(widget.mediaItem);
              setState(() {});
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'favorite',
                child: Row(
                  children: [
                    Icon(Icons.favorite),
                    SizedBox(width: 8),
                    Text('Agregar a favoritos'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'vault',
                child: Row(
                  children: [
                    Icon(Icons.lock),
                    SizedBox(width: 8),
                    Text('Mover a bóveda'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'trash',
                child: Row(
                  children: [
                    Icon(Icons.delete),
                    SizedBox(width: 8),
                    Text('Mover a papelera'),
                  ],
                ),
              ),
            ],
            onSelected: (value) => _handleAction(value),
          ),
        ],
      ),
      body: Center(
        child: _isInitialized
            ? Chewie(
                controller: _chewieController!,
              )
            : const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'Cargando video...',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
      ),
    );
  }

  void _handleAction(String action) {
    final provider = context.read<GalleryProvider>();
    
    switch (action) {
      case 'favorite':
        provider.toggleFavorite(widget.mediaItem);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Agregado a favoritos')),
        );
        break;
      case 'vault':
        provider.moveToVault([widget.mediaItem]);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Movido a la bóveda')),
        );
        Navigator.pop(context);
        break;
      case 'trash':
        provider.moveToTrash([widget.mediaItem]);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Movido a la papelera')),
        );
        Navigator.pop(context);
        break;
    }
  }
}
