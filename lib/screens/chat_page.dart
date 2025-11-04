import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';

class ChatPage extends StatefulWidget {
  final String chatId;
  const ChatPage({super.key, required this.chatId});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final currentUser = FirebaseAuth.instance.currentUser!;
  final picker = ImagePicker();

  // ✅ ส่งข้อความ / รูป / วิดีโอ
  Future<void> sendMessage({
    String? text,
    String? imageUrl,
    String? videoUrl,
  }) async {
    if ((text == null || text.trim().isEmpty) &&
        imageUrl == null &&
        videoUrl == null) return;

    await FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatId)
        .collection('messages')
        .add({
      'senderId': currentUser.uid,
      'text': text ?? '',
      'imageUrl': imageUrl ?? '',
      'videoUrl': videoUrl ?? '',
      'type': videoUrl != null
          ? 'video'
          : (imageUrl != null ? 'image' : 'text'),
      'timestamp': FieldValue.serverTimestamp(),
    });

    _messageController.clear();
  }

  // ✅ เลือกรูปจากแกลเลอรี่
  Future<void> sendImage() async {
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked == null) return;

    File file = File(picked.path);
    String fileName =
        '${DateTime.now().millisecondsSinceEpoch}_${picked.name}';
    final ref =
        FirebaseStorage.instance.ref().child('chat_images').child(fileName);

    await ref.putFile(file);
    String url = await ref.getDownloadURL();

    await sendMessage(imageUrl: url);
  }

  // ✅ เลือกวิดีโอจากแกลเลอรี่
  Future<void> sendVideo() async {
    final picked = await picker.pickVideo(source: ImageSource.gallery);
    if (picked == null) return;

    File file = File(picked.path);
    String fileName =
        '${DateTime.now().millisecondsSinceEpoch}_${picked.name}';
    final ref =
        FirebaseStorage.instance.ref().child('chat_videos').child(fileName);

    await ref.putFile(file);
    String url = await ref.getDownloadURL();

    await sendMessage(videoUrl: url);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Chat")),
      body: Column(
        children: [
          // ------------------- แสดงข้อความ -------------------
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('chats')
                  .doc(widget.chatId)
                  .collection('messages')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                var docs = snapshot.data!.docs;

                return ListView.builder(
                  reverse: true,
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var data = docs[index];
                    bool isMe = data['senderId'] == currentUser.uid;
                    final type = data['type'];

                    Widget messageWidget;

                    if (type == 'image') {
                      messageWidget = Image.network(
                        data['imageUrl'],
                        width: 160,
                        fit: BoxFit.cover,
                      );
                    } else if (type == 'video') {
                      messageWidget =
                          ChatVideoPlayer(videoUrl: data['videoUrl']);
                    } else {
                      messageWidget = Text(data['text']);
                    }

                    return Align(
                      alignment: isMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 5),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isMe ? Colors.teal[100] : Colors.grey[300],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: messageWidget,
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // ------------------- ช่องพิมพ์ข้อความ -------------------
          SafeArea(
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.image),
                  tooltip: "ส่งรูปภาพ",
                  onPressed: sendImage,
                ),
                IconButton(
                  icon: const Icon(Icons.videocam),
                  tooltip: "ส่งวิดีโอ",
                  onPressed: sendVideo,
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: "พิมพ์ข้อความ...",
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: () => sendMessage(text: _messageController.text),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ✅ Widget สำหรับเล่นวิดีโอในแชท
// ✅ Widget สำหรับเล่นวิดีโอในแชท
class ChatVideoPlayer extends StatefulWidget {
  final String videoUrl;
  const ChatVideoPlayer({super.key, required this.videoUrl});

  @override
  State<ChatVideoPlayer> createState() => _ChatVideoPlayerState();
}

class _ChatVideoPlayerState extends State<ChatVideoPlayer> {
  late VideoPlayerController _videoController;
  ChewieController? _chewieController;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    _videoController = VideoPlayerController.network(widget.videoUrl);
    await _videoController.initialize();

    _chewieController = ChewieController(
      videoPlayerController: _videoController,
      autoPlay: false,
      looping: false,
      aspectRatio: _videoController.value.aspectRatio,
    );

    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _videoController.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_chewieController == null) {
      return const SizedBox(
          height: 160, child: Center(child: CircularProgressIndicator()));
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 250,  // ✅ ขนาดพอดี ไม่กินซ้ายเยอะเกินไป
        height: 160, // ✅ ลดความสูงลงให้สมดุล
        child: Chewie(controller: _chewieController!),
      ),
    );
  }
}

