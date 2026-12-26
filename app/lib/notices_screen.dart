import 'package:flutter/material.dart';
import 'package:cholobazarbd_shared/cholobazarbd_shared.dart';

import 'app_state.dart';

/// অ্যাডমিনের ঘোষণা (ধাপ ৭)
class NoticesScreen extends StatefulWidget {
  const NoticesScreen(this.app, {super.key});
  final AppState app;

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  late final _news = widget.app.rides.notices();

  Widget _note(String text) => Padding(
    padding: const EdgeInsets.all(24),
    child: Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: kMuted)),
  );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: _news,
      builder: (context, snap) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              BackCircle(onTap: widget.app.back),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  S.newsTitle,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kInk),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (snap.hasError)
            _note(S.newsFailed)
          else if (!snap.hasData)
            const Center(child: CircularProgressIndicator(color: kGreen))
          else if (snap.data!.isEmpty)
            _note(S.noNoticesYet),
          for (final n in snap.data ?? const <Notice>[]) ...[
            CardBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.campaign_rounded, color: kGreen, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          n.shownTitle,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kInk),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(n.shownBody, style: const TextStyle(fontSize: 15, color: kInk, height: 1.5)),
                  const SizedBox(height: 4),
                  Text(S.dayTime(n.at ?? DateTime.now()), style: const TextStyle(fontSize: 13, color: kMuted)),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
