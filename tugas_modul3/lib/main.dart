import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:video_player/video_player.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MediaJournalApp());
}

class MediaJournalApp extends StatelessWidget {
  const MediaJournalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Media Journal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0; // untuk navigasi bawah
  final ImagePicker _picker = ImagePicker();
  File? _pickedImage;
  late VideoPlayerController _videoController;
  Future<void>? _videoInit;

  final TextEditingController _notesController = TextEditingController();
  String _loadedText = '';

  // --- Penyimpanan data (File I/O) ---
  Future<File> _notesFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, 'notes.txt'));
  }

  Future<void> _saveNotes() async {
    final file = await _notesFile();
    await file.writeAsString(_notesController.text);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Catatan tersimpan di file notes.txt')),
    );
  }

  Future<void> _loadNotes() async {
    final file = await _notesFile();
    if (await file.exists()) {
      final text = await file.readAsString();
      setState(() => _loadedText = text);
    } else {
      setState(() => _loadedText = '');
    }
  }

  List<String> get _lines => _loadedText.isEmpty
      ? []
      : _loadedText.split('\n').where((e) => e.trim().isNotEmpty).toList();

  @override
  void initState() {
    super.initState();
    _videoController = VideoPlayerController.network(
      'https://flutter.github.io/assets-for-apidocs/assets/videos/bee.mp4',
    );
    _videoInit = _videoController.initialize().then((_) {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _videoController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // --- Fitur Kamera ---
  Future<void> _pickFromGallery() async {
    final XFile? x = await _picker.pickImage(source: ImageSource.gallery);
    if (x != null) setState(() => _pickedImage = File(x.path));
  }

  Future<void> _pickFromCamera() async {
    final XFile? x = await _picker.pickImage(source: ImageSource.camera);
    if (x != null) setState(() => _pickedImage = File(x.path));
  }

  // --- Konten Halaman Berdasarkan Menu ---
  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return _notesView();
      case 1:
        return _cameraView();
      case 2:
        return _videoView();
      default:
        return const Center(child: Text('Halaman tidak ditemukan'));
    }
  }

  // --- Tampilan Catatan ---
  Widget _notesView() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Catatan Harian",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _notesController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Tulis catatan...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: _saveNotes,
                icon: const Icon(Icons.save),
                label: const Text('Simpan'),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: _loadNotes,
                icon: const Icon(Icons.refresh),
                label: const Text('Muat'),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Expanded(
            child: _lines.isEmpty
                ? const Center(child: Text('Belum ada catatan tersimpan.'))
                : ListView.builder(
                    itemCount: _lines.length,
                    itemBuilder: (ctx, i) => ListTile(
                      leading: const Icon(Icons.note),
                      title: Text(_lines[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // --- Tampilan Kamera ---
  Widget _cameraView() {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: _pickedImage == null
                  ? const Text(
                      'Belum ada gambar.\nAmbil dari kamera atau galeri.',
                      key: ValueKey('empty'),
                      textAlign: TextAlign.center,
                    )
                  : Image.file(
                      _pickedImage!,
                      key: ValueKey(_pickedImage!.path),
                      width: 260,
                      fit: BoxFit.cover,
                    ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: _pickFromCamera,
              icon: const Icon(Icons.camera_alt),
              label: const Text('Kamera'),
            ),
            const SizedBox(width: 10),
            OutlinedButton.icon(
              onPressed: _pickFromGallery,
              icon: const Icon(Icons.photo),
              label: const Text('Galeri'),
            ),
          ],
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  // --- Tampilan Video ---
  Widget _videoView() {
    return Column(
      children: [
        FutureBuilder(
          future: _videoInit,
          builder: (ctx, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              );
            }
            return AspectRatio(
              aspectRatio: _videoController.value.aspectRatio,
              child: VideoPlayer(_videoController),
            );
          },
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: () {
            if (_videoController.value.isPlaying) {
              _videoController.pause();
            } else {
              _videoController.play();
            }
            setState(() {});
          },
          icon: Icon(
            _videoController.value.isPlaying ? Icons.pause : Icons.play_arrow,
          ),
          label: Text(_videoController.value.isPlaying ? 'Pause' : 'Play'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Media Journal App'), centerTitle: true),
      body: _buildPage(_selectedIndex),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.indigo,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.note_alt), label: 'Catatan'),
          BottomNavigationBarItem(
            icon: Icon(Icons.camera_alt),
            label: 'Kamera',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.video_collection),
            label: 'Video',
          ),
        ],
      ),
    );
  }
}
