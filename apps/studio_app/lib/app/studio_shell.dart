/// Modular adaptive shell hosting registered studio feature modules.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/designer/designer_screen.dart';
import '../features/print_center/print_center_screen.dart';
import '../features/print_history/print_history_screen.dart';
import '../features/printers/printers_screen.dart';
import '../features/products/products_screen.dart';
import '../features/templates/templates_screen.dart';
import 'providers.dart';

/// Descriptor for a modular UI feature registered into the Studio Shell (OCP).
class StudioModuleTab {
  const StudioModuleTab({
    required this.id,
    required this.label,
    required this.icon,
    required this.builder,
  });

  final String id;
  final String label;
  final IconData icon;
  final Widget Function(VoidCallback navigateToDesigner) builder;
}

class StudioShell extends ConsumerStatefulWidget {
  const StudioShell({super.key});

  @override
  ConsumerState<StudioShell> createState() => _StudioShellState();
}

class _StudioShellState extends ConsumerState<StudioShell> {
  int _selectedIndex = 0;

  late final List<StudioModuleTab> _modules = [
    StudioModuleTab(
      id: 'designer',
      label: 'Tasarım',
      icon: Icons.design_services_outlined,
      builder: (_) => const DesignerScreen(),
    ),
    StudioModuleTab(
      id: 'templates',
      label: 'Şablonlar',
      icon: Icons.foundation_outlined,
      builder: (goDesigner) => TemplatesScreen(
        onOpenDesigner: goDesigner,
        onOpenProducts: _goToProducts,
      ),
    ),
    StudioModuleTab(
      id: 'products',
      label: 'Ürünler',
      icon: Icons.inventory_2_outlined,
      builder: (goDesigner) => ProductsScreen(onOpenDesigner: goDesigner),
    ),
    StudioModuleTab(
      id: 'print_center',
      label: 'Yazdır',
      icon: Icons.print_outlined,
      builder: (_) => const PrintCenterScreen(),
    ),
    StudioModuleTab(
      id: 'printers',
      label: 'Yazıcılar',
      icon: Icons.router_outlined,
      builder: (_) => const PrintersScreen(),
    ),
    StudioModuleTab(
      id: 'history',
      label: 'Geçmiş',
      icon: Icons.history,
      builder: (_) => const PrintHistoryScreen(),
    ),
  ];

  void _goToDesigner() => setState(() => _selectedIndex = 0);
  void _goToProducts() => setState(() => _selectedIndex = 2);

  @override
  Widget build(BuildContext context) {
    final connected = ref.watch(serverConnectedProvider);
    final serverUrl = ref.watch(serverUrlProvider);
    final isCompact = MediaQuery.sizeOf(context).width < 800;
    final activeBody = _modules[_selectedIndex].builder(_goToDesigner);

    if (isCompact) {
      return Scaffold(
        body: SafeArea(child: activeBody),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (i) => setState(() => _selectedIndex = i),
          destinations: [
            for (final m in _modules)
              NavigationDestination(icon: Icon(m.icon), label: m.label),
          ],
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _selectedIndex,
            labelType: NavigationRailLabelType.all,
            onDestinationSelected: (i) => setState(() => _selectedIndex = i),
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Tooltip(
                message: 'MTA-Label Studio',
                child: CircleAvatar(
                  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                  child: const Icon(Icons.label_important_outline),
                ),
              ),
            ),
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: IconButton(
                    tooltip: connected
                        ? 'Sunucu Bağlı: $serverUrl'
                        : 'Sunucu Çevrimdışı ($serverUrl) — Ayarlamak için tıkla',
                    icon: Icon(
                      connected ? Icons.cloud_done : Icons.cloud_off,
                      color: connected ? Colors.green : Colors.orange,
                    ),
                    onPressed: () => _showServerUrlDialog(context, serverUrl),
                  ),
                ),
              ),
            ),
            destinations: [
              for (final m in _modules)
                NavigationRailDestination(
                  icon: Icon(m.icon),
                  label: Text(m.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: activeBody),
        ],
      ),
    );
  }

  Future<void> _showServerUrlDialog(
    BuildContext context,
    String currentUrl,
  ) async {
    final ctrl = TextEditingController(text: currentUrl);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Merkezi Self-Hosted Sunucu Adresi'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Sunucu URL (ör. http://192.168.1.50:8080)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Bağlan'),
          ),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      ref.read(serverUrlProvider.notifier).state = ctrl.text.trim();
      await ref.read(workspaceProvider.notifier).refreshAll();
    }
  }
}
