import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../common/constants.dart';
import 'package:linkschool/modules/explore/providers/courses/course_provider.dart';
import 'package:linkschool/modules/model/explore/courses/category_model.dart';
import 'package:linkschool/modules/model/explore/courses/course_model.dart';
import 'package:linkschool/modules/model/cbt_user_model.dart';
import 'package:linkschool/modules/explore/providers/cbt_user_provider.dart';
import 'package:linkschool/modules/explore/providers/create_user_profile_provider.dart';
import 'package:linkschool/modules/explore/cbt/widgets/cbt_auth_dialog.dart';
import 'package:linkschool/modules/services/user_profile_update_service.dart';
import 'package:linkschool/modules/widgets/user_profile_update_modal.dart';
import 'package:linkschool/modules/widgets/network_dialog.dart';
import 'package:linkschool/modules/explore/providers/courses/enrollment_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'course_details_screen.dart';
import 'course_payment_availability.dart';
import 'course_content_screen.dart';
import 'course_waiting_screen.dart';
import 'explore_courses_see_all_screen.dart';
import 'explore_enrolled_courses_see_all_screen.dart';
import 'create_user_profile_screen.dart';
import 'explore_courses_controller.dart';
import 'widgets/course_card.dart';

class ExploreCourses extends StatefulWidget {
  final bool allowProfilePrompt;

  const ExploreCourses({super.key, this.allowProfilePrompt = true});

  @override
  State<ExploreCourses> createState() => _ExploreCoursesState();
}

class _ExploreCoursesState extends State<ExploreCourses>
    with TickerProviderStateMixin {
  final _controller = ExploreCoursesController();

  // Animations
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _bounceController;
  bool _wasLoading = true;
  bool _animationTriggered = false;

  // Image pre-caching
  bool _imagesPrecached = false;
  String? _lastPrecacheKey;

  // User listener
  late final CbtUserProvider _cbtUserProvider;
  int? _lastUserId;
  bool _didCheckProfileModal = false;

  // Payment context
  int? _profileId;
  String? _email;

  // Search / filter
  String _searchQuery = '';
  Set<int> _selectedCategoryIds = {};

  final CacheManager _coursesCacheManager = CacheManager(
    Config(
      'coursesCacheKey',
      stalePeriod: const Duration(days: 30),
      maxNrOfCacheObjects: 200,
    ),
  );

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _fadeController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _slideController.forward();
    });
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _bounceController.forward();
    });

    _cbtUserProvider = context.read<CbtUserProvider>();
    _lastUserId = _cbtUserProvider.currentUser?.id;
    _cbtUserProvider.addListener(_handleUserChange);

    _searchController.addListener(
      () => setState(() => _searchQuery = _searchController.text),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrapScreen());
  }

  @override
  void dispose() {
    _cbtUserProvider.removeListener(_handleUserChange);
    _fadeController.dispose();
    _slideController.dispose();
    _bounceController.dispose();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Lifecycle / bootstrap
  // ---------------------------------------------------------------------------

  void _handleUserChange() {
    final userId = _cbtUserProvider.currentUser?.id;
    if (userId != _lastUserId) {
      _lastUserId = userId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _bootstrapScreen();
      });
    }
  }

  Future<void> _bootstrapScreen() async {
    if (!mounted || _controller.isBootstrapping) return;
    setState(() => _controller.isBootstrapping = true);
    try {
      final cbtUserProvider = context.read<CbtUserProvider>();
      await cbtUserProvider.refreshCurrentUser();
      if (!mounted) return;

      final user = cbtUserProvider.currentUser;
      if (user == null) {
        await context.read<ExploreCourseProvider>().fetchCategoriesAndCourses();
        if (mounted) setState(() => _controller.activeProfile = null);
        return;
      }

      try {
        final profiles = await context
            .read<CreateUserProfileProvider>()
            .fetchUserProfiles(user.id.toString());
        if (profiles.isNotEmpty) {
          await cbtUserProvider.replaceProfiles(profiles);
        }
      } catch (_) {}

      if (!mounted) return;

      final savedId = await _controller.loadActiveProfileId();
      final savedDob = await _controller.loadActiveProfileDob();
      final profiles =
          cbtUserProvider.currentUser?.profiles ?? <CbtUserProfile>[];

      CbtUserProfile? selected;
      if (savedId != null) {
        try {
          selected = profiles.firstWhere((p) => p.id == savedId);
        } catch (_) {}
      }
      selected ??= profiles.isNotEmpty ? profiles.first : null;

      if (!mounted) return;
      setState(() => _controller.activeProfile = selected);

      if (selected?.id != null) {
        await _controller.saveActiveProfile(
          selected!.id,
          birthDate: selected.birthDate,
          onClearProviderCache: _clearProviderCache,
        );
      }

      if (widget.allowProfilePrompt &&
          cbtUserProvider.isPhoneMissing &&
          !_didCheckProfileModal) {
        _didCheckProfileModal = true;
        await _showPhoneModal(cbtUserProvider);
        if (!mounted) return;
      }

      await context.read<ExploreCourseProvider>().fetchCategoriesAndCourses(
            profileId: selected?.id ?? savedId,
            dateOfBirth: selected?.birthDate ?? savedDob,
          );
    } finally {
      if (mounted) setState(() => _controller.isBootstrapping = false);
    }
  }

  void _clearProviderCache() {
    if (mounted) context.read<ExploreCourseProvider>().clearPersistedProfile();
  }

  // ---------------------------------------------------------------------------
  // Auth / sign-in flows
  // ---------------------------------------------------------------------------

  Future<void> _showPhoneModal(CbtUserProvider cbtUserProvider) async {
    if (!mounted) return;
    await UserProfileUpdateModal.show(
      context,
      user: cbtUserProvider.currentUser,
      onSave: ({
        required String phone,
        required String gender,
        required String birthDate,
      }) async {
        final user = cbtUserProvider.currentUser;
        if (user == null) return;
        try {
          await UserProfileUpdateService().updateUserPhone(
            userId: user.id!,
            firstName: user.name!.split(' ').first,
            lastName: user.name!.split(' ').last,
            phone: phone,
            attempt: user.attempt.toString(),
            email: user.email,
            gender: gender,
            birthDate: birthDate,
          );
          await cbtUserProvider.refreshCurrentUser(forceNetwork: true);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Profile updated successfully'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error updating profile: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      },
    );
  }

  Future<void> _handleSignIn() async {
    if (!mounted) return;
    try {
      final signedIn = await showDialog<bool>(
        context: context,
        barrierDismissible: true,
        builder: (_) => const CbtAuthDialog(),
      );

      if (signedIn != true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sign-in was cancelled')),
          );
        }
        return;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Signed in successfully')));

      final cbtUserProvider = context.read<CbtUserProvider>();
      await cbtUserProvider.refreshCurrentUser();

      if (widget.allowProfilePrompt && cbtUserProvider.isPhoneMissing) {
        _didCheckProfileModal = true;
        await Future.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;
        await _showPhoneModal(cbtUserProvider);
      }

      await _bootstrapScreen();
      if (!mounted) return;

      await _resumePendingCourse();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error signing in: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Course tap / navigation
  // ---------------------------------------------------------------------------

  Future<void> _resumePendingCourse() async {
    final course = _controller.pendingCourse;
    final category = _controller.pendingCategory;
    if (course == null || category == null) return;
    _controller.clearPendingCourse();
    // The outer _handleCourseTap that triggered sign-in is still awaiting
    // _handleSignIn, so its finally block hasn't run yet — isNavigating is
    // still true. Clear it now so the guard below doesn't short-circuit.
    _controller.isNavigating = false;
    // Fetch fresh course data so nextAction reflects the authenticated user's state.
    final freshCourse =
        context.read<ExploreCourseProvider>().getCourseById(course.id) ??
            course;
    await _handleCourseTap(freshCourse, category);
  }

  Future<void> _handleCourseTap(
      CourseModel course, CategoryModel category) async {
    if (_controller.isNavigating) return;
    setState(() {
      _controller.isNavigating = true;
      _controller.loadingCourseId = course.id;
    });
    try {
      final cbtUserProvider = context.read<CbtUserProvider>();

      if (cbtUserProvider.currentUser == null) {
        _controller.setPendingCourse(course, category);
        await _handleSignIn();
        return;
      }

      if (cbtUserProvider.isPhoneMissing) {
        await UserProfileUpdateModal.show(
          context,
          user: cbtUserProvider.currentUser,
          onSave: ({
            required String phone,
            required String gender,
            required String birthDate,
          }) async {
            final user = cbtUserProvider.currentUser;
            if (user == null) return;
            await UserProfileUpdateService().updateUserPhone(
              userId: user.id!,
              firstName: ExploreCoursesController.userFirstName(user),
              lastName: ExploreCoursesController.userLastName(user),
              phone: phone,
              attempt: user.attempt.toString(),
              email: user.email,
              gender: gender,
              birthDate: birthDate,
            );
            await cbtUserProvider.refreshCurrentUser(forceNetwork: true);
          },
        );
        if (cbtUserProvider.isPhoneMissing) return;
      }

      if (!mounted) return;
      final nextAction = course.nextAction ?? 'description';
      switch (nextAction) {
        case 'content':
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CourseContentScreen(
                cohortId: course.cohortId,
                slug: course.slug,
              ),
            ),
          );

        case 'waiting':
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CourseWaitingScreen(
                cohortId: course.cohortId,
                slug: course.slug,
              ),
            ),
          );

        case 'payment':
          if (CoursePaymentAvailability.paymentsDisabled) {
            CoursePaymentAvailability.showUnavailableMessage(context);
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CourseDetailsScreen(
                  cohortId: course.cohortId,
                  slug: course.slug,
                ),
              ),
            );
            break;
          }
          await _handlePaymentAction(course);

        case 'description':
        default:
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CourseDetailsScreen(
                cohortId: course.cohortId,
                slug: course.slug,
              ),
            ),
          );
      }

      // Silently refresh course list when the user returns from any course
      // screen so nextAction is up to date for the next tap.
      if (mounted) {
        context.read<ExploreCourseProvider>().silentRefresh(
              profileId: _controller.activeProfile?.id,
              dateOfBirth: _controller.activeProfile?.birthDate,
            );
      }
    } finally {
      if (mounted) {
        setState(() {
          _controller.isNavigating = false;
          _controller.pressedCourseId = null;
          _controller.loadingCourseId = null;
        });
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Payment
  // ---------------------------------------------------------------------------

  Future<void> _resolvePaymentContext() async {
    if (_profileId != null && _email != null) return;
    final user = context.read<CbtUserProvider>().currentUser;
    if (user == null) return;
    _email = user.email;
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getInt('active_profile_id');
    if (savedId != null) {
      _profileId = savedId;
      return;
    }
    if (user.profiles.isNotEmpty) {
      _profileId = user.profiles.first.id;
    }
  }

  Future<void> _handlePaymentAction(CourseModel course) async {
    if (CoursePaymentAvailability.paymentsDisabled) {
      CoursePaymentAvailability.showUnavailableMessage(context);
      return;
    }

    await _resolvePaymentContext();
    if (!mounted) return;

    final enrollmentProvider = context.read<EnrollmentProvider>();
    try {
      final paymentResponse = await enrollmentProvider.initiateMobilePayment({
        'profile_id': _profileId,
        'cohort_id': course.cohortId,
        'course_id': course.id,
        'email': _email,
        'program_id': course.programId,
      }, course.cohortId.toString());
      if (!mounted) return;

      final paymentData = paymentResponse['data'] as Map<String, dynamic>?;
      final paymentUrl = paymentData?['payment_url'] as String?;
      final reference = paymentData?['reference'] as String?;

      if (paymentUrl == null || reference == null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to initialize payment.')));
        return;
      }

      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => EnrollmentPaymentWebViewScreen(paymentUrl: paymentUrl),
      ));
      if (!mounted) return;

      final statusResponse =
          await enrollmentProvider.checkCheckoutStatus(reference);
      if (!mounted) return;

      final statusNextAction = (statusResponse['data']
          as Map<String, dynamic>?)?['nextAction'] as String?;

      if (statusNextAction == null || statusNextAction == 'payment') {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Payment not completed. Please try again.')));
        return;
      }

      // Immediately update the cached nextAction so the card reflects the new
      // state before the next server refresh.
      if (course.cohortId != null) {
        context
            .read<ExploreCourseProvider>()
            .overrideNextAction(course.cohortId!, statusNextAction);
      }

      if (statusNextAction == 'waiting') {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CourseWaitingScreen(
              cohortId: course.cohortId,
              slug: course.slug,
            ),
          ),
        );
      } else {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CourseContentScreen(
              cohortId: course.cohortId,
              slug: course.slug,
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Payment failed: $e')));
    }
  }

  // ---------------------------------------------------------------------------
  // Profile switcher dialog
  // ---------------------------------------------------------------------------

  Future<void> _showAccountSwitcherDialog(
      BuildContext context, dynamic user) async {
    if (_controller.isShowingAccountSwitcher) return;
    _controller.isShowingAccountSwitcher = true;

    final userId = user?.id;
    if (userId == null) {
      _controller.isShowingAccountSwitcher = false;
      return;
    }

    final profileProvider = context.read<CreateUserProfileProvider>();
    final cbtProvider = context.read<CbtUserProvider>();

    try {
      final canUseNetwork = await NetworkDialog.ensureOnline(
        context,
        message:
            'This action requires an internet connection. Please connect and try again.',
      );
      if (!canUseNetwork || !mounted) {
        _controller.isShowingAccountSwitcher = false;
        return;
      }

      final profiles =
          await profileProvider.fetchUserProfiles(userId.toString());
      if (profiles.isNotEmpty) {
        await cbtProvider.replaceProfiles(profiles);
      }
    } catch (_) {
      _controller.isShowingAccountSwitcher = false;
      return;
    }

    if (!mounted) {
      _controller.isShowingAccountSwitcher = false;
      return;
    }

    final dialogUser = cbtProvider.currentUser ?? user;
    final profiles =
        (dialogUser?.profiles as List<CbtUserProfile>?) ?? <CbtUserProfile>[];

    try {
      await showDialog(
        context: context,
        barrierDismissible: true,
        builder: (context) => Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(horizontal: 16),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Switch Profile',
                  style: TextStyle(
                    fontSize: 18.0,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 20),
                if (profiles.isNotEmpty)
                  Column(
                    children: profiles.map((profile) {
                      final name =
                          ExploreCoursesController.profileName(profile);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: _buildAccountItem(
                          profile: profile,
                          name: name,
                          email: dialogUser?.email?.toString() ?? '',
                          imageUrl: profile.avatar,
                          isActive: _controller.activeProfile?.id == profile.id,
                          onTap: () {
                            Navigator.pop(context);
                            setState(() => _controller.activeProfile = profile);
                            _controller.saveActiveProfile(
                              profile.id,
                              birthDate: profile.birthDate,
                              onClearProviderCache: _clearProviderCache,
                            );
                            if (profile.id != null) {
                              context
                                  .read<ExploreCourseProvider>()
                                  .fetchCategoriesAndCourses(
                                    profileId: profile.id,
                                    dateOfBirth: profile.birthDate,
                                  );
                            }
                          },
                        ),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final courseProvider =
                          context.read<ExploreCourseProvider>();
                      final result = await Navigator.push<CbtUserProfile>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CreateUserProfileScreen(
                              userId: userId.toString()),
                        ),
                      );
                      if (mounted && result != null) {
                        setState(() => _controller.activeProfile = result);
                        await _controller.saveActiveProfile(
                          result.id,
                          birthDate: result.birthDate,
                          onClearProviderCache: _clearProviderCache,
                        );
                        await courseProvider.fetchCategoriesAndCourses(
                          profileId: result.id,
                          dateOfBirth: result.birthDate,
                        );
                      }
                      if (context.mounted) Navigator.pop(context);
                    },
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('Add New Profile'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: Colors.grey.shade300),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      foregroundColor: Colors.black87,
                      textStyle: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      await Future.delayed(const Duration(milliseconds: 300));
      _controller.isShowingAccountSwitcher = false;
    }
  }

  // ---------------------------------------------------------------------------
  // Filter bottom sheet
  // ---------------------------------------------------------------------------

  void _showFilterBottomSheet(List<CategoryModel> categories) {
    Set<int> tempSelectedIds = Set.from(_selectedCategoryIds);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              padding: const EdgeInsets.all(20.0),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.7,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Filter by Category',
                        style: TextStyle(
                          fontSize: 20.0,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        children: categories.map((category) {
                          final isSelected =
                              tempSelectedIds.contains(category.id);
                          return FilterChip(
                            label: Text(category.name),
                            selected: isSelected,
                            onSelected: (selected) {
                              setModalState(() {
                                if (selected) {
                                  tempSelectedIds.add(category.id);
                                } else {
                                  tempSelectedIds.remove(category.id);
                                }
                              });
                            },
                            backgroundColor: Colors.grey.shade100,
                            selectedColor:
                                const Color(0xFFFFA500).withValues(alpha: 0.2),
                            checkmarkColor: const Color(0xFFFFA500),
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? const Color(0xFFFFA500)
                                  : Colors.black87,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                            side: BorderSide(
                              color: isSelected
                                  ? const Color(0xFFFFA500)
                                  : Colors.grey.shade300,
                              width: isSelected ? 1.5 : 1,
                            ),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20)),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () =>
                              setModalState(() => tempSelectedIds.clear()),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: BorderSide(color: Colors.grey.shade400),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                          child: const Text(
                            'Clear All',
                            style: TextStyle(
                                fontSize: 14.0,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            setState(
                                () => _selectedCategoryIds = tempSelectedIds);
                            Navigator.pop(context);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFA500),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                          child: const Text(
                            'Apply',
                            style: TextStyle(
                                fontSize: 14.0,
                                fontWeight: FontWeight.w600,
                                color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Image pre-caching
  // ---------------------------------------------------------------------------

  void _precacheCourseImages(List<CategoryModel> categories) {
    for (final category in categories) {
      for (final course in category.courses) {
        final url = course.imageUrl.trim();
        if (url.isEmpty) continue;
        try {
          precacheImage(
            CachedNetworkImageProvider(url, cacheManager: _coursesCacheManager),
            context,
          );
        } catch (_) {}
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Widget helpers
  // ---------------------------------------------------------------------------

  Widget _buildAnimatedCard({required Widget child, required int index}) {
    final start = (index * 0.06).clamp(0.0, 0.85);
    final end = (start + 0.25).clamp(0.0, 1.0);

    final fade = CurvedAnimation(
      parent: _fadeController,
      curve: Interval(start, end, curve: Curves.easeOut),
    );
    final slide = CurvedAnimation(
      parent: _slideController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    final scale = CurvedAnimation(
      parent: _bounceController,
      curve: Interval(start, end, curve: Curves.elasticOut),
    );

    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero)
            .animate(slide),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.8, end: 1.0).animate(scale),
          child: child,
        ),
      ),
    );
  }

  Widget _buildCategoryHeader(CategoryModel category) {
    final isEnrolledBucket = category.id == -1;
    final color = isEnrolledBucket
        ? const Color(0xFF0F766E)
        : ExploreCoursesController.categoryColor(category.name);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              category.name,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
                height: 1.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: () {
            if (isEnrolledBucket) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ExploreEnrolledCoursesSeeAllScreen(
                    categoryName: category.name,
                    categoryColor: color,
                    profileId: _controller.activeProfile?.id,
                    courses: category.courses,
                  ),
                ),
              );
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ExploreCoursesSeeAllScreen(
                    categoryName: category.name,
                    categoryColor: color,
                    categorySlug: category.slug,
                    categoryId: category.id,
                    profileId: _controller.activeProfile?.id,
                  ),
                ),
              );
            }
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFFFA500),
            side: const BorderSide(color: Color(0xFFFFA500), width: 1.2),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: const Size(0, 32),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
          child: const Text(
            'See all',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _avatarWidget({
    String? imageUrl,
    required String name,
    double radius = 20,
  }) {
    const colors = [
      Colors.blue,
      Colors.purple,
      Colors.pink,
      Colors.orange,
      Colors.teal,
      Colors.indigo,
    ];
    final color = colors[name.hashCode.abs() % colors.length];

    if (imageUrl != null && imageUrl.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: color,
        backgroundImage: NetworkImage(imageUrl),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: color,
      child: Text(
        ExploreCoursesController.profileInitials(name),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.6,
        ),
      ),
    );
  }

  Widget _profileSwitcherBadge() {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Icon(
        Icons.keyboard_arrow_down,
        size: 18,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildAccountItem({
    required CbtUserProfile profile,
    required String name,
    required String email,
    String? imageUrl,
    required bool isActive,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isActive ? Colors.grey.shade50 : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: isActive ? Border.all(color: Colors.grey.shade200) : null,
        ),
        child: Row(
          children: [
            _avatarWidget(imageUrl: imageUrl, name: name, radius: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    email,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'edit') {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CreateUserProfileScreen(
                        userId: profile.userId.toString(),
                        existingProfile: profile,
                      ),
                    ),
                  );
                  if (result == true && mounted) {
                    try {
                      final userId = context
                          .read<CbtUserProvider>()
                          .currentUser
                          ?.id
                          .toString();
                      if (userId != null) {
                        final updated = await context
                            .read<CreateUserProfileProvider>()
                            .fetchUserProfiles(userId);
                        if (updated.isNotEmpty) {
                          await context
                              .read<CbtUserProvider>()
                              .replaceProfiles(updated);
                        }
                      }
                      Navigator.of(context).pop();
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text('Error refreshing profiles: $e')),
                        );
                      }
                    }
                  }
                } else if (value == 'delete') {
                  try {
                    final cbtUserProvider = context.read<CbtUserProvider>();
                    await context
                        .read<CreateUserProfileProvider>()
                        .deleteUserProfile(profile.id.toString());

                    final current = List<CbtUserProfile>.from(
                        cbtUserProvider.currentUser?.profiles ?? []);
                    current.removeWhere((p) => p.id == profile.id);
                    await cbtUserProvider.replaceProfiles(current);

                    if (_controller.activeProfile?.id == profile.id) {
                      setState(() => _controller.activeProfile = null);
                      await _controller.saveActiveProfile(
                        null,
                        onClearProviderCache: _clearProviderCache,
                      );
                    }

                    Navigator.of(context).pop();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Profile deleted successfully')),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error deleting profile: $e')),
                      );
                    }
                  }
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final cbtUserProvider = context.watch<CbtUserProvider>();
    final user = cbtUserProvider.currentUser;
    final profiles = user?.profiles ?? <CbtUserProfile>[];

    var activeProfile = _controller.activeProfile;
    if (activeProfile != null &&
        !profiles.any((p) => p.id == activeProfile?.id)) {
      activeProfile = null;
    }
    activeProfile ??= profiles.isNotEmpty ? profiles.first : null;

    final displayName = activeProfile != null
        ? ExploreCoursesController.profileName(activeProfile)
        : '__';

    return Container(
      decoration: Constants.customBoxDecoration(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Consumer<ExploreCourseProvider>(
          builder: (context, courseProvider, _) {
            final loading = courseProvider.isLoading;
            final precacheKey =
                '${_controller.activeProfile?.id ?? 'public'}:${_controller.activeProfile?.birthDate ?? ''}';

            if (_lastPrecacheKey != precacheKey) {
              _lastPrecacheKey = precacheKey;
              _imagesPrecached = false;
            }

            if (!_imagesPrecached &&
                !loading &&
                courseProvider.categories.isNotEmpty) {
              _imagesPrecached = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _precacheCourseImages(courseProvider.categories);
              });
            }

            if (!_wasLoading && loading) {
              _animationTriggered = false;
              _fadeController.reset();
              _slideController.reset();
              _bounceController.reset();
            }

            if (_wasLoading && !loading && !_animationTriggered) {
              _animationTriggered = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                _fadeController
                  ..reset()
                  ..forward();
                _slideController
                  ..reset()
                  ..forward();
                _bounceController
                  ..reset()
                  ..forward();
              });
            }

            _wasLoading = loading;

            return RefreshIndicator(
              onRefresh: () async {
                final messenger = ScaffoldMessenger.of(context);
                await courseProvider.refresh(
                  profileId: activeProfile?.id,
                  dateOfBirth: activeProfile?.birthDate,
                );
                if (courseProvider.errorMessage.isNotEmpty && mounted) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(courseProvider.errorMessage),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                controller: _scrollController,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    if (user != null)
                      _buildAnimatedCard(
                        index: 0,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16.0, vertical: 8.0),
                          child: GestureDetector(
                            onTap: () async {
                              if (!_controller.isShowingAccountSwitcher) {
                                await _showAccountSwitcherDialog(context, user);
                              }
                            },
                            child: Row(
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    _avatarWidget(
                                      imageUrl: activeProfile?.avatar,
                                      name: displayName,
                                      radius: 24,
                                    ),
                                    Positioned(
                                      bottom: -2,
                                      right: -2,
                                      child: _profileSwitcherBadge(),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Hi, $displayName',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'What would you like to learn today?',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600]),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    _buildAnimatedCard(
                      index: 1,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(12),
                                  border:
                                      Border.all(color: Colors.grey.shade300),
                                ),
                                child: TextField(
                                  controller: _searchController,
                                  decoration: const InputDecoration(
                                    hintText: 'Search for courses...',
                                    prefixIcon:
                                        Icon(Icons.search, color: Colors.grey),
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 14),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Stack(
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFA500)
                                        .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: const Color(0xFFFFA500)
                                            .withValues(alpha: 0.3)),
                                  ),
                                  child: IconButton(
                                    icon: const Icon(Icons.filter_list_rounded,
                                        color: Color(0xFFFFA500)),
                                    onPressed: () => _showFilterBottomSheet(
                                        courseProvider.categories),
                                  ),
                                ),
                                if (_selectedCategoryIds.isNotEmpty)
                                  Positioned(
                                    right: 8,
                                    top: 8,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 8,
                                        minHeight: 8,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildBody(courseProvider),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(ExploreCourseProvider courseProvider) {
    if ((_controller.isBootstrapping && courseProvider.categories.isEmpty) ||
        courseProvider.isLoading) {
      return const Padding(
        padding: EdgeInsets.only(top: 50),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFFFFA500)),
        ),
      );
    }

    if (courseProvider.errorMessage.isNotEmpty &&
        courseProvider.categories.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.grey.shade200.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.error_outline,
                    color: Colors.grey, size: 48),
              ),
              const SizedBox(height: 24),
              Text(
                'Oops! Something went wrong',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => courseProvider.fetchCategoriesAndCourses(
                  profileId: _controller.activeProfile?.id,
                  dateOfBirth: _controller.activeProfile?.birthDate,
                  forceRefresh: true,
                ),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 25, 32, 171),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (courseProvider.categories.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 50),
        child: Center(
          child: Text('No courses available',
              style: TextStyle(fontSize: 16, color: Colors.grey)),
        ),
      );
    }

    final filtered = _controller.filteredCategories(
      courseProvider.categories,
      _searchQuery,
      _selectedCategoryIds,
    );

    if (filtered.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off, size: 48, color: Colors.grey[300]),
              const SizedBox(height: 16),
              Text('No courses found',
                  style: TextStyle(color: Colors.grey[500], fontSize: 16)),
            ],
          ),
        ),
      );
    }

    return Column(
      children: filtered.asMap().entries.map((entry) {
        final category = entry.value;
        if (category.courses.isEmpty) return const SizedBox.shrink();
        return _buildAnimatedCard(
          index: entry.key + 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: _buildCategoryHeader(category),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 250,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: category.courses.length,
                  itemBuilder: (context, index) {
                    final course = category.courses[index];
                    return ExploreCourseCard(
                      course: course,
                      category: category,
                      isPressed: _controller.pressedCourseId == course.id,
                      isLoading: _controller.loadingCourseId == course.id,
                      cacheManager: _coursesCacheManager,
                      onTap: () => _handleCourseTap(course, category),
                      onTapDown: () => setState(
                          () => _controller.pressedCourseId = course.id),
                      onTapCancel: () =>
                          setState(() => _controller.pressedCourseId = null),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      }).toList(),
    );
  }
}
