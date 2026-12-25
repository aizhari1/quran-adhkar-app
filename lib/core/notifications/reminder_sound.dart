import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// What a reminder sounds like.
///
/// Android fixes a channel's sound the moment the channel is created, so a
/// choice cannot be applied to an existing channel: each choice is its own
/// channel id, and changing the choice schedules future reminders on the new
/// one. The dhikr entries are the eight spoken clips in res/raw, recorded by
/// Muhammad Jumah for OpenDua (audio v0.0.3, CC BY 4.0); the credit line the
/// licence requires is on the about screen. «نغمة هادئة» is a chime drawn here,
/// not a recording.
class ReminderSound {
  const ReminderSound({required this.id, required this.label, this.raw});

  final String id;
  final String label;

  /// A res/raw resource name, or null for the phone's own notification sound
  /// (and for silence, which is handled by playSound).
  final String? raw;

  bool get silent => id == 'silent';
}

const List<ReminderSound> reminderSounds = [
  ReminderSound(id: 'system', label: 'نغمة الموبايل'),
  ReminderSound(id: 'silent', label: 'صامت — من غير صوت'),
  // A single soft chime, drawn here rather than recorded: for a reminder that
  // should call the user without speaking over whatever they are doing.
  ReminderSound(id: 'calm', label: 'نغمة هادئة', raw: 'calm_chime'),
  ReminderSound(
      id: 'zikr_0', label: 'ذكر: سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', raw: 'zikr_0'),
  ReminderSound(
      id: 'zikr_1', label: 'ذكر: أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ', raw: 'zikr_1'),
  ReminderSound(
      id: 'zikr_2',
      label: 'ذكر: لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ',
      raw: 'zikr_2'),
  ReminderSound(id: 'zikr_3', label: 'ذكر: سُبْحَانَ اللَّهِ', raw: 'zikr_3'),
  ReminderSound(
      id: 'zikr_4', label: 'ذكر: حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ', raw: 'zikr_4'),
  ReminderSound(
      id: 'zikr_5', label: 'ذكر: رَضِيتُ بِاللَّهِ رَبًّا', raw: 'zikr_5'),
  ReminderSound(
      id: 'zikr_6', label: 'ذكر: لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ', raw: 'zikr_6'),
  ReminderSound(
      id: 'zikr_7',
      label: 'ذكر: لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَهُ الْمُلْكُ',
      raw: 'zikr_7'),
  // The user's own recording, sent for this purpose: no licence line, no credit.
  ReminderSound(id: 'zikr_8', label: 'الصلاة على النبي', raw: 'zikr_8'),
];

ReminderSound reminderSoundById(String? id) => reminderSounds.firstWhere(
      (s) => s.id == id,
      orElse: () => reminderSounds.first,
    );

/// The notification details for a reminder on the channel that carries
/// [sound]. The channel name is the same for all of them, because to the user it is
/// one thing: تذكير.
AndroidNotificationDetails reminderDetails(ReminderSound sound, String channelName) =>
    AndroidNotificationDetails(
      'reminder_${sound.id}',
      channelName,
      importance: Importance.high,
      priority: Priority.high,
      playSound: !sound.silent,
      sound: sound.raw == null
          ? null
          : RawResourceAndroidNotificationSound(sound.raw!),
    );
