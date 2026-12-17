import 'package:material_ui/material_ui.dart';

class TestTool {
  const TestTool({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
}

class TestToolsScreen extends StatelessWidget {
  const TestToolsScreen({required this.tools, super.key});

  final List<TestTool> tools;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Test tools')),
      body: ListView.separated(
        itemCount: tools.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final tool = tools[index];
          return ListTile(
            leading: Icon(tool.icon),
            title: Text(tool.title),
            subtitle: Text(tool.subtitle),
            onTap: tool.onTap,
          );
        },
      ),
    );
  }
}
