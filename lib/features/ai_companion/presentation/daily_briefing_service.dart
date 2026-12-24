import '../../../data/models/task_model.dart';
import '../../home/presentation/dashboard_controller.dart';

/// Generates a personalized, offline-ready Daily Farm Briefing in English,
/// Hindi, or Marathi strictly from real local SQLite data.
abstract final class DailyBriefingGenerator {
  static String buildBriefing(
    DashboardState dash, {
    required String languageCode,
    String? farmerName,
  }) {
    final int farms = dash.activeFarms.length;
    final int crops = dash.activeCrops.length;
    final int pending = dash.pendingTasks.length;
    final DateTime now = DateTime.now();
    final int overdue = dash.pendingTasks
        .where((FarmingTask t) => t.dueAt.toLocal().isBefore(now))
        .length;

    final String name = (farmerName != null && farmerName.trim().isNotEmpty)
        ? farmerName.trim()
        : '';

    switch (languageCode) {
      case 'hi':
        return '${name.isNotEmpty ? 'नमस्ते $name, ' : 'नमस्ते, '}आपका दैनिक कृषि सारांश: '
            'आपके पास $farms खेत, $crops सक्रिय फसलें और $pending लंबित कार्य हैं'
            '${overdue > 0 ? ' (जिनमें से $overdue समय से पीछे हैं)' : ''}।';
      case 'mr':
        return '${name.isNotEmpty ? 'नमस्कार $name, ' : 'नमस्कार, '}तुमचा दैनिक शेती सारांश: '
            'तुमच्याकडे $farms शेतं, $crops सक्रिय पिके आणि $pending प्रलंबित कामे आहेत'
            '${overdue > 0 ? ' (त्यापैकी $overdue उशिरा झालेली आहेत)' : ''}.';
      default:
        return '${name.isNotEmpty ? 'Hello $name, ' : ''}here is your Daily Farm Briefing: '
            'You have $farms farm(s), $crops active crop(s), and $pending pending task(s)'
            '${overdue > 0 ? ' ($overdue overdue)' : ''}.';
    }
  }
}
