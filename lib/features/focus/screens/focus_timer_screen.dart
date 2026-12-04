import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/planner_providers.dart';
import '../../../domain/models/study_session.dart';
import '../../../domain/models/subject.dart';
import '../../../domain/models/task_item.dart';

class FocusTimerScreen extends ConsumerStatefulWidget {
  const FocusTimerScreen({
    super.key,
    this.initialTaskId,
    this.initialSubjectId,
    this.initialMinutes,
    this.plannedSessionId,
  });

  final String? initialTaskId;
  final String? initialSubjectId;
  final int? initialMinutes;
  final String? plannedSessionId;

  @override
  ConsumerState<FocusTimerScreen> createState() => _FocusTimerScreenState();
}

class _FocusTimerScreenState extends ConsumerState<FocusTimerScreen> {
  FocusProtocolMode _mode = FocusProtocolMode.classic;
  String? _selectedTaskId;
  String? _selectedSubjectId;

  // Alarm settings
  bool _startBeepEnabled = true;
  bool _endAlarmEnabled = true;
  int _endAlarmDurationSec = 5;
  bool _alarmRinging = false;

  final AudioPlayer _audioPlayer = AudioPlayer();
  late final Uint8List _startBeepWav;
  late final Uint8List _endChimeWav;

  Timer? _ticker;
  Timer? _alarmStopTimer;
  DateTime? _sessionStartedAt;
  DateTime? _segmentStart;
  int _accumulatedSeconds = 0;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _selectedTaskId = widget.initialTaskId;
    _selectedSubjectId = widget.initialSubjectId;
    if (widget.initialMinutes != null) {
      if (widget.initialMinutes! >= 50) {
        _mode = FocusProtocolMode.deepFlow;
      } else if (widget.initialMinutes! >= 40) {
        _mode = FocusProtocolMode.continuous;
      } else {
        _mode = FocusProtocolMode.classic;
      }
    }
    _startBeepWav = _ToneGenerator.buildStartBeep();
    _endChimeWav = _ToneGenerator.buildEndChime();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _alarmStopTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  int get _plannedSeconds => _mode.focusMinutes * 60;

  int get _elapsedSeconds {
    if (!_running || _segmentStart == null) return _accumulatedSeconds;
    return _accumulatedSeconds + DateTime.now().difference(_segmentStart!).inSeconds;
  }

  int get _remainingSeconds => (_plannedSeconds - _elapsedSeconds).clamp(0, _plannedSeconds);

  Future<void> _playStartBeep() async {
    try {
      await _stopAlarm();
      await _audioPlayer.setReleaseMode(ReleaseMode.stop);
      await _audioPlayer.play(BytesSource(_startBeepWav, mimeType: 'audio/wav'));
    } catch (_) {
      // Ignore audio errors on restricted devices
    }
  }

  Future<void> _playEndAlarm({int? durationSeconds}) async {
    final seconds = durationSeconds ?? _endAlarmDurationSec;
    try {
      _alarmStopTimer?.cancel();
      await _audioPlayer.stop();
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.play(BytesSource(_endChimeWav, mimeType: 'audio/wav'));
      if (mounted) setState(() => _alarmRinging = true);

      _alarmStopTimer = Timer(Duration(seconds: seconds), () {
        _stopAlarm();
      });
    } catch (_) {
      if (mounted) setState(() => _alarmRinging = false);
    }
  }

  Future<void> _stopAlarm() async {
    _alarmStopTimer?.cancel();
    _alarmStopTimer = null;
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    if (mounted && _alarmRinging) {
      setState(() => _alarmRinging = false);
    }
  }

  void _startOrResume() {
    if (_running) return;
    final isFreshStart = _accumulatedSeconds == 0;
    if (isFreshStart && _startBeepEnabled) {
      _playStartBeep();
    } else if (_alarmRinging) {
      _stopAlarm();
    }

    setState(() {
      _sessionStartedAt ??= DateTime.now().toUtc();
      _segmentStart = DateTime.now();
      _running = true;
    });
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSeconds <= 0) {
        _finishSession(completedFull: true);
      } else {
        setState(() {});
      }
    });
  }

  void _pause() {
    if (!_running) return;
    _ticker?.cancel();
    setState(() {
      _accumulatedSeconds = _elapsedSeconds;
      _segmentStart = null;
      _running = false;
    });
  }

  Future<void> _finishSession({required bool completedFull}) async {
    _ticker?.cancel();
    final elapsedMin = (_elapsedSeconds / 60).round();
    final startedAt = _sessionStartedAt ?? DateTime.now().toUtc();

    setState(() {
      _running = false;
      _segmentStart = null;
      _accumulatedSeconds = 0;
      _sessionStartedAt = null;
    });

    if (completedFull && _endAlarmEnabled) {
      _playEndAlarm();
    }

    if (elapsedMin >= 1 || completedFull) {
      final recordedMin = completedFull ? _mode.focusMinutes : elapsedMin;
      final repo = ref.read(plannerRepositoryProvider);
      final profileId = ref.read(activeProfileIdProvider);
      final now = DateTime.now().toUtc();
      await repo.insertStudySession(StudySession(
        id: widget.plannedSessionId ?? repo.newId('ss'),
        profileId: profileId,
        subjectId: _selectedSubjectId,
        taskId: _selectedTaskId,
        mode: _mode,
        plannedMinutes: _mode.focusMinutes,
        actualMinutes: recordedMin,
        status: StudySessionStatus.completed,
        startedAt: startedAt,
        completedAt: now,
        createdAt: now,
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved $recordedMin focus min to Progress!')),
        );
      }
    }
  }

  String _formatCountdown(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tasks = (ref.watch(tasksProvider).asData?.value ?? const <TaskItem>[])
        .where((t) => !t.isCompleted)
        .toList();
    final subjects = (ref.watch(subjectsProvider).asData?.value ?? const <Subject>[])
        .where((s) => !s.isArchived)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Focus Session')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text('Protocol Mode', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in FocusProtocolMode.values)
                      ChoiceChip(
                        label: Text(m.label),
                        selected: _mode == m,
                        onSelected: _running
                            ? null
                            : (_) => setState(() {
                                  _mode = m;
                                  _accumulatedSeconds = 0;
                                }),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String?>(
                  initialValue: tasks.any((t) => t.id == _selectedTaskId) ? _selectedTaskId : null,
                  decoration: const InputDecoration(labelText: 'Linked Task (optional)'),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('No specific task')),
                    for (final t in tasks)
                      DropdownMenuItem<String?>(value: t.id, child: Text(t.title)),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _selectedTaskId = v;
                      final task = tasks.where((t) => t.id == v).firstOrNull;
                      if (task?.subjectId != null) _selectedSubjectId = task!.subjectId;
                    });
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue:
                      subjects.any((s) => s.id == _selectedSubjectId) ? _selectedSubjectId : null,
                  decoration: const InputDecoration(labelText: 'Subject (optional)'),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('General study')),
                    for (final s in subjects)
                      DropdownMenuItem<String?>(value: s.id, child: Text(s.displayLabel)),
                  ],
                  onChanged: (v) => setState(() => _selectedSubjectId = v),
                ),
                const SizedBox(height: 20),

                // Main Timer Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Text(
                          _alarmRinging
                              ? 'Time is up!'
                              : (_running ? 'Focus active' : 'Ready to focus'),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: _alarmRinging ? colors.error : colors.primary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _formatCountdown(_remainingSeconds),
                          style: theme.textTheme.displayMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            minHeight: 8,
                            value: _plannedSeconds == 0
                                ? 0
                                : (_elapsedSeconds / _plannedSeconds).clamp(0.0, 1.0),
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (_alarmRinging) ...[
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: colors.error,
                                foregroundColor: colors.onError,
                              ),
                              onPressed: _stopAlarm,
                              icon: const Icon(Icons.notifications_off_outlined),
                              label: const Text('Stop Alarm'),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _running ? _pause : _startOrResume,
                                icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                                label: Text(
                                  _running
                                      ? 'Pause'
                                      : (_accumulatedSeconds > 0 ? 'Resume' : 'Start'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton(
                              onPressed: (_running || _accumulatedSeconds > 0)
                                  ? () => _finishSession(completedFull: false)
                                  : null,
                              child: const Text('End & Save'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Alarm Settings Card
                Text('Alarm Settings', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                value: _startBeepEnabled,
                                onChanged: (v) => setState(() => _startBeepEnabled = v),
                                title: const Text('Start Beep'),
                                subtitle: const Text('Short tone when timer starts'),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Test start beep',
                              onPressed: _startBeepEnabled ? _playStartBeep : null,
                              icon: const Icon(Icons.volume_up_outlined),
                            ),
                          ],
                        ),
                        const Divider(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                value: _endAlarmEnabled,
                                onChanged: (v) => setState(() => _endAlarmEnabled = v),
                                title: const Text('End Alarm'),
                                subtitle: const Text('Chime when session finishes'),
                              ),
                            ),
                            IconButton(
                              tooltip: _alarmRinging ? 'Stop alarm' : 'Test end alarm',
                              onPressed: _endAlarmEnabled
                                  ? () {
                                      if (_alarmRinging) {
                                        _stopAlarm();
                                      } else {
                                        _playEndAlarm();
                                      }
                                    }
                                  : null,
                              icon: Icon(
                                _alarmRinging ? Icons.stop_circle_outlined : Icons.volume_up_outlined,
                              ),
                            ),
                          ],
                        ),
                        if (_endAlarmEnabled) ...[
                          const SizedBox(height: 8),
                          Text(
                            'End Alarm Duration',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final sec in const [3, 5, 10, 15])
                                ChoiceChip(
                                  label: Text('${sec}s'),
                                  selected: _endAlarmDurationSec == sec,
                                  onSelected: (_) => setState(() => _endAlarmDurationSec = sec),
                                ),
                            ],
                          ),
                        ],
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
}

/// Generates clean offline WAV tones in memory (no external MP3 assets required).
class _ToneGenerator {
  static const int _sampleRate = 22050;

  static Uint8List buildStartBeep() {
    const durationSec = 0.22;
    final sampleCount = (_sampleRate * durationSec).round();
    final samples = Int16List(sampleCount);

    for (var i = 0; i < sampleCount; i++) {
      final t = i / _sampleRate;
      final fadeIn = (i / (_sampleRate * 0.02)).clamp(0.0, 1.0);
      final fadeOut = ((sampleCount - i) / (_sampleRate * 0.05)).clamp(0.0, 1.0);
      final env = fadeIn * fadeOut;
      final wave = math.sin(2 * math.pi * 880 * t); // A5 soft beep
      samples[i] = (wave * env * 14000).round();
    }
    return _encodeWav(samples);
  }

  static Uint8List buildEndChime() {
    // 1.2-second pleasant two-note chime (C6 -> E6 + brief pause) for clean looping
    const durationSec = 1.2;
    final sampleCount = (_sampleRate * durationSec).round();
    final samples = Int16List(sampleCount);

    for (var i = 0; i < sampleCount; i++) {
      final t = i / _sampleRate;
      double sample = 0;

      if (t < 0.35) {
        final localT = t;
        final env = math.exp(-localT * 6.0) * (localT / 0.015).clamp(0.0, 1.0);
        sample = math.sin(2 * math.pi * 1046.5 * localT) * env; // C6
      } else if (t >= 0.38 && t < 0.90) {
        final localT = t - 0.38;
        final env = math.exp(-localT * 5.0) * (localT / 0.015).clamp(0.0, 1.0);
        sample = math.sin(2 * math.pi * 1318.5 * localT) * env; // E6
      }

      samples[i] = (sample * 18000).round();
    }
    return _encodeWav(samples);
  }

  static Uint8List _encodeWav(Int16List samples) {
    final dataSize = samples.length * 2;
    final buffer = ByteData(44 + dataSize);

    void writeString(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        buffer.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeString(0, 'RIFF');
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    writeString(8, 'WAVE');
    writeString(12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little); // PCM header size
    buffer.setUint16(20, 1, Endian.little); // Audio format = PCM
    buffer.setUint16(22, 1, Endian.little); // Mono
    buffer.setUint32(24, _sampleRate, Endian.little);
    buffer.setUint32(28, _sampleRate * 2, Endian.little); // Byte rate
    buffer.setUint16(32, 2, Endian.little); // Block align
    buffer.setUint16(34, 16, Endian.little); // Bits per sample
    writeString(36, 'data');
    buffer.setUint32(40, dataSize, Endian.little);

    for (var i = 0; i < samples.length; i++) {
      buffer.setInt16(44 + i * 2, samples[i], Endian.little);
    }

    return buffer.buffer.asUint8List();
  }
}