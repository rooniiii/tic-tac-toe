import 'package:flutter/material.dart';

import '../services/announcement_service.dart';
import '../theme/app_theme.dart';

/// All published announcements from the admins, newest first. Items that
/// were new when the screen opened are marked NEW.
class AnnouncementsScreen extends StatelessWidget {
  final List<Announcement> announcements;
  final Set<String> unreadIds;

  const AnnouncementsScreen({
    super.key,
    required this.announcements,
    this.unreadIds = const {},
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        foregroundColor: AppTheme.neonCyan,
        title: const Text(
          'ANNOUNCEMENTS',
          style: TextStyle(
            color: AppTheme.neonCyan,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
      ),
      body: announcements.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No announcements right now.\nCheck back later!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: announcements.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => AnnouncementCard(
                announcement: announcements[i],
                isNew: unreadIds.contains(announcements[i].id),
              ),
            ),
    );
  }
}

class AnnouncementCard extends StatelessWidget {
  final Announcement announcement;
  final bool isNew;

  const AnnouncementCard({
    super.key,
    required this.announcement,
    this.isNew = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isNew ? AppTheme.neonPink : AppTheme.neonCyan;
    final created = announcement.createdAt;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0x33203A8F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 1.5),
        boxShadow: [BoxShadow(color: color.withAlpha(50), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.campaign, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  announcement.title,
                  style: TextStyle(
                    color: color,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (isNew)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.neonPink,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'NEW',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            announcement.message,
            style: const TextStyle(color: Colors.white, height: 1.4),
          ),
          if (created != null) ...[
            const SizedBox(height: 10),
            Text(
              formatAnnouncementDate(created),
              style: const TextStyle(color: Colors.white38, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}
