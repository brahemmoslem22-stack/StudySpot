import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';

import '../../api/api.dart';
import '../../config.dart';
import '../../models/models.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../friends/student_sheet.dart';

/// A chat (group or friend). New messages arrive by asking the server every few seconds.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.conversationId,
    required this.title,
  });
  final String conversationId;
  final String title;
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatMessage> _messages = [];
  Timer? _timer;
  bool _loading = true;
  bool _sending = false;
  String? _error;

  String get _path => '/chat/${widget.conversationId}/messages';

  @override
  void initState() {
    super.initState();
    _loadFirst();
    // Ask for new messages regularly while this screen is open
    _timer = Timer.periodic(chatRefreshEvery, (_) => _loadNew());
  }

  @override
  void dispose() {
    _timer?.cancel(); // stop asking when the screen closes
    super.dispose();
  }

  Future<void> _loadFirst() async {
    try {
      final res = await api.get(_path);
      _messages.addAll(
        (res['messages'] as List).map((m) => ChatMessage.fromJson(m)),
      );
      _error = null;
    } on ApiException catch (e) {
      _error = e.message;
    }
    if (!mounted) return;
    setState(() => _loading = false);
    _scrollToEnd();
  }

  Future<void> _loadNew() async {
    if (_loading || !mounted) return;
    try {
      final after = _messages.isEmpty ? null : _messages.last.createdAtRaw;
      final res = await api.get(_path, query: {'after': after});
      final fresh = (res['messages'] as List)
          .map((m) => ChatMessage.fromJson(m))
          .where((m) => !_messages.any((x) => x.id == m.id))
          .toList();
      if (fresh.isNotEmpty && mounted) {
        setState(() => _messages.addAll(fresh));
        _scrollToEnd();
      }
    } catch (_) {
      // No connection for a moment: we simply try again at the next tick.
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send({File? file}) async {
    final text = _text.text.trim();
    if (text.isEmpty && file == null) return;
    setState(() => _sending = true);
    try {
      final res = await api.upload(_path, fields: {'text': text}, file: file);
      final msg = ChatMessage.fromJson(res['message']);
      _text.clear();
      if (!_messages.any((m) => m.id == msg.id)) {
        setState(() => _messages.add(msg));
      }
      _scrollToEnd();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _attach() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(c, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_outlined),
              title: const Text('Photo from gallery'),
              onTap: () => Navigator.pop(c, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.attach_file),
              title: const Text('File (PDF, Word...)'),
              onTap: () => Navigator.pop(c, 'file'),
            ),
          ],
        ),
      ),
    );
    File? file;
    if (choice == 'camera' || choice == 'gallery') {
      final img = await ImagePicker().pickImage(
        source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 2000,
      );
      if (img != null) file = File(img.path);
    } else if (choice == 'file') {
      final picked = await FilePicker.pickFile();
      final path = picked?.path;
      if (path != null) file = File(path);
    }
    if (file != null) await _send(file: file);
  }

  Future<void> _openFile(ChatMessage m) async {
    try {
      final file = await api.download(
        '/chat/messages/${m.id}/attachment',
        m.attachment!.name,
      );
      await OpenFilex.open(file.path);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = session.user!.id;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TitleBar(widget.title),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? EmptyState(
                      icon: Icons.cloud_off,
                      title: 'Could not open the chat',
                      message: _error,
                    )
                  : _messages.isEmpty
                  ? const EmptyState(
                      icon: Icons.waving_hand_outlined,
                      title: 'No messages yet',
                      message: 'Say hello!',
                    )
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      itemCount: _messages.length,
                      itemBuilder: (_, i) {
                        final m = _messages[i];
                        final mine = m.senderId == me;
                        final showName =
                            !mine &&
                            (i == 0 || _messages[i - 1].senderId != m.senderId);
                        return _Bubble(
                          message: m,
                          mine: mine,
                          showName: showName,
                          onOpenFile: () => _openFile(m),
                          onTapName: () => showStudentSheet(
                            context,
                            userId: m.senderId,
                            name: m.senderName,
                          ),
                        );
                      },
                    ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _sending ? null : _attach,
                    icon: const Icon(
                      Icons.add_circle_outline,
                      color: AppColors.blue,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _text,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Message',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.blue,
                    ),
                    onPressed: _sending ? null : () => _send(),
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send, color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.mine,
    required this.showName,
    required this.onOpenFile,
    required this.onTapName,
  });
  final ChatMessage message;
  final bool mine;
  final bool showName;
  final VoidCallback onOpenFile;
  final VoidCallback onTapName; // opens the sender's profile (add friend)

  @override
  Widget build(BuildContext context) {
    final a = message.attachment;
    final time =
        '${message.createdAt.hour.toString().padLeft(2, '0')}:${message.createdAt.minute.toString().padLeft(2, '0')}';
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: EdgeInsets.only(top: showName ? 10 : 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: mine ? AppColors.blue : AppColors.white,
          border: mine ? null : Border.all(color: AppColors.border),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showName)
              GestureDetector(
                onTap: onTapName,
                child: Text(
                  message.senderName,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color:
                        AppColors.forName(message.senderName) == AppColors.sun
                        ? AppColors.sunDark
                        : AppColors.forName(message.senderName),
                    fontSize: 13,
                  ),
                ),
              ),
            if (a != null && a.kind == 'IMAGE')
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                child: GestureDetector(
                  onTap: onOpenFile,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      api
                          .uri('/chat/messages/${message.id}/attachment')
                          .toString(),
                      headers: api.authHeaders,
                      height: 200,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(
                        height: 80,
                        child: Center(child: Icon(Icons.broken_image)),
                      ),
                    ),
                  ),
                ),
              ),
            if (a != null && a.kind == 'FILE')
              InkWell(
                onTap: onOpenFile,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.insert_drive_file_outlined,
                        color: mine ? Colors.white : AppColors.blue,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '${a.name} · ${fileSize(a.size)}',
                          style: TextStyle(
                            color: mine ? Colors.white : AppColors.ink,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (message.text.isNotEmpty)
              Text(
                message.text,
                style: TextStyle(
                  color: mine ? Colors.white : AppColors.ink,
                  fontSize: 15,
                ),
              ),
            const SizedBox(height: 2),
            Text(
              time,
              style: TextStyle(
                color: mine ? Colors.white70 : AppColors.muted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
