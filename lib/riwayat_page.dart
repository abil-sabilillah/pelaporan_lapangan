import 'package:flutter/material.dart';

class RiwayatPage extends StatelessWidget {
  // Menerima data kiriman langsung dari halaman utama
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
          ? const Center(child: Text('Belum ada riwayat laporan yang tersimpan.'))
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
                    title: Text(item['judul'].toString().toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text('Deskripsi: ${item['deskripsi']}'),
                        const SizedBox(height: 2),
                        Text('GPS: ${item['latitude']}, ${item['longitude']}', style: const TextStyle(color: Colors.green, fontSize: 12)),
                        Text('File Foto: ${item['fotoPath']}', style: const TextStyle(color: Colors.grey, fontSize: 11, overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}