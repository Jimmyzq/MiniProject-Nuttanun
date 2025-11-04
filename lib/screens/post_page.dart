import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';

class PostPage extends StatefulWidget {
  const PostPage({super.key});

  @override
  State<PostPage> createState() => _PostPageState();
}

class _PostPageState extends State<PostPage> {
  final TextEditingController _controller = TextEditingController();
  File? _mediaFile;
  bool _isVideo = false;
  ChewieController? _chewieController;

  // ✅ ฟังก์ชันเลือกรูปหรือวิดีโอ
  Future<void> _pickMedia({required bool isVideo}) async {
    final picker = ImagePicker();
    final picked = isVideo
        ? await picker.pickVideo(source: ImageSource.gallery)
        : await picker.pickImage(source: ImageSource.gallery);

    if (picked != null) {
      setState(() {
        _mediaFile = File(picked.path);
        _isVideo = isVideo;
      });

      if (_isVideo) {
        final videoPlayerController = VideoPlayerController.file(_mediaFile!);
        await videoPlayerController.initialize();
        _chewieController = ChewieController(
          videoPlayerController: videoPlayerController,
          aspectRatio: 16 / 9,
          autoPlay: false,
          looping: false,
        );
        setState(() {});
      }
    }
  }

  // ✅ ฟังก์ชันอัปโหลดไฟล์ไปยัง Firebase Storage
  Future<String?> _uploadFile() async {
    if (_mediaFile == null) return null;

    final fileName = DateTime.now().millisecondsSinceEpoch.toString();
    final ref = FirebaseStorage.instance.ref().child('posts').child(fileName);

    final uploadTask = await ref.putFile(_mediaFile!);
    final downloadUrl = await uploadTask.ref.getDownloadURL();
    return downloadUrl;
  }

  // ✅ ฟังก์ชันโพสต์
  Future<void> _submitPost() async {
    final text = _controller.text.trim();
    if (text.isEmpty && _mediaFile == null) return;

    final userId = FirebaseAuth.instance.currentUser?.uid ?? 'ไม่ระบุ';
    String? mediaUrl;

    if (_mediaFile != null) {
      mediaUrl = await _uploadFile();
    }

    await FirebaseFirestore.instance.collection('posts').add({
      'userId': userId,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
      'imageUrl': !_isVideo ? mediaUrl : '',
      'videoUrl': _isVideo ? mediaUrl : '',
    });

    _controller.clear();
    _mediaFile = null;
    _chewieController?.dispose();

    if (mounted) Navigator.pop(context, true);
  }

  @override
  void dispose() {
    _controller.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('สร้างโพสต์'),
        backgroundColor: Colors.teal,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 📝 กล่องข้อความโพสต์
            TextField(
              controller: _controller,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'พิมพ์ข้อความของคุณ...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // 🎞 ตัวอย่างสื่อที่เลือก
            if (_mediaFile != null) ...[
              _isVideo
                  ? AspectRatio(
                      aspectRatio: 16 / 9,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: _chewieController != null
                            ? Chewie(controller: _chewieController!)
                            : const Center(child: CircularProgressIndicator()),
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        _mediaFile!,
                        width: double.infinity,
                        height: 250,
                        fit: BoxFit.cover,
                      ),
                    ),
              const SizedBox(height: 12),
              Center(
                child: TextButton.icon(
                  onPressed: () => setState(() => _mediaFile = null),
                  icon: const Icon(Icons.close, color: Colors.red),
                  label: const Text("ลบสื่อที่เลือก", style: TextStyle(color: Colors.red)),
                ),
              ),
            ],

            const SizedBox(height: 16),

            // 📸 ปุ่มเลือกรูปหรือวิดีโอ
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _pickMedia(isVideo: false),
                  icon: const Icon(Icons.image),
                  label: const Text("เลือกรูป"),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                ),
                ElevatedButton.icon(
                  onPressed: () => _pickMedia(isVideo: true),
                  icon: const Icon(Icons.videocam),
                  label: const Text("เลือกวิดีโอ"),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // 🚀 ปุ่มโพสต์
            ElevatedButton(
              onPressed: _submitPost,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                minimumSize: const Size.fromHeight(50),
              ),
              child: const Text('โพสต์', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
