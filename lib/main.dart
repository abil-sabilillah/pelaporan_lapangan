import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

// ==========================================================================
// 1. DATABASE HELPER (Penyimpanan Persisten SQLite)
// ==========================================================================
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('laporan_lapangan.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE laporan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        judul TEXT NOT NULL,
        deskripsi TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        fotoPath TEXT NOT NULL
      )
    ''');
  }

  Future<int> insertLaporan(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('laporan', row);
  }

  Future<List<Map<String, dynamic>>> fetchAllLaporan() async {
    final db = await instance.database;
    return await db.query('laporan', orderBy: 'id DESC');
  }
}

// ==========================================================================
// 2. MAIN ENTRANCE
// ==========================================================================
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    // Mengaktifkan SQLite virtual di memori browser
    databaseFactory = databaseFactoryFfiWeb;
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pelaporan Lapangan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const FormLaporanPage(),
    );
  }
}

// ==========================================================================
// 3. HALAMAN UTAMA: INPUT FORM & SENSOR
// ==========================================================================
class FormLaporanPage extends StatefulWidget {
  const FormLaporanPage({Key? key}) : super(key: key);

  @override
  State<FormLaporanPage> createState() => _FormLaporanPageState();
}

class _FormLaporanPageState extends State<FormLaporanPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _judulController = TextEditingController();
  final TextEditingController _deskripsiController = TextEditingController();

  String? _fotoPath;
  double? _latitude;
  double? _longitude;
  bool _isLoadingSensor = false;

  // List Lokal penjamin data langsung tersinkronisasi instan di Web Browser
  final List<Map<String, dynamic>> _lokalRiwayat = [];

  Future<void> _ambilFotoDanGPS() async {
    setState(() {
      _isLoadingSensor = true;
    });

    try {
      if (kIsWeb) {
        // Simulasi otomatis data tiruan agar tidak macet di Brave Browser Mac
        await Future.delayed(const Duration(milliseconds: 600));
        setState(() {
          _fotoPath = "2c2f89e4-9f2e-46b1-94fd-d36bd3cd9d0c";
          _latitude = -7.8040743681319364;
          _longitude = 110.38933713623813;
        });
      } else {
        // Mode HP Nyata (Android / iOS)
        final ImagePicker picker = ImagePicker();
        final XFile? photo = await picker.pickImage(source: ImageSource.camera);
        
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        Position position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high);

        if (photo != null) {
          setState(() {
            _fotoPath = photo.name;
            _latitude = position.latitude;
            _longitude = position.longitude;
          });
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menarik data sensor: $e')),
      );
    } finally {
      setState(() {
        _isLoadingSensor = false;
      });
    }
  }

  void _submitLaporan() async {
    // Validasi Form: Menguji kolom teks tidak boleh kosong
    if (!_formKey.currentState!.validate()) return;

    if (_fotoPath == null || _latitude == null || _longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Peringatan: Silakan ambil Bukti Foto & GPS terlebih dahulu!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    Map<String, dynamic> dataLaporan = {
      'judul': _judulController.text,
      'deskripsi': _deskripsiController.text,
      'latitude': _latitude,
      'longitude': _longitude,
      'fotoPath': _fotoPath,
    };

    // 1. Simpan ke database persisten SQLite lokal
    await DatabaseHelper.instance.insertLaporan(dataLaporan);

    // 2. Amankan data ke list sinkronisasi SEBELUM form dihapus
    setState(() {
      _lokalRiwayat.insert(0, dataLaporan); // Taruh di baris paling atas
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Sukses: Laporan Berhasil Disimpan ke SQLite!'),
        backgroundColor: Colors.green,
      ),
    );

    // 3. Bersihkan sisa teks inputan di layar
    _judulController.clear();
    _deskripsiController.clear();
    setState(() {
      _fotoPath = null;
      _latitude = null;
      _longitude = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Input Laporan Lapangan'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.history, size: 28),
            onPressed: () {
              // Navigasi dengan membawa data utuh ke halaman riwayat
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => RiwayatPage(daftarLaporan: _lokalRiwayat),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _judulController,
                decoration: const InputDecoration(labelText: 'Judul Laporan', border: OutlineInputBorder()),
                validator: (value) => value == null || value.isEmpty ? 'Judul laporan tidak boleh kosong!' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _deskripsiController,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Deskripsi Kejadian', border: OutlineInputBorder()),
                validator: (value) => value == null || value.isEmpty ? 'Deskripsi kejadian tidak boleh kosong!' : null,
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Column(
                  children: [
                    _fotoPath != null
                        ? Text('Foto: $_fotoPath', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))
                        : const Text('Belum ada foto bukti', style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 6),
                    _latitude != null
                        ? Text('Koordinat: $_latitude, $_longitude', style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold), textAlign: TextAlign.center)
                        : const Text('Koordinat: Belum ditarik', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 45,
                child: ElevatedButton.icon(
                  onPressed: _isLoadingSensor ? null : _ambilFotoDanGPS,
                  icon: _isLoadingSensor 
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) 
                      : const Icon(Icons.camera_alt),
                  label: const Text('AMBIL FOTO & KOORDINAT GPS'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _submitLaporan,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                  child: const Text('SUBMIT LAPORAN', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================================================
// 4. HALAMAN KEDUA: ANTARMUKA RIWAYAT (ListView.builder)
// ==========================================================================
class RiwayatPage extends StatelessWidget {
  final List<Map<String, dynamic>> daftarLaporan;

  const RiwayatPage({Key? key, required this.daftarLaporan}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Laporan Lapangan'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: daftarLaporan.isEmpty
          ? const Center(
              child: Text(
                'Belum ada riwayat laporan yang tersimpan.',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: daftarLaporan.length,
              itemBuilder: (context, index) {
                final item = daftarLaporan[index];
                return Card(
                  elevation: 3,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: ListTile(
                    leading: const Icon(Icons.assignment, color: Colors.blue, size: 40),
                    title: Text(
                      item['judul'].toString().toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text('Deskripsi: ${item['deskripsi']}'),
                        const SizedBox(height: 4),
                        Text(
                          'GPS: ${item['latitude']}, ${item['longitude']}',
                          style: const TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'File Path: ${item['fotoPath']}',
                          style: const TextStyle(color: Colors.grey, fontSize: 11, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}