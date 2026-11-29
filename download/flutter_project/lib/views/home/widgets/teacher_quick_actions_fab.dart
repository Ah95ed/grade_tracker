import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../exam_builder/exam_builder_view.dart';
import '../../teacher_personal/teacher_personal_workspace_dialog.dart';

/// Data model representing an actionable item inside TeacherQuickActionsFab
class _QuickActionItem {
  final String title;
  final String? badge;
  final IconData icon;
  final Color color;
  final List<Color> gradient;
  final VoidCallback onTap;

  const _QuickActionItem({
    required this.title,
    this.badge,
    required this.icon,
    required this.color,
    required this.gradient,
    required this.onTap,
  });
}

/// Floating Action Button with Speed Dial menu providing quick access to:
/// 1. إنشاء أسئلة (Exam Question Paper Builder A4)
/// 2. تنبيهات المعلم (Teacher Alerts & Reminders)
/// 3. الجدول الأسبوعي للدروس (Teacher Weekly Class Schedule)
/// 4. ملاحظات المعلم (Teacher Notes & Lesson Prep)
class TeacherQuickActionsFab extends StatefulWidget {
  const TeacherQuickActionsFab({super.key});

  @override
  State<TeacherQuickActionsFab> createState() => _TeacherQuickActionsFabState();
}

class _TeacherQuickActionsFabState extends State<TeacherQuickActionsFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  final OverlayPortalController _portalController = OverlayPortalController();
  final LayerLink _layerLink = LayerLink();

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      reverseDuration: const Duration(milliseconds: 200),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_portalController.isShowing) {
      _close();
    } else {
      _open();
    }
  }

  void _open() {
    HapticFeedback.lightImpact();
    _portalController.show();
    _animController.forward(from: 0.0);
  }

  void _close() {
    if (!_portalController.isShowing) return;
    _animController.reverse().then((_) {
      if (mounted) {
        _portalController.hide();
      }
    });
  }

  void _handleAction(VoidCallback action) {
    HapticFeedback.mediumImpact();
    _portalController.hide();
    _animController.reset();
    action();
  }

  bool _isFabOnLeft(BuildContext context) {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) {
      return Directionality.of(context) == TextDirection.rtl;
    }
    final globalOffset = renderBox.localToGlobal(Offset.zero);
    final screenWidth = MediaQuery.of(context).size.width;
    return globalOffset.dx < (screenWidth / 2);
  }

  List<_QuickActionItem> _getItems(BuildContext context) {
    return [
      _QuickActionItem(
        title: 'إنشاء أسئلة',
        badge: 'A4 وزاري',
        icon: Icons.quiz_rounded,
        color: const Color(0xFFD97706),
        gradient: const [Color(0xFFF59E0B), Color(0xFFD97706)],
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const ExamBuilderView(isStandalone: true),
            ),
          );
        },
      ),
      _QuickActionItem(
        title: 'تنبيهات المعلم',
        badge: 'تذكير',
        icon: Icons.notifications_active_rounded,
        color: const Color(0xFFDC2626),
        gradient: const [Color(0xFFEF4444), Color(0xFFDC2626)],
        onTap: () {
          showDialog(
            context: context,
            builder: (_) => const TeacherPersonalWorkspaceDialog(initialTab: 2),
          );
        },
      ),
      _QuickActionItem(
        title: 'الجدول الأسبوعي للدروس',
        badge: 'حصص',
        icon: Icons.calendar_month_rounded,
        color: const Color(0xFF2563EB),
        gradient: const [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
        onTap: () {
          showDialog(
            context: context,
            builder: (_) => const TeacherPersonalWorkspaceDialog(initialTab: 0),
          );
        },
      ),
      _QuickActionItem(
        title: 'ملاحظات المعلم',
        badge: 'تحضير',
        icon: Icons.edit_note_rounded,
        color: const Color(0xFF059669),
        gradient: const [Color(0xFF10B981), Color(0xFF047857)],
        onTap: () {
          showDialog(
            context: context,
            builder: (_) => const TeacherPersonalWorkspaceDialog(initialTab: 1),
          );
        },
      ),
    ];
  }

  Widget _buildOverlayChild(BuildContext context) {
    final isLeft = _isFabOnLeft(context);
    final items = _getItems(context);

    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            // Backdrop barrier: tap anywhere outside to close
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _close,
                child: AnimatedBuilder(
                  animation: _animController,
                  builder: (context, _) => Container(
                    color: Colors.black.withOpacity(0.38 * _animController.value),
                  ),
                ),
              ),
            ),

            // Speed Dial Stack pinned right above anchor FAB
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              targetAnchor: isLeft ? Alignment.bottomLeft : Alignment.bottomRight,
              followerAnchor: isLeft ? Alignment.bottomLeft : Alignment.bottomRight,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: isLeft ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                children: [
                  for (int i = 0; i < items.length; i++) ...[
                    _buildAnimatedRow(items[i], i, items.length, isLeft),
                    SizedBox(height: 8.h),
                  ],
                  SizedBox(height: 4.h),
                  _buildFabButton(isOpen: true, isLeft: isLeft),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedRow(
    _QuickActionItem item,
    int index,
    int total,
    bool isLeft,
  ) {
    final delayIndex = total - 1 - index;
    final start = (delayIndex * 0.12).clamp(0.0, 0.7);
    final end = (start + 0.6).clamp(0.0, 1.0);
    final animation = CurvedAnimation(
      parent: _animController,
      curve: Interval(start, end, curve: Curves.easeOutBack),
    );

    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: animation,
        alignment: isLeft ? Alignment.centerLeft : Alignment.centerRight,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.25),
            end: Offset.zero,
          ).animate(animation),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _handleAction(item.onTap),
              borderRadius: BorderRadius.circular(12.r),
              splashColor: item.color.withOpacity(0.12),
              highlightColor: item.color.withOpacity(0.06),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 2.h, horizontal: 2.w),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: isLeft
                      ? [
                          _buildMiniFabSlot(item),
                          SizedBox(width: 8.w),
                          _buildLabelCard(item),
                        ]
                      : [
                          _buildLabelCard(item),
                          SizedBox(width: 8.w),
                          _buildMiniFabSlot(item),
                        ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniFabSlot(_QuickActionItem item) {
    return SizedBox(
      width: 56.r,
      height: 46.r,
      child: Center(
        child: Container(
          width: 44.r,
          height: 44.r,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: item.gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: item.color.withOpacity(0.4),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(
            item.icon,
            color: Colors.white,
            size: 22.r,
          ),
        ),
      ),
    );
  }

  Widget _buildLabelCard(_QuickActionItem item) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            item.title,
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1E293B),
            ),
          ),
          if (item.badge != null) ...[
            SizedBox(width: 8.w),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
              decoration: BoxDecoration(
                color: item.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(5.r),
              ),
              child: Text(
                item.badge!,
                style: TextStyle(
                  fontSize: 9.sp,
                  fontWeight: FontWeight.bold,
                  color: item.color,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFabButton({required bool isOpen, required bool isLeft}) {
    return SizedBox(
      width: 56.r,
      height: 56.r,
      child: Center(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _toggle,
            customBorder: const CircleBorder(),
            child: Container(
              width: 56.r,
              height: 56.r,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF4338CA),
                    Color(0xFF312E81),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4338CA).withOpacity(0.42),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
                border: Border.all(
                  color: Colors.white.withOpacity(0.25),
                  width: 1.5,
                ),
              ),
              child: AnimatedRotation(
                turns: isOpen ? 0.125 : 0.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                child: Icon(
                  isOpen ? Icons.add_rounded : Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 26.r,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLeft = _isFabOnLeft(context);

    return OverlayPortal(
      controller: _portalController,
      overlayChildBuilder: _buildOverlayChild,
      child: CompositedTransformTarget(
        link: _layerLink,
        child: Tooltip(
          message: 'أدوات المعلم السريعة',
          child: _buildFabButton(isOpen: false, isLeft: isLeft),
        ),
      ),
    );
  }
}
