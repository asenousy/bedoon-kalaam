import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Displays the same policy document that is published for the store listings.
class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  late final Future<String> _policy = rootBundle.loadString(
    'docs/privacy-policy.md',
  );

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('سياسة الخصوصية'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'العربية'),
              Tab(text: 'English'),
            ],
          ),
        ),
        body: FutureBuilder<String>(
          future: _policy,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('تعذر تحميل سياسة الخصوصية.'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            var policy = snapshot.data!;
            if (policy.startsWith('---\n')) {
              final end = policy.indexOf('\n---\n', 4);
              if (end >= 0) policy = policy.substring(end + 5).trimLeft();
            }
            final sections = policy.split('\n---\n');
            final arabic = sections.first;
            final english = sections.length > 1
                ? sections.last
                : sections.first;
            return TabBarView(
              children: [
                _PolicyText(text: arabic, direction: TextDirection.rtl),
                _PolicyText(text: english, direction: TextDirection.ltr),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PolicyText extends StatelessWidget {
  const _PolicyText({required this.text, required this.direction});

  final String text;
  final TextDirection direction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final blocks = <Widget>[];
    for (final rawLine in text.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      TextStyle? style;
      if (line.startsWith('# ')) {
        style = theme.headlineSmall;
      } else if (line.startsWith('## ')) {
        style = theme.titleMedium;
      } else if (line == '---') {
        continue;
      } else {
        style = theme.bodyMedium;
      }

      final content = line.replaceFirst(RegExp(r'^#{1,2} '), '');
      blocks.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(
            _plainLinks(content),
            textDirection: direction,
            textAlign: TextAlign.start,
            style: style,
          ),
        ),
      );
    }

    return Directionality(
      textDirection: direction,
      child: SelectionArea(
        child: ListView(padding: const EdgeInsets.all(20), children: blocks),
      ),
    );
  }

  String _plainLinks(String text) =>
      text.replaceAllMapped(RegExp(r'\[([^\]]+)\]\(([^)]+)\)'), (match) {
        final label = match.group(1)!;
        final target = match.group(2)!;
        return target.startsWith('mailto:') ? label : '$label ($target)';
      });
}
