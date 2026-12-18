import 'package:flutter/material.dart';
import 'package:med_track/components/profile/profile_content.dart';
import 'package:med_track/database/model/app_user.dart';
import 'package:med_track/database/model/dose_event.dart';
import 'package:med_track/database/model/medication.dart';
import 'package:med_track/utils/handling_stream_builder.dart';

/// Demo variant of the profile page.
///
/// Reuses [ProfileContent] with streams from the in-memory demo stores.
/// Password change and account deletion are omitted: there is no real
/// account behind the demo user.
class DemoProfilePage extends StatelessWidget {
  final AppUser user;
  final Stream<List<Medication>> medicationsStream;
  final Stream<List<DoseEvent>> eventsStream;
  final Future<void> Function(bool) onToggleNotifications;
  final Future<void> Function(int) onReminderChanged;
  final VoidCallback onManageNfcTags;
  final VoidCallback onLogout;

  const DemoProfilePage({
    super.key,
    required this.user,
    required this.medicationsStream,
    required this.eventsStream,
    required this.onToggleNotifications,
    required this.onReminderChanged,
    required this.onManageNfcTags,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: HandlingStreamBuilder<List<Medication>>(
        stream: medicationsStream,
        builder: (medications) {
          return HandlingStreamBuilder<List<DoseEvent>>(
            stream: eventsStream,
            builder: (events) {
              return ProfileContent(
                user: user,
                events: events,
                medications: medications,
                onLogout: onLogout,
                onChangePassword: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Not available in demo mode')),
                  );
                },
                onManageNfcTags: onManageNfcTags,
                onDeleteAccount: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Not available in demo mode')),
                  );
                },
                onToggleNotifications: (value) async {
                  await onToggleNotifications(value);
                },
                onReminderChanged: (minutes) async {
                  await onReminderChanged(minutes);
                },
              );
            },
          );
        },
      ),
    );
  }
}
