import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/medicine.dart';
import '../models/appointment.dart';
import '../services/auth_service.dart';
import '../services/care_repository.dart';
import '../services/demo_care_repository.dart';
import 'medicines_screen.dart';
import 'medicine_search_screen.dart';
import 'appointments_screen.dart';
import 'records_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.demoMode = false});
  final bool demoMode;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  CareRepository? _repository;
  late Stream<List<Medicine>> _medicines;
  late Stream<List<Appointment>> _appointments;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repository = context.watch<CareRepository>();
    if (identical(_repository, repository)) return;
    _repository = repository;
    _medicines = repository.watchMedicines();
    _appointments = repository.watchAppointments();
  }

  void _go(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Future<void> _resetDemo() async {
    final repository = _repository;
    if (repository is! DemoCareRepository) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset fictional demo?'),
        content: const Text(
            'This clears edits made in this demo session and restores the original fictional examples. Nothing is saved or uploaded.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Reset demo')),
        ],
      ),
    );
    if (confirmed == true && mounted && identical(repository, _repository)) {
      repository.resetFictionalSession();
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fictional demo restored.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = DateUtils.dateOnly(DateTime.now());
    final email = widget.demoMode
        ? 'Fictional demo data'
        : FirebaseAuth.instance.currentUser?.email ?? 'Signed in';
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.health_and_safety_rounded, color: Color(0xFF176B63)),
            SizedBox(width: 8),
            Text('MediTrack', style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          if (widget.demoMode)
            IconButton(
                tooltip: 'Reset fictional demo',
                onPressed: _resetDemo,
                icon: const Icon(Icons.restart_alt_rounded)),
          if (!widget.demoMode)
            IconButton(
              tooltip: 'Sign out',
              onPressed: () async {
                try {
                  await AuthService().signOut();
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Could not sign out. Try again.'),
                      ),
                    );
                  }
                }
              },
              icon: const Icon(Icons.logout_rounded),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                if (widget.demoMode) const _DemoBanner(),
                Text(
                  DateFormat.yMMMMEEEEd().format(today).toUpperCase(),
                  style: theme.textTheme.labelMedium?.copyWith(
                    letterSpacing: 1.2,
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your care dashboard',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF153A35),
                  ),
                ),
                Text(
                  email,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF516C66),
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0F504B), Color(0xFF267D70)],
                    ),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Care, in one place.',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Organize medicines, appointments and documents at your own pace.',
                              style: TextStyle(
                                color: Color(0xFFE0F4EF),
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 16),
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Color(0xFF347F74),
                        child: Icon(
                          Icons.favorite_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Overview',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final tiles = [
                      StreamBuilder<List<Medicine>>(
                        stream: _medicines,
                        builder: (_, s) => _SummaryTile(
                          icon: Icons.medication_outlined,
                          title: 'Active medicines',
                          value: _summaryValue(
                            s,
                            (items) => items.where((m) => m.active).length,
                          ),
                          color: const Color(0xFF176B63),
                        ),
                      ),
                      StreamBuilder<List<Appointment>>(
                        stream: _appointments,
                        builder: (_, s) => _SummaryTile(
                          icon: Icons.calendar_month_outlined,
                          title: 'Upcoming visits',
                          value: _summaryValue(
                            s,
                            (items) => items
                                .where(
                                  (a) => !DateUtils.dateOnly(a.date)
                                      .isBefore(today),
                                )
                                .length,
                          ),
                          color: const Color(0xFF6559A0),
                        ),
                      ),
                    ];
                    return constraints.maxWidth >= 500
                        ? Row(
                            children: [
                              Expanded(child: tiles[0]),
                              const SizedBox(width: 12),
                              Expanded(child: tiles[1]),
                            ],
                          )
                        : Column(
                            children: [
                              tiles[0],
                              const SizedBox(height: 12),
                              tiles[1],
                            ],
                          );
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  'Your health toolkit',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final columns = width >= 900
                        ? 4
                        : width >= 510
                            ? 2
                            : 1;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _ActionCard(
                          width: (width - (columns - 1) * 12) / columns,
                          icon: Icons.medication_rounded,
                          title: 'My medicines',
                          detail: 'Saved medicines and schedule',
                          onTap: () =>
                              _go(MedicinesScreen(demoMode: widget.demoMode)),
                        ),
                        _ActionCard(
                          width: (width - (columns - 1) * 12) / columns,
                          icon: Icons.search_rounded,
                          title: 'Drug label finder',
                          detail: widget.demoMode
                              ? 'Fictional lookup'
                              : 'External US FDA label database',
                          onTap: () => _go(
                            MedicineSearchScreen(demoMode: widget.demoMode),
                          ),
                        ),
                        _ActionCard(
                          width: (width - (columns - 1) * 12) / columns,
                          icon: Icons.event_available_rounded,
                          title: 'Appointments',
                          detail: 'Manage visits',
                          onTap: () => _go(
                              AppointmentsScreen(demoMode: widget.demoMode)),
                        ),
                        _ActionCard(
                          width: (width - (columns - 1) * 12) / columns,
                          icon: Icons.folder_open_rounded,
                          title: 'Medical records',
                          detail: widget.demoMode
                              ? 'Private feature preview'
                              : 'Store your documents',
                          onTap: () => _go(
                            widget.demoMode
                                ? const DemoRecordsScreen()
                                : const RecordsScreen(),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, color: Color(0xFF176B63)),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'MediTrack helps organize your care. It does not replace a clinician or pharmacist. Follow your own healthcare instructions.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _summaryValue<T>(
    AsyncSnapshot<List<T>> snapshot,
    int Function(List<T>) count,
  ) {
    if (snapshot.hasError || !snapshot.hasData) return '—';
    return '${count(snapshot.data!)}';
  }
}

class _DemoBanner extends StatelessWidget {
  const _DemoBanner();
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFE3F0ED),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          children: [
            Icon(Icons.science_outlined, color: Color(0xFF176B63)),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'DEMO MODE · Fictional session data only. No Firebase or real reminders.',
              ),
            ),
          ],
        ),
      );
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });
  final IconData icon;
  final String title, value;
  final Color color;
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: .1),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                value,
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w800, color: color),
              ),
            ],
          ),
        ),
      );
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.width,
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });
  final double width;
  final IconData icon;
  final String title, detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        child: Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: const Color(0xFFE8F3F0),
                    child: Icon(icon, color: const Color(0xFF176B63)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(detail,
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ),
        ),
      );
}

/// Demo deliberately cannot access or upload private medical files.
class DemoRecordsScreen extends StatelessWidget {
  const DemoRecordsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Medical records')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.folder_shared_outlined, size: 52),
                SizedBox(height: 14),
                Text(
                  'Private file storage is disabled in Demo Mode.',
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 8),
                Text(
                  'Use a configured Firebase project to test actual upload and retrieval. Do not use medical files for portfolio demonstrations.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
}
