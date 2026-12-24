import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';

/// App bar button that opens the health assistant. A soft ring pulses out
/// from it and the bot gently bobs, so it is noticed; both stop when the
/// phone asks for reduced motion.
class AssistantButton extends StatefulWidget {
  final VoidCallback onPressed;
  const AssistantButton({super.key, required this.onPressed});

  @override
  State<AssistantButton> createState() => _AssistantButtonState();
}

class _AssistantButtonState extends State<AssistantButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const size = 38.0;
    return Tooltip(
      message: 'Health assistant'.tr,
      child: Semantics(
        button: true,
        label: 'Health assistant'.tr,
        child: GestureDetector(
          onTap: widget.onPressed,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: 48,
            height: 48,
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, child) {
                final t = _pulse.value;
                // The bot rises and falls once per pulse.
                final bob = -2.0 * (1 - (2 * t - 1).abs());
                return Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    // Ring that grows and fades.
                    Transform.scale(
                      scale: 1 + 0.45 * t,
                      child: Container(
                        width: size,
                        height: size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.icon
                              .withValues(alpha: 0.35 * (1 - t)),
                        ),
                      ),
                    ),
                    Transform.translate(offset: Offset(0, bob), child: child),
                  ],
                );
              },
              child: const _BotBadge(size: size),
            ),
          ),
        ),
      ),
    );
  }
}

/// Deeper shade of the app's dusty rose, so the white robot stays easy to see.
const _deepRose = Color(0xFFB86B6B);

/// A robot on a rose gradient circle.
class _BotBadge extends StatelessWidget {
  final double size;
  const _BotBadge({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.icon, _deepRose],
        ),
        boxShadow: [
          BoxShadow(
            color: _deepRose.withValues(alpha: 0.4),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 22),
    );
  }
}
