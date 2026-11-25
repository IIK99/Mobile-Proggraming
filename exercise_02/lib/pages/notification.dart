import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../repositories/notifikasi_repository_impl.dart';
import '../viewmodels/notifikasi_viewmodel.dart';

// Pembungkus memasang Provider untuk halaman ini
class NotificationPage extends StatelessWidget {
  const NotificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => NotifikasiViewModel(NotifikasiRepositoryImpl()),
      child: const _NotificationView(),
    );
  }
}

class _NotificationView extends StatelessWidget {
  const _NotificationView();

  Future<void> _salinToken(BuildContext context, String token) async {
    await Clipboard.setData(ClipboardData(text: token));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Token disalin')));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NotifikasiViewModel>();
    final token = vm.token;
    final pesanMasuk = vm.pesanMasuk;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Notifikasi (FCM)',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Icon(
                token != null
                    ? Icons.notifications_active
                    : Icons.notifications_off_outlined,
                size: 70,
                color: token != null ? Colors.green : Colors.grey,
              ),
              const SizedBox(height: 16),
              Text(vm.status, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: vm.isLoading ? null : vm.aktifkan,
                  icon: const Icon(Icons.notifications),
                  label: Text(
                    vm.isLoading ? 'Memproses...' : 'Aktifkan Notifikasi',
                  ),
                ),
              ),
              // Token (muncul setelah notifikasi diaktifkan)
              if (token != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'FCM Token',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          token,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => _salinToken(context, token),
                            icon: const Icon(Icons.copy, size: 18),
                            label: const Text('Salin token'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              // Pesan yang diterima saat aplikasi terbuka
              if (pesanMasuk.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Pesan Masuk',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 6),
                ...pesanMasuk
                    .take(10)
                    .map(
                      (p) => Card(
                        child: ListTile(
                          dense: true,
                          leading: const Icon(Icons.mail_outline),
                          title: Text(p.ringkas),
                        ),
                      ),
                    ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
