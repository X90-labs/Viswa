import 'package:flutter/material.dart';

import '../../core/assets.dart';
import '../../core/design/app_colors.dart';
import '../../core/design/app_spacing.dart';
import '../../core/layout/window_class.dart';
import '../role/domain/user_role.dart';

class RoleIllustration extends StatelessWidget {
  const RoleIllustration({super.key, required this.role, this.size = 112});

  static const double ringWidth = 2;

  final UserRole role;
  final double size;

  String get asset => role == UserRole.teacher ? AppAssets.avatarTeacher : AppAssets.avatarStudent;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.ice,
            border: Border.all(color: AppColors.blue100, width: ringWidth),
          ),
          child: Padding(
            padding: const EdgeInsets.all(ringWidth),
            child: ClipOval(
              child: Image.asset(
                asset,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                frameBuilder:
                    (BuildContext context, Widget child, int? frame, bool wasSynchronouslyLoaded) {
                      if (wasSynchronouslyLoaded) return child;
                      return AnimatedOpacity(
                        opacity: frame == null ? 0 : 1,
                        duration: AppMotion.resolve(
                          AppMotion.normal,
                          reducedMotion: context.reducedMotion,
                        ),
                        child: child,
                      );
                    },
                errorBuilder: (BuildContext context, Object error, StackTrace? stackTrace) {
                  debugPrint('Avatar peran tidak dapat dimuat ($asset): $error');
                  return Center(
                    child: Icon(
                      role == UserRole.teacher ? Icons.co_present_rounded : Icons.person_rounded,
                      size: size * 0.5,
                      color: AppColors.deep,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
