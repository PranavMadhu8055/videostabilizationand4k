import 'dart:io';

import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:video_player/video_player.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Video Stabilizer and 4K Converter',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  File? _video;
  VideoPlayerController? _videoPlayerController;
  bool _isProcessing = false;
  String _processingStatus = '';

  Future<void> _pickVideo() async {
    final status = await Permission.storage.request();
    if (status.isGranted) {
      final picker = ImagePicker();
      final pickedFile = await picker.pickVideo(source: ImageSource.gallery);

      if (pickedFile != null) {
        setState(() {
          _video = File(pickedFile.path);
          _videoPlayerController = VideoPlayerController.file(_video!)
            ..initialize().then((_) {
              setState(() {});
              _videoPlayerController!.play();
            });
        });
      }
    } else {
      // Handle permission denied
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permission denied')),
      );
    }
  }

  Future<void> _stabilizeVideo() async {
    if (_video == null) return;

    setState(() {
      _isProcessing = true;
      _processingStatus = 'Stabilizing...';
    });

    final inputPath = _video!.path;
    final outputPath = '${Directory.systemTemp.path}/stabilized.mp4';

    final command =
        '-i $inputPath -vf vidstabdetect=shakiness=5:accuracy=15 -f null -';
    final command2 =
        '-i $inputPath -vf vidstabtransform=smoothing=30:input="$outputPath" -c:v mpeg4 $outputPath';

    await FFmpegKit.execute(command).then((session) async {
      final returnCode = await session.getReturnCode();

      if (ReturnCode.isSuccess(returnCode)) {
        await FFmpegKit.execute(command2).then((session) async {
          final returnCode = await session.getReturnCode();

          if (ReturnCode.isSuccess(returnCode)) {
            setState(() {
              _video = File(outputPath);
              _videoPlayerController = VideoPlayerController.file(_video!)
                ..initialize().then((_) {
                  setState(() {});
                  _videoPlayerController!.play();
                });
            });
          } else {
            // Handle error
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Error stabilizing video')),
            );
          }
        });
      } else {
        // Handle error
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error stabilizing video')),
        );
      }
    });

    setState(() {
      _isProcessing = false;
      _processingStatus = '';
    });
  }

  Future<void> _convertTo4k() async {
    if (_video == null) return;

    setState(() {
      _isProcessing = true;
      _processingStatus = 'Converting to 4K...';
    });

    final inputPath = _video!.path;
    final outputPath = '${Directory.systemTemp.path}/4k.mp4';

    final command = '-i $inputPath -vf scale=3840:2160 -c:v mpeg4 $outputPath';

    await FFmpegKit.execute(command).then((session) async {
      final returnCode = await session.getReturnCode();

      if (ReturnCode.isSuccess(returnCode)) {
        setState(() {
          _video = File(outputPath);
          _videoPlayerController = VideoPlayerController.file(_video!)
            ..initialize().then((_) {
              setState(() {});
              _videoPlayerController!.play();
            });
        });
      } else {
        // Handle error
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error converting to 4K')),
        );
      }
    });

    setState(() {
      _isProcessing = false;
      _processingStatus = '';
    });
  }

  @override
  void dispose() {
    _videoPlayerController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Video Stabilizer and 4K Converter'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (_video != null)
              Expanded(
                child: AspectRatio(
                  aspectRatio: _videoPlayerController!.value.aspectRatio,
                  child: VideoPlayer(_videoPlayerController!),
                ),
              )
            else
              const Text('No video selected.'),
            if (_isProcessing)
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 8),
                    Text(_processingStatus),
                  ],
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            onPressed: _pickVideo,
            tooltip: 'Pick Video',
            child: const Icon(Icons.video_library),
          ),
          const SizedBox(height: 16),
          FloatingActionButton(
            onPressed: _isProcessing ? null : _stabilizeVideo,
            tooltip: 'Stabilize Video',
            child: const Icon(Icons.transform),
          ),
          const SizedBox(height: 16),
          FloatingActionButton(
            onPressed: _isProcessing ? null : _convertTo4k,
            tooltip: 'Convert to 4K',
            child: const Icon(Icons.four_k),
          ),
        ],
      ),
    );
  }
}