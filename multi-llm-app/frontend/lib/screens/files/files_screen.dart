import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../../providers/chat_provider.dart';
import '../../services/api_service.dart';

class FilesScreen extends StatefulWidget {
  const FilesScreen({super.key});
  @override
  State<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends State<FilesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<ChatProvider>().loadFiles());
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    return Column(children: [
      AppBar(
        title: const Text('Files'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(icon: const Icon(Icons.upload_file), onPressed: _upload, tooltip: 'Upload'),
          IconButton(icon: const Icon(Icons.image), onPressed: _uploadImage, tooltip: 'Upload Image'),
        ],
      ),
      Expanded(
        child: chat.files.isEmpty
            ? Center(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.folder_open, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('No files uploaded yet', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.upload),
                    label: const Text('Upload File'),
                    onPressed: _upload,
                  ),
                ]),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: chat.files.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (ctx, i) {
                  final f = chat.files[i];
                  return ListTile(
                    leading: Icon(_iconForType(f['file_type'] ?? ''), color: _colorForType(f['file_type'] ?? '')),
                    title: Text(f['original_name'] ?? 'File', maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text('${_formatSize(f['file_size'] ?? 0)} · ${f['file_type']}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => chat.deleteFile(f['id']),
                    ),
                  );
                },
              ),
      ),
    ]);
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'pdf': return Icons.picture_as_pdf;
      case 'image': return Icons.image;
      default: return Icons.description;
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'pdf': return Colors.red;
      case 'image': return Colors.blue;
      default: return Colors.green;
    }
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _upload() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf', 'txt']);
    if (result?.files.single.path != null) {
      _doUpload(File(result!.files.single.path!));
    }
  }

  void _uploadImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result?.files.single.path != null) {
      _doUpload(File(result!.files.single.path!));
    }
  }

  void _doUpload(File file) async {
    try {
      await ApiService.uploadFile(file);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('File uploaded!')));
        context.read<ChatProvider>().loadFiles();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }
}
