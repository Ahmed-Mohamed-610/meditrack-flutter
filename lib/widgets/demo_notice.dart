import 'package:flutter/material.dart';

/// Repeated context on screens where personal information might be entered.
class DemoNotice extends StatelessWidget {
  const DemoNotice(
      {super.key,
      this.message =
          'Fictional session data only. Do not enter personal or medical information.'});
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        child: Card(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.science_outlined),
                const SizedBox(width: 10),
                Expanded(child: Text(message)),
              ],
            ),
          ),
        ),
      );
}
