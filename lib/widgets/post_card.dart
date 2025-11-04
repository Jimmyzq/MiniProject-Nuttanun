import 'package:flutter/material.dart';

class PostCard extends StatefulWidget {
  final String user;
  final String content;

  const PostCard({super.key, required this.user, required this.content});

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool liked = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person)),
        title: Text("${widget.user} โพสต์"),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.content),
            const SizedBox(height: 6),
            Row(
              children: [
                IconButton(
                  icon: Icon(
                    liked ? Icons.favorite : Icons.favorite_border,
                    color: liked ? Colors.red : Colors.grey,
                  ),
                  onPressed: () => setState(() => liked = !liked),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
