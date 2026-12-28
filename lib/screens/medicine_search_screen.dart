import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/drug_result.dart';
import '../providers/medi_provider.dart';
import '../services/medicine_api_service.dart';

class MedicineSearchScreen extends StatelessWidget {
  const MedicineSearchScreen({super.key, this.demoMode = false});
  final bool demoMode;
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (_) => MediProvider(
          api: demoMode ? const DemoMedicineApiService() : MedicineApiService(),
        ),
        child: _SearchView(demoMode: demoMode),
      );
}

class _SearchView extends StatefulWidget {
  const _SearchView({required this.demoMode});
  final bool demoMode;
  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  final _query = TextEditingController();

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<MediProvider>().searchMedicines(_query.text);
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MediProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Drug label finder')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline,
                              color: Color(0xFF176B63),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                widget.demoMode
                                    ? 'Fictional examples only. This demonstration never sends a query online.'
                                    : 'Search the public US FDA drug-label database, not your personal medicine list. Use My medicines to find saved items. Only enter a brand or generic name; avoid personal details.',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _query,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        labelText: widget.demoMode
                            ? 'Try “demo”'
                            : 'Brand or generic name',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _query.clear();
                            context.read<MediProvider>().searchMedicines('');
                          },
                        ),
                      ),
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      icon: const Icon(Icons.search_rounded),
                      label: Text(
                        provider.isSearching ? 'Searching…' : 'Search labels',
                      ),
                      onPressed: provider.isSearching ? null : _submit,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Builder(
                  builder: (context) {
                    if (provider.isSearching) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (provider.searchError != null) {
                      return _SearchState(
                        icon: Icons.cloud_off_outlined,
                        title: 'Search unavailable',
                        message: provider.searchError!,
                        action: TextButton.icon(
                          onPressed: _submit,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      );
                    }
                    if (provider.results.isEmpty) {
                      return _SearchState(
                        icon: provider.hasSearched
                            ? Icons.search_off
                            : Icons.medication_outlined,
                        title: provider.hasSearched
                            ? 'No matching labels'
                            : 'Search for a drug label',
                        message: provider.hasSearched
                            ? 'Try a different spelling or shorter name.'
                            : 'Use a brand or generic name to view label information. Your saved medicines are in My medicines.',
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      itemCount: provider.results.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) =>
                          _DrugCard(drug: provider.results[index]),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchState extends StatelessWidget {
  const _SearchState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });
  final IconData icon;
  final String title, message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: const Color(0xFF176B63), size: 50),
              const SizedBox(height: 12),
              Text(
                title,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              if (action != null) action!,
            ],
          ),
        ),
      );
}

class _DrugCard extends StatelessWidget {
  const _DrugCard({required this.drug});
  final DrugResult drug;

  @override
  Widget build(BuildContext context) => Card(
        child: ExpansionTile(
          leading: const CircleAvatar(child: Icon(Icons.medication_outlined)),
          title: Text(
            drug.brandName,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text('Generic: ${drug.genericName}'),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          children: [
            _InfoLine(title: 'Manufacturer', value: drug.manufacturer),
            _InfoLine(title: 'Purpose / use', value: drug.purpose),
            _InfoLine(title: 'Warnings', value: drug.warnings),
            const SizedBox(height: 12),
            const Text(
              'Label information is not a personal medical recommendation. Ask a clinician or pharmacist about decisions concerning your care.',
              style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
            ),
          ],
        ),
      );
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.title, required this.value});
  final String title, value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            // Do not silently truncate label warnings.
            SelectableText(value),
          ],
        ),
      );
}
